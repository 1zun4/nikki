pub mod error;
pub mod extract;
pub mod input;
pub mod rates;
pub mod session;
pub mod signature;

use axum::http::HeaderMap;
use axum::http::header::AUTHORIZATION;
use time::{OffsetDateTime, PrimitiveDateTime};

/// @agent gemini-4-neon
pub fn now_utc() -> PrimitiveDateTime {
    let now = OffsetDateTime::now_utc();
    PrimitiveDateTime::new(now.date(), now.time())
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
fn credentials<'a>(headers: &'a HeaderMap, scheme: &str) -> Option<&'a str> {
    let mut all = headers.get_all(AUTHORIZATION).iter();
    let header = all.next()?;
    if all.next().is_some() {
        return None;
    }
    let (sent, credentials) = header.to_str().ok()?.split_once(' ')?;
    sent.eq_ignore_ascii_case(scheme).then_some(credentials)
}
