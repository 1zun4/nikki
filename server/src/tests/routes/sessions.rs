use rstest::rstest;
use serde_json::{Value, json};
use uuid::Uuid;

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
#[tokio::test]
async fn an_account_has_a_limited_number_of_sessions() {
    let server = Server::with(|config| config.limits.account_sessions = 2).await;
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
