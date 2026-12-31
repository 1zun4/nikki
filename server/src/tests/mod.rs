mod cleanup;
mod config;
mod http;
mod routes;

use std::env::{temp_dir, var};
use std::net::SocketAddr;

use axum::Router;
use axum::body::{Body, to_bytes};
use axum::extract::ConnectInfo;
use axum::http::header::{AUTHORIZATION, CONTENT_TYPE};
use axum::http::{HeaderMap, Method, Request, StatusCode};
use data_encoding::BASE64URL_NOPAD;
use ed25519_dalek::{Signer, SigningKey};
use rand::random;
use sea_orm::{ConnectOptions, Database};
use sea_orm_migration::MigratorTrait;
use serde_json::{Value, from_slice, json};
use tokio::sync::OnceCell;
use tower::ServiceExt;
use uuid::Uuid;

use crate::config::{Config, Limits, SignUp};
use crate::http::signature::signed_message;
use crate::migration::Migrator;
use crate::routes::router;
use crate::state::AppState;

const HOST: &str = "nikki.example.org";

/// @agent claude-opus-5-6
struct Server {
    state: AppState,
    router: Router,
}

/// @agent claude-opus-5-6
struct Answer {
    status: StatusCode,
    headers: HeaderMap,
    body: Value,
}

impl Answer {
    fn code(&self) -> (u16, &str) {
        (
            self.status.as_u16(),
            self.body["code"].as_str().unwrap_or_default(),
        )
    }

    fn text(&self, field: &str) -> String {
        self.body[field]
            .as_str()
            .unwrap_or_else(|| panic!("no {field} in {} {}", self.status, self.body))
            .to_owned()
    }
}

impl Server {
    async fn new() -> Self {
        Self::with(|_| {}).await
    }

    async fn with(change: impl FnOnce(&mut Config)) -> Self {
        static MIGRATED: OnceCell<()> = OnceCell::const_new();

        let mut config = Config {
            database_url: var("TEST_DATABASE_URL").expect("TEST_DATABASE_URL names a MariaDB"),
            public_host: HOST.into(),
            deleted_accounts: temp_dir().join(format!("nikki-{}", Uuid::new_v4())),
            listen: ([127, 0, 0, 1], 0).into(),
            sign_up: SignUp::Open,
            tunnel: None,
            limits: Limits::default(),
        };
        change(&mut config);
        let mut options = ConnectOptions::new(&config.database_url);
        options.max_connections(4).sqlx_logging(false);
        let db = Database::connect(options).await.unwrap();
        MIGRATED
            .get_or_init(async || Migrator::up(&db, None).await.unwrap())
            .await;
        let state = AppState::new(db, config);
        state.deleted_accounts.open().await.unwrap();
        Self {
            router: router(state.clone()).unwrap(),
            state,
        }
    }

    async fn send(&self, mut request: Request<Body>) -> Answer {
        if request
            .extensions()
            .get::<ConnectInfo<SocketAddr>>()
            .is_none()
        {
            let peer = SocketAddr::from(([10, 0, 0, 1], 4000));
            request.extensions_mut().insert(ConnectInfo(peer));
        }
        let response = self.router.clone().oneshot(request).await.unwrap();
        let (parts, body) = response.into_parts();
        let body = to_bytes(body, usize::MAX).await.unwrap();
        Answer {
            status: parts.status,
            headers: parts.headers,
            body: from_slice(&body).unwrap_or_default(),
        }
    }

    async fn nonce(&self) -> [u8; 32] {
        let answer = self
            .send(request(Method::POST, "/nonces", None, Body::empty()))
            .await;
        assert_eq!(answer.status, StatusCode::CREATED);
        BASE64URL_NOPAD
            .decode(answer.text("nonce").as_bytes())
            .unwrap()
            .try_into()
            .unwrap()
    }

    async fn signed(&self, key: &SigningKey, purpose: &str, body: &Value) -> Answer {
        let nonce = self.nonce().await;
        let body = written(body);
        let message = signed_message(HOST, purpose, &nonce, body.as_bytes());
        self.send(proven(key, purpose, &nonce, &message, body))
            .await
    }

    async fn bearer(&self, token: &str, purpose: &str, body: &Value) -> Answer {
        let (method, path) = split(purpose);
        self.send(request(
            method,
            path,
            Some(format!("Bearer {token}")),
            written(body),
        ))
        .await
    }

    async fn account(&self) -> (SigningKey, String) {
        let key = SigningKey::from_bytes(&random());
        let answer = self
            .signed(&key, "POST /accounts", &json!({ "name": "Phone" }))
            .await;
        (key, answer.text("token"))
    }

    async fn browser(&self, key: &SigningKey) -> String {
        self.signed(
            key,
            "POST /sessions",
            &json!({ "name": "Browser", "kind": "browser" }),
        )
        .await
        .text("token")
    }
}

/// @agent claude-opus-5-6
fn split(purpose: &str) -> (Method, &str) {
    let (method, path) = purpose.split_once(' ').unwrap();
    (method.parse().unwrap(), path)
}

/// @agent claude-opus-5-6
fn written(body: &Value) -> String {
    if body.is_null() {
        String::new()
    } else {
        body.to_string()
    }
}

/// @agent claude-opus-5-6
fn request(
    method: Method,
    path: &str,
    authorization: Option<String>,
    body: impl Into<Body>,
) -> Request<Body> {
    let mut request = Request::builder()
        .method(method)
        .uri(path)
        .header(CONTENT_TYPE, "application/json");
    if let Some(authorization) = authorization {
        request = request.header(AUTHORIZATION, authorization);
    }
    request.body(body.into()).unwrap()
}

/// @agent claude-opus-5-6
fn proven(
    key: &SigningKey,
    purpose: &str,
    nonce: &[u8; 32],
    message: &[u8],
    body: String,
) -> Request<Body> {
    let (method, path) = split(purpose);
    let fields = [
        BASE64URL_NOPAD.encode(key.verifying_key().as_bytes()),
        BASE64URL_NOPAD.encode(nonce),
        BASE64URL_NOPAD.encode(&key.sign(message).to_bytes()),
    ];
    request(
        method,
        path,
        Some(format!("Signature {}", fields.join("."))),
        body,
    )
}
