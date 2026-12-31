use std::time::Duration;

use axum::body::Body;
use axum::http::Method;
use ed25519_dalek::SigningKey;
use rand::random;
use rstest::rstest;
use serde_json::{Value, json};
use tokio::time::advance;

use crate::http::signature::{Nonces, signed_message};
use crate::tests::{HOST, Server, proven, request, written};

const REFUSED: (u16, &str) = (401, "unauthorized");

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_signature_opens_the_door_once() {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let body = written(&json!({ "name": "Tablet", "kind": "phone" }));
    let nonce = server.nonce().await;
    let message = signed_message(HOST, "POST /sessions", &nonce, body.as_bytes());

    let send = || {
        server.send(proven(
            &key,
            "POST /sessions",
            &nonce,
            &message,
            body.clone(),
        ))
    };

    assert_eq!(send().await.code(), (201, ""));
    assert_eq!(send().await.code(), REFUSED);
}

/// @agent claude-opus-5-6
#[rstest]
#[case::another_host("evil.example.org", "DELETE /account", "")]
#[case::another_port("nikki.example.org:8080", "DELETE /account", "")]
#[case::another_method(HOST, "POST /account", "")]
#[case::another_path(HOST, "DELETE /accounts", "")]
#[case::another_query(HOST, "DELETE /account?all", "")]
#[case::another_body(HOST, "DELETE /account", "{}")]
#[tokio::test]
async fn a_signature_for_something_else_is_refused(
    #[case] host: &str,
    #[case] purpose: &str,
    #[case] body: &str,
) {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let nonce = server.nonce().await;
    let message = signed_message(host, purpose, &nonce, body.as_bytes());

    let answer = server
        .send(proven(
            &key,
            "DELETE /account",
            &nonce,
            &message,
            String::new(),
        ))
        .await;

    assert_eq!(answer.code(), REFUSED);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_signature_for_one_session_does_not_end_another() {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let nonce = server.nonce().await;
    let message = signed_message(
        HOST,
        "DELETE /sessions/2f2b0a39-4d24-4a7b-8d3c-0b5c6f7a8b90",
        &nonce,
        b"",
    );

    let answer = server
        .send(proven(
            &key,
            "DELETE /sessions/7c0e1a52-5b1e-4c5d-9f60-1a2b3c4d5e6f",
            &nonce,
            &message,
            String::new(),
        ))
        .await;

    assert_eq!(answer.code(), REFUSED);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_number_the_server_never_gave_out_is_refused() {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let nonce = random();
    let message = signed_message(HOST, "DELETE /account", &nonce, b"");

    let answer = server
        .send(proven(
            &key,
            "DELETE /account",
            &nonce,
            &message,
            String::new(),
        ))
        .await;

    assert_eq!(answer.code(), REFUSED);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_wrong_signature_uses_up_its_number() {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let nonce = server.nonce().await;
    let message = signed_message(HOST, "DELETE /account", &nonce, b"");

    let forged = proven(&key, "DELETE /account", &nonce, b"other", String::new());
    assert_eq!(server.send(forged).await.code(), REFUSED);

    let right = proven(&key, "DELETE /account", &nonce, &message, String::new());
    assert_eq!(server.send(right).await.code(), REFUSED);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_key_without_an_account_is_named() {
    let server = Server::new().await;
    let stranger = SigningKey::from_bytes(&random());

    for (purpose, body) in [
        ("DELETE /account", Value::Null),
        (
            "POST /sessions",
            json!({ "name": "Phone", "kind": "phone" }),
        ),
    ] {
        let answer = server.signed(&stranger, purpose, &body).await;
        assert_eq!(answer.code(), (404, "unknown_account"));
    }
}

/// @agent claude-opus-5-6
#[rstest]
#[case::nothing(None)]
#[case::a_session("Bearer AAAA")]
#[case::no_fields("Signature ")]
#[case::two_fields("Signature AAAA.AAAA")]
#[case::short_fields("Signature AAAA.AAAA.AAAA")]
#[case::not_base64("Signature ?.?.?")]
#[tokio::test]
async fn a_malformed_signature_is_refused(#[case] authorization: impl Into<Option<&'static str>>) {
    let server = Server::new().await;
    let answer = server
        .send(request(
            Method::DELETE,
            "/account",
            authorization.into().map(str::to_owned),
            Body::empty(),
        ))
        .await;
    assert_eq!(answer.code(), REFUSED);
}

/// @agent claude-opus-5-6
#[tokio::test(start_paused = true)]
async fn a_number_lasts_a_minute() {
    let nonces = Nonces::default();
    let (soon, late) = (nonces.issue(), nonces.issue());

    advance(Duration::from_secs(59)).await;
    assert!(nonces.take(&soon));
    advance(Duration::from_secs(1)).await;
    assert!(!nonces.take(&late));
}
