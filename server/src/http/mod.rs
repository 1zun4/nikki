pub mod error;
pub mod extract;
pub mod input;
pub mod rates;
pub mod session;
pub mod signature;

use axum::body::{Body, Bytes, HttpBody};
use axum::http::HeaderMap;
use axum::http::header::{AUTHORIZATION, CONTENT_LENGTH};
use http_body_util::{BodyExt, Collected, LengthLimitError, Limited};
use time::{OffsetDateTime, PrimitiveDateTime};

use crate::http::error::ApiError;

/// @agent gemini-4-neon
pub fn now_utc() -> PrimitiveDateTime {
    let now = OffsetDateTime::now_utc();
    PrimitiveDateTime::new(now.date(), now.time())
}

/// @agent gemini-4-neon
pub fn body_exceeds_limit(headers: &HeaderMap, body: &Body, limit: usize) -> bool {
    let claimed = headers
        .get(CONTENT_LENGTH)
        .and_then(|value| value.to_str().ok())
        .and_then(|value| value.parse::<u64>().ok())
        .is_some_and(|length| length > limit as u64);
    claimed || body.size_hint().lower() > limit as u64
}

/// @agent gemini-4-neon
pub async fn read_body(headers: &HeaderMap, body: Body, limit: usize) -> Result<Bytes, ApiError> {
    if body_exceeds_limit(headers, &body, limit) {
        return Err(ApiError::TooLarge);
    }
    Limited::new(body, limit)
        .collect()
        .await
        .map(Collected::to_bytes)
        .map_err(|error| {
            if error.downcast_ref::<LengthLimitError>().is_some() {
                ApiError::TooLarge
            } else {
                ApiError::InvalidRequest(error.to_string())
            }
        })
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
