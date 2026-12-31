use std::num::NonZeroU64;
use std::sync::Arc;

use rstest::rstest;
use sea_orm::sea_query::Expr;
use sea_orm::{ColumnTrait, EntityTrait, QueryFilter};
use serde_json::{Value, json};
use time::Duration;
use tokio::task::JoinSet;
use uuid::Uuid;

use crate::entities::session;
use crate::http::now_utc;
use crate::tests::Server;

/// @agent claude-opus-5-6
async fn sessions(server: &Server, token: &str) -> Vec<Value> {
    let answer = server.bearer(token, "GET /sessions", &Value::Null).await;
    assert_eq!(answer.status, 200);
    answer.body.as_array().unwrap().clone()
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_phone_sees_and_ends_the_sessions_of_its_account() {
    let server = Server::new().await;
    let (key, phone) = server.account().await;
    let (_, neighbour) = server.account().await;
    let browser = server.browser(&key).await;

    let listed = sessions(&server, &phone).await;
    let mut names: Vec<_> = listed
        .iter()
        .map(|session| (session["name"].as_str(), session["kind"].as_str()))
        .collect();
    names.sort();
    assert_eq!(
        names,
        [
            (Some("Browser"), Some("browser")),
            (Some("Phone"), Some("phone"))
        ]
    );
    let last_used = listed[0]["lastUsedAt"].as_str().unwrap();
    assert!(last_used.ends_with('Z'), "{last_used}");

    let id = listed
        .iter()
        .find(|session| session["kind"] == "browser")
        .unwrap()["id"]
        .as_str()
        .unwrap();
    let ended = server
        .signed(&key, &format!("DELETE /sessions/{id}"), &Value::Null)
        .await;
    assert_eq!(ended.status, 204);

    let answer = server.bearer(&browser, "GET /items", &Value::Null).await;
    assert_eq!(answer.code(), (401, "unauthorized"));
    assert_eq!(sessions(&server, &phone).await.len(), 1);
    assert_eq!(sessions(&server, &neighbour).await.len(), 1);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_session_of_somebody_else_stays() {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let (_, neighbour) = server.account().await;
    let theirs = sessions(&server, &neighbour).await[0]["id"].clone();

    for id in [theirs.as_str().unwrap(), &Uuid::new_v4().to_string()] {
        let answer = server
            .signed(&key, &format!("DELETE /sessions/{id}"), &Value::Null)
            .await;
        assert_eq!(answer.code(), (404, "unknown_session"));
    }
    assert_eq!(sessions(&server, &neighbour).await.len(), 1);
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[tokio::test]
async fn an_account_has_a_limited_number_of_sessions() {
    let server = Server::with(|config| {
        config.limits.account_sessions = NonZeroU64::new(2).unwrap();
    })
    .await;
    let (key, phone) = server.account().await;
    server.browser(&key).await;
    let body = json!({ "name": "Tablet", "kind": "phone" });

    let answer = server.signed(&key, "POST /sessions", &body).await;
    assert_eq!(answer.code(), (409, "too_many_sessions"));

    let id = sessions(&server, &phone).await[0]["id"].clone();
    server
        .signed(
            &key,
            &format!("DELETE /sessions/{}", id.as_str().unwrap()),
            &Value::Null,
        )
        .await;
    let answer = server.signed(&key, "POST /sessions", &body).await;
    assert_eq!(answer.status, 201);
}

/// @agent gemini-4-neon
#[tokio::test]
async fn expired_browser_sessions_are_not_listed_or_counted() {
    let server = Server::with(|config| {
        config.limits.account_sessions = NonZeroU64::new(2).unwrap();
    })
    .await;
    let (key, phone) = server.account().await;
    server.browser(&key).await;
    let browser_id: Uuid = sessions(&server, &phone)
        .await
        .into_iter()
        .find(|s| s["kind"] == "browser")
        .unwrap()["id"]
        .as_str()
        .unwrap()
        .parse()
        .unwrap();
    session::Entity::update_many()
        .col_expr(
            session::Column::LastUsedAt,
            Expr::value(now_utc() - Duration::hours(25)),
        )
        .filter(session::Column::Id.eq(browser_id))
        .exec(&server.state.db)
        .await
        .unwrap();

    assert_eq!(sessions(&server, &phone).await.len(), 1);
    let answer = server
        .signed(
            &key,
            "POST /sessions",
            &json!({ "name": "Tablet", "kind": "phone" }),
        )
        .await;
    assert_eq!(answer.status, 201);
}

/// @agent gemini-4-neon
#[tokio::test]
async fn parallel_session_starts_keep_the_limit() {
    let server = Arc::new(
        Server::with(|config| {
            config.limits.account_sessions = NonZeroU64::new(2).unwrap();
        })
        .await,
    );
    let (key, phone) = server.account().await;
    let key = Arc::new(key);
    let mut starts = JoinSet::new();
    for i in 0..8 {
        let (server, key) = (server.clone(), key.clone());
        starts.spawn(async move {
            server
                .signed(
                    &key,
                    "POST /sessions",
                    &json!({ "name": format!("Device {i}"), "kind": "phone" }),
                )
                .await
                .status
                .as_u16()
        });
    }
    let statuses = starts.join_all().await;
    assert_eq!(statuses.iter().filter(|&&s| s == 201).count(), 1);
    assert_eq!(statuses.iter().filter(|&&s| s == 409).count(), 7);
    assert_eq!(sessions(&server, &phone).await.len(), 2);
}

/// @agent gemini-4-neon
#[tokio::test]
async fn starting_a_session_during_deletion_never_fails_internally() {
    let server = Arc::new(Server::new().await);
    let (key, _) = server.account().await;
    let key = Arc::new(key);
    let mut tasks = JoinSet::new();
    for i in 0..10 {
        let (server, key) = (server.clone(), key.clone());
        tasks.spawn(async move {
            server
                .signed(
                    &key,
                    "POST /sessions",
                    &json!({ "name": format!("Phone {i}"), "kind": "phone" }),
                )
                .await
                .status
                .as_u16()
        });
    }
    let delete = server.signed(&key, "DELETE /account", &Value::Null).await;
    assert_eq!(delete.status, 204);
    for status in tasks.join_all().await {
        assert!(status == 201 || status == 404, "unexpected status {status}");
    }
}

/// @agent claude-opus-5-6
#[rstest]
#[case::no_name(json!({ "kind": "phone" }))]
#[case::an_empty_name(json!({ "name": " ", "kind": "phone" }))]
#[case::another_kind(json!({ "name": "Phone", "kind": "owner" }))]
#[case::nothing(Value::Null)]
#[tokio::test]
async fn a_session_needs_a_name_and_a_known_kind(#[case] body: Value) {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let answer = server.signed(&key, "POST /sessions", &body).await;
    assert_eq!(answer.code(), (400, "invalid_request"));
}
