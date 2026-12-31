use std::io;
use std::num::NonZeroUsize;
use std::time::Duration;

use axum::body::{Body, to_bytes};
use axum::http::Method;
use axum::http::header::CONTENT_LENGTH;
use axum::response::IntoResponse;
use sea_orm::DbErr;
use serde_json::{Value, from_slice, json};
use tokio::time::timeout;

use crate::http::error::ApiError;
use crate::tests::{PendingBody, Server, request};

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[tokio::test]
async fn a_failure_inside_is_not_told() {
    for error in [
        ApiError::from(DbErr::Custom("mysql://nikki:secret".into())),
        ApiError::from(io::Error::other("secret path")),
    ] {
        let response = error.into_response();
        assert_eq!(response.status(), 500);
        let body = to_bytes(response.into_body(), 1024).await.unwrap();
        let text = String::from_utf8(body.to_vec()).unwrap();
        assert!(!text.contains("secret"));
        let parsed: Value = from_slice(&body).unwrap();
        assert_eq!(parsed["code"], "internal");
    }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[tokio::test]
async fn a_request_that_is_too_large_is_refused() {
    let server = Server::with(|config| {
        config.limits.request_bytes = NonZeroUsize::new(100).unwrap();
    })
    .await;
    let (key, token) = server.account().await;
    let long = json!([{ "id": "A".repeat(200), "data": "" }]);

    let answer = server.bearer(&token, "POST /items", &long).await;
    assert_eq!(answer.code(), (413, "too_large"));

    let long = json!({ "name": "A".repeat(200), "kind": "phone" });
    let answer = server.signed(&key, "POST /sessions", &long).await;
    assert_eq!(answer.code(), (413, "too_large"));
}

/// @agent gemini-4-neon
#[tokio::test]
async fn a_claimed_content_length_above_the_limit_is_refused_at_once() {
    let server = Server::with(|config| {
        config.limits.request_bytes = NonZeroUsize::new(100).unwrap();
    })
    .await;
    let (_, token) = server.account().await;
    let mut oversized = request(
        Method::POST,
        "/items",
        Some(format!("Bearer {token}")),
        Body::from("[]"),
    );
    oversized
        .headers_mut()
        .insert(CONTENT_LENGTH, "200".parse().unwrap());

    let answer = server.send(oversized).await;
    assert_eq!(answer.code(), (413, "too_large"));
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_broken_body_is_explained() {
    let server = Server::new().await;
    let (_, token) = server.account().await;

    let answer = server
        .send(request(
            Method::POST,
            "/items",
            Some(format!("Bearer {token}")),
            Body::from("not json"),
        ))
        .await;

    assert_eq!(answer.code(), (400, "invalid_request"));
    assert!(answer.text("message").contains("JSON"));
}

/// @agent gemini-4-neon
#[tokio::test]
async fn a_stalled_request_times_out() {
    let server = Server::with_timeout(Duration::from_millis(80)).await;
    let (_, token) = server.account().await;
    let stalled = request(
        Method::POST,
        "/items",
        Some(format!("Bearer {token}")),
        Body::new(PendingBody),
    );

    let answer = timeout(Duration::from_secs(2), server.send(stalled))
        .await
        .expect("timeout layer should end the request");

    assert_eq!(answer.status, 408);
}
