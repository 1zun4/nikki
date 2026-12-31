mod accounts;
mod items;
mod server;
mod sessions;

use aide_doc::{ApiRouter, Document, Error, op};
use axum::Router;
use axum::extract::DefaultBodyLimit;
use axum::http::header::CONTENT_TYPE;
use axum::middleware::from_fn_with_state;
use axum::routing::get;
use serde_json::json;

use crate::http::error::ErrorBody;
use crate::http::rates::count_address;
use crate::http::{session, signature};
use crate::state::AppState;

/// @agent claude-opus-5-6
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
        .post(items::store, op("storeItems").errors(&[409, 507]))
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
pub fn router(state: AppState) -> Result<Router, Error> {
    let document = document()?.to_json_pretty()?;
    let document = move || async { ([(CONTENT_TYPE, "application/json")], document) };
    Ok(api()
        .undocumented("/openapi.json", get(document))
        .into_router()
        .layer(from_fn_with_state(state.clone(), count_address))
        .layer(DefaultBodyLimit::max(state.config.limits.request_bytes))
        .with_state(state))
}
