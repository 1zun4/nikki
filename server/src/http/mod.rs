pub mod error;
pub mod extract;
pub mod input;
pub mod rates;
pub mod session;
pub mod signature;

use axum::http::HeaderMap;
use axum::http::header::AUTHORIZATION;

/// @agent claude-opus-5-6
fn credentials<'a>(headers: &'a HeaderMap, scheme: &str) -> Option<&'a str> {
    let (sent, credentials) = headers.get(AUTHORIZATION)?.to_str().ok()?.split_once(' ')?;
    sent.eq_ignore_ascii_case(scheme).then_some(credentials)
}
