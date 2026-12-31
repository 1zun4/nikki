use axum::body::Body;
use axum::http::Method;
use sea_orm::DbErr;
use serde_json::json;

use axum::response::IntoResponse;

use crate::http::error::ApiError;
use crate::tests::{Server, request};

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_failure_inside_is_not_told() {
    let response = ApiError::from(DbErr::Custom("mysql://nikki:secret".into())).into_response();
    assert_eq!(response.status(), 500);
    let body = axum::body::to_bytes(response.into_body(), 1024)
        .await
        .unwrap();
    assert!(!String::from_utf8(body.to_vec()).unwrap().contains("secret"));
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_request_that_is_too_large_is_refused() {
    let server = Server::with(|config| config.limits.request_bytes = 100).await;
    let (key, token) = server.account().await;
    let long = json!([{ "id": "A".repeat(200), "data": "" }]);

    let answer = server.bearer(&token, "POST /items", &long).await;
    assert_eq!(answer.code(), (413, "too_large"));

    let long = json!({ "name": "A".repeat(200), "kind": "phone" });
    let answer = server.signed(&key, "POST /sessions", &long).await;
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
