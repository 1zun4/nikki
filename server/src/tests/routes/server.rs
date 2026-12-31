use axum::body::Body;
use axum::http::Method;
use rstest::rstest;
use serde_json::Value;

use crate::config::SignUp;
use crate::routes::document;
use crate::tests::{Server, request};

/// @agent claude-opus-5-6
#[test]
fn the_api_document_is_complete() {
    document().unwrap().check_all().unwrap();
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn the_api_document_is_served() {
    let server = Server::new().await;
    let answer = server
        .send(request(Method::GET, "/openapi.json", None, Body::empty()))
        .await;
    assert_eq!(answer.text("openapi"), "3.1.0");
}

/// @agent claude-opus-5-6
#[rstest]
#[case(SignUp::Closed, "closed")]
#[case(SignUp::Invite, "invite")]
#[case(SignUp::Open, "open")]
#[tokio::test]
async fn it_says_who_can_sign_up(#[case] sign_up: SignUp, #[case] said: &str) {
    let server = Server::with(|config| config.sign_up = sign_up).await;
    let answer = server
        .send(request(Method::GET, "/server", None, Body::empty()))
        .await;
    assert_eq!(answer.body, serde_json::json!({ "signUp": said }));
    assert_ne!(answer.body, Value::Null);
}
