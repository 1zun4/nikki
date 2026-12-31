use axum::body::Body;
use axum::http::Method;
use axum::http::header::AUTHORIZATION;
use data_encoding::BASE64URL_NOPAD;
use rand::random;
use rstest::rstest;
use sea_orm::sea_query::Expr;
use sea_orm::{ColumnTrait, ConnectOptions, ConnectionTrait, Database, EntityTrait, QueryFilter};
use serde_json::{Value, json};
use time::{Duration, PrimitiveDateTime};
use uuid::Uuid;

use crate::entities::session;
use crate::http::now_utc;
use crate::routes::router;
use crate::state::AppState;
use crate::tests::{Server, request};

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
async fn last_used(server: &Server, name: &str, at: PrimitiveDateTime) {
    session::Entity::update_many()
        .col_expr(session::Column::LastUsedAt, Expr::value(at))
        .filter(session::Column::Name.eq(name))
        .exec(&server.state.db)
        .await
        .unwrap();
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[rstest]
#[case::a_browser_within_a_day("browser", 23, 200)]
#[case::a_browser_after_a_day("browser", 25, 401)]
#[case::a_phone_after_a_year("phone", 24 * 365, 200)]
#[tokio::test]
async fn only_a_browser_is_signed_out_by_time(
    #[case] kind: &str,
    #[case] hours: i64,
    #[case] status: u16,
) {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let name = format!("{kind} {hours} {}", random::<u64>());
    let token = server
        .signed(
            &key,
            "POST /sessions",
            &json!({ "name": name, "kind": kind }),
        )
        .await
        .text("token");
    let now = now_utc().replace_nanosecond(0).unwrap();
    last_used(&server, &name, now - Duration::hours(hours)).await;

    let answer = server.bearer(&token, "GET /items", &Value::Null).await;
    assert_eq!(answer.status, status);

    let used = session::Entity::find()
        .filter(session::Column::Name.eq(&name))
        .filter(session::Column::LastUsedAt.gte(now))
        .one(&server.state.db)
        .await
        .unwrap();
    assert_eq!(used.is_some(), status == 200);
}

/// @agent gemini-4-neon
#[tokio::test]
async fn a_future_last_used_time_is_set_back_to_now() {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let name = format!("future {}", random::<u64>());
    let token = server
        .signed(
            &key,
            "POST /sessions",
            &json!({ "name": name, "kind": "browser" }),
        )
        .await
        .text("token");
    let future = now_utc() + Duration::hours(48);
    last_used(&server, &name, future).await;

    let answer = server.bearer(&token, "GET /items", &Value::Null).await;
    assert_eq!(answer.status, 200);

    let row = session::Entity::find()
        .filter(session::Column::Name.eq(&name))
        .one(&server.state.db)
        .await
        .unwrap()
        .unwrap();
    assert!(row.last_used_at <= now_utc() + Duration::seconds(5));
}

/// @agent gemini-4-neon
#[tokio::test]
async fn a_failing_last_used_update_still_answers() {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let name = format!("readonly {}", random::<u64>());
    let token = server
        .signed(
            &key,
            "POST /sessions",
            &json!({ "name": name, "kind": "phone" }),
        )
        .await
        .text("token");
    let before = now_utc().replace_nanosecond(0).unwrap() - Duration::hours(2);
    last_used(&server, &name, before).await;

    let mut options = ConnectOptions::new(&server.state.config.database_url);
    options
        .max_connections(1)
        .min_connections(1)
        .sqlx_logging(false);
    let read_only = Database::connect(options).await.unwrap();
    read_only
        .execute_unprepared("SET SESSION transaction_read_only = 1")
        .await
        .unwrap();
    let state = AppState::new(read_only, (*server.state.config).clone());
    let read_only_server = Server {
        router: router(state.clone()).unwrap(),
        state,
    };

    let answer = read_only_server
        .bearer(&token, "GET /items", &Value::Null)
        .await;
    assert_eq!(answer.status, 200);

    let row = session::Entity::find()
        .filter(session::Column::Name.eq(&name))
        .one(&server.state.db)
        .await
        .unwrap()
        .unwrap();
    assert_eq!(row.last_used_at, before);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn the_database_keeps_only_a_hash_of_the_token() {
    let server = Server::new().await;
    let (_, token) = server.account().await;
    let bytes = BASE64URL_NOPAD.decode(token.as_bytes()).unwrap();
    let id = Uuid::from_slice(&bytes[..16]).unwrap();

    let row = session::Entity::find_by_id(id)
        .one(&server.state.db)
        .await
        .unwrap()
        .unwrap();

    assert_ne!(row.digest, bytes[16..]);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_token_with_another_secret_is_refused() {
    let server = Server::new().await;
    let (_, token) = server.account().await;
    let (_, other) = server.account().await;
    let mixed = format!("{}{}", &token[..22], &other[22..]);

    for token in [mixed.as_str(), "", "AAAA", "?"] {
        let answer = server.bearer(token, "GET /items", &Value::Null).await;
        assert_eq!(answer.code(), (401, "unauthorized"));
    }
}

/// @agent gemini-4-neon
#[tokio::test]
async fn wrong_scheme_and_duplicate_bearer_are_refused() {
    let server = Server::new().await;
    let (_, token) = server.account().await;

    let wrong = request(
        Method::GET,
        "/items",
        Some(format!("Basic {token}")),
        Body::empty(),
    );
    assert_eq!(server.send(wrong).await.code(), (401, "unauthorized"));

    let mut duplicate = request(
        Method::GET,
        "/items",
        Some(format!("Bearer {token}")),
        Body::empty(),
    );
    duplicate
        .headers_mut()
        .append(AUTHORIZATION, "Bearer bogus".parse().unwrap());
    assert_eq!(server.send(duplicate).await.code(), (401, "unauthorized"));
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_browser_reads_and_writes_items_and_nothing_else() {
    let server = Server::new().await;
    let (key, phone) = server.account().await;
    let browser = server.browser(&key).await;
    let phone_id = server
        .bearer(&phone, "GET /sessions", &Value::Null)
        .await
        .body
        .as_array()
        .unwrap()
        .iter()
        .find(|session| session["kind"] == "phone")
        .unwrap()["id"]
        .as_str()
        .unwrap()
        .to_owned();

    for (purpose, body, code) in [
        ("GET /items", Value::Null, (200, "")),
        ("POST /items", json!([]), (200, "")),
        ("GET /sessions", Value::Null, (403, "phone_only")),
        (
            "POST /sessions",
            json!({ "name": "Phone", "kind": "phone" }),
            (401, "unauthorized"),
        ),
        (
            &format!("DELETE /sessions/{phone_id}"),
            Value::Null,
            (401, "unauthorized"),
        ),
        ("DELETE /account", Value::Null, (401, "unauthorized")),
        (
            "POST /accounts",
            json!({ "name": "Phone" }),
            (401, "unauthorized"),
        ),
    ] {
        let answer = server.bearer(&browser, purpose, &body).await;
        assert_eq!(answer.code(), code, "{purpose}");
    }
}
