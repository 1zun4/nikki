mod accounts;
mod items;
mod server;
mod sessions;

use std::time::Duration;

use aide_doc::{ApiRouter, Document, Error, op};
use axum::Router;
use axum::extract::DefaultBodyLimit;
use axum::http::StatusCode;
use axum::http::header::CONTENT_TYPE;
use axum::middleware::from_fn_with_state;
use axum::routing::get;
use serde_json::json;
use tower_http::timeout::TimeoutLayer;

use crate::http::error::ErrorBody;
use crate::http::rates::count_address;
use crate::http::{session, signature};
use crate::state::AppState;

const REQUEST_TIMEOUT: Duration = Duration::from_secs(30);

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
fn api() -> ApiRouter<AppState> {
    ApiRouter::new()
        .at("/server")
        .get(server::about, op("getServer"))
        .at("/nonces")
        .post(server::issue_nonce, op("issueNonce"))
        .tag("Server")
        .at("/accounts")
        .post(accounts::create, op("createAccount").errors(&[403, 409]))
        .at("/account")
        .delete(accounts::delete, op("deleteAccount").errors(&[404]))
        .tag("Account")
        .at("/sessions")
        .post(sessions::start, op("startSession").errors(&[404, 409]))
        .get(sessions::list, op("listSessions").errors(&[403]))
        .at("/sessions/{id}")
        .delete(sessions::end, op("endSession").errors(&[404]))
        .tag("Sessions")
        .at("/items")
        .post(items::store, op("storeItems").errors(&[409, 503, 507]))
        .get(items::list, op("listItems"))
        .tag("Items")
}

/// @agent claude-opus-5-6
pub fn document() -> Result<Document, Error> {
    Document::builder(&api())
        .title("Nikki")
        .version(env!("CARGO_PKG_VERSION"))
        .security_scheme(
            session::SCHEME,
            json!({ "type": "http", "scheme": "bearer" }),
        )
        .security_scheme(
            signature::SCHEME,
            json!({ "type": "http", "scheme": "signature" }),
        )
        .error_schema::<ErrorBody>()
        .infer_errors(|operation, statuses| {
            statuses.push(429);
            if operation.request_body.is_some() {
                statuses.push(413);
            }
        })
        .markdown(include_str!("../../docs/api.md"))
        .build()
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
pub fn router(state: AppState) -> Result<Router, Error> {
    router_with_timeout(state, REQUEST_TIMEOUT)
}

/// @agent gemini-4-neon
pub fn router_with_timeout(state: AppState, request_timeout: Duration) -> Result<Router, Error> {
    let document = document()?.to_json_pretty()?;
    let document = move || async { ([(CONTENT_TYPE, "application/json")], document) };
    Ok(api()
        .undocumented("/openapi.json", get(document))
        .into_router()
        .layer(from_fn_with_state(state.clone(), count_address))
        .layer(DefaultBodyLimit::max(signature::SIGNED_BODY_BYTES))
        .layer(TimeoutLayer::with_status_code(
            StatusCode::REQUEST_TIMEOUT,
            request_timeout,
        ))
        .with_state(state))
}
