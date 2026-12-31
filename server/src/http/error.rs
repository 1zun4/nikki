use std::io;
use std::time::Duration;

use aide::OperationOutput;
use axum::Json;
use axum::extract::rejection::{JsonRejection, PathRejection, QueryRejection};
use axum::http::StatusCode;
use axum::http::header::RETRY_AFTER;
use axum::response::{IntoResponse, Response};
use schemars::JsonSchema;
use sea_orm::DbErr;
use serde::Serialize;
use thiserror::Error;
use tracing::error;

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[derive(Debug, Error)]
pub enum ApiError {
    #[error("{0}")]
    InvalidRequest(String),
    #[error("at most 1000 items per upload")]
    TooManyItems,
    #[error("each item may appear only once")]
    DuplicateItem,
    #[error("the session or the signature is not valid")]
    Unauthorized,
    #[error("this server takes no new accounts")]
    SignUpClosed,
    #[error("this server asks for an unused invitation")]
    InvitationNeeded,
    #[error("a browser may not do this")]
    PhoneOnly,
    #[error("no account has this key")]
    UnknownAccount,
    #[error("this account has no such session")]
    UnknownSession,
    #[error("this key already has an account")]
    AccountExists,
    #[error("an item is newer than the number sent, fetch first")]
    Outdated,
    #[error("too large")]
    TooLarge,
    #[error("too many requests")]
    TooManyRequests(Duration),
    #[error("this account has too many sessions")]
    TooManySessions,
    #[error("this account is full")]
    AccountFull,
    #[error("the server is busy, try again later")]
    ServerBusy,
    #[error("internal error")]
    Database(#[from] DbErr),
    #[error("internal error")]
    File(#[from] io::Error),
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[derive(Serialize, JsonSchema)]
#[serde(rename_all = "snake_case")]
pub enum ErrorCode {
    InvalidRequest,
    TooManyItems,
    DuplicateItem,
    Unauthorized,
    SignUpClosed,
    InvitationNeeded,
    PhoneOnly,
    UnknownAccount,
    UnknownSession,
    AccountExists,
    Outdated,
    TooLarge,
    TooManyRequests,
    TooManySessions,
    AccountFull,
    ServerBusy,
    Internal,
}

/// @agent claude-opus-5-6
#[derive(Serialize, JsonSchema)]
pub struct ErrorBody {
    code: ErrorCode,
    message: String,
}

impl ApiError {
    pub fn code(&self) -> ErrorCode {
        match self {
            Self::InvalidRequest(_) => ErrorCode::InvalidRequest,
            Self::TooManyItems => ErrorCode::TooManyItems,
            Self::DuplicateItem => ErrorCode::DuplicateItem,
            Self::Unauthorized => ErrorCode::Unauthorized,
            Self::SignUpClosed => ErrorCode::SignUpClosed,
            Self::InvitationNeeded => ErrorCode::InvitationNeeded,
            Self::PhoneOnly => ErrorCode::PhoneOnly,
            Self::UnknownAccount => ErrorCode::UnknownAccount,
            Self::UnknownSession => ErrorCode::UnknownSession,
            Self::AccountExists => ErrorCode::AccountExists,
            Self::Outdated => ErrorCode::Outdated,
            Self::TooLarge => ErrorCode::TooLarge,
            Self::TooManyRequests(_) => ErrorCode::TooManyRequests,
            Self::TooManySessions => ErrorCode::TooManySessions,
            Self::AccountFull => ErrorCode::AccountFull,
            Self::ServerBusy => ErrorCode::ServerBusy,
            Self::Database(_) | Self::File(_) => ErrorCode::Internal,
        }
    }

    pub fn status(&self) -> StatusCode {
        match self {
            Self::InvalidRequest(_) | Self::TooManyItems | Self::DuplicateItem => {
                StatusCode::BAD_REQUEST
            }
            Self::Unauthorized => StatusCode::UNAUTHORIZED,
            Self::SignUpClosed | Self::InvitationNeeded | Self::PhoneOnly => StatusCode::FORBIDDEN,
            Self::UnknownAccount | Self::UnknownSession => StatusCode::NOT_FOUND,
            Self::AccountExists | Self::Outdated | Self::TooManySessions => StatusCode::CONFLICT,
            Self::TooLarge => StatusCode::PAYLOAD_TOO_LARGE,
            Self::TooManyRequests(_) => StatusCode::TOO_MANY_REQUESTS,
            Self::AccountFull => StatusCode::INSUFFICIENT_STORAGE,
            Self::ServerBusy => StatusCode::SERVICE_UNAVAILABLE,
            Self::Database(_) | Self::File(_) => StatusCode::INTERNAL_SERVER_ERROR,
        }
    }

    fn rejected(status: StatusCode, message: String) -> Self {
        if status == StatusCode::PAYLOAD_TOO_LARGE {
            Self::TooLarge
        } else {
            Self::InvalidRequest(message)
        }
    }
}

impl IntoResponse for ApiError {
    fn into_response(self) -> Response {
        match &self {
            Self::Database(cause) => error!(%cause, "database failed"),
            Self::File(cause) => error!(%cause, "file failed"),
            _ => {}
        }
        let body = Json(ErrorBody {
            code: self.code(),
            message: self.to_string(),
        });
        match self {
            Self::TooManyRequests(wait) => {
                let seconds = wait.as_secs() + 1;
                (self.status(), [(RETRY_AFTER, seconds.to_string())], body).into_response()
            }
            Self::ServerBusy => (self.status(), [(RETRY_AFTER, "1")], body).into_response(),
            _ => (self.status(), body).into_response(),
        }
    }
}

impl OperationOutput for ApiError {
    type Inner = ErrorBody;
}

impl From<JsonRejection> for ApiError {
    fn from(rejection: JsonRejection) -> Self {
        Self::rejected(rejection.status(), rejection.body_text())
    }
}

impl From<QueryRejection> for ApiError {
    fn from(rejection: QueryRejection) -> Self {
        Self::InvalidRequest(rejection.body_text())
    }
}

impl From<PathRejection> for ApiError {
    fn from(rejection: PathRejection) -> Self {
        Self::InvalidRequest(rejection.body_text())
    }
}
