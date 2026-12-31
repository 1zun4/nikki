use aide::OperationInput;
use aide::generate::GenContext;
use aide::openapi::Operation;
use aide_doc::operation::describe_security;
use axum::extract::FromRequestParts;
use axum::http::request::Parts;
use data_encoding::BASE64URL_NOPAD;
use rand::random;
use sea_orm::ActiveValue::Set;
use sea_orm::sea_query::Expr;
use sea_orm::{ColumnTrait, Condition, ConnectionTrait, EntityTrait, PaginatorTrait, QueryFilter};
use sha2::{Digest, Sha256};
use subtle::ConstantTimeEq;
use time::{Duration, PrimitiveDateTime};
use tracing::warn;
use uuid::Uuid;

use crate::entities::session::{self, SessionKind};
use crate::http::error::ApiError;
use crate::http::{credentials, now_utc};
use crate::state::AppState;

pub const SCHEME: &str = "Bearer";

/// @agent claude-opus-5-6
struct Token {
    session: Uuid,
    secret: [u8; 32],
}

impl Token {
    fn read(text: &str) -> Option<Self> {
        let bytes: [u8; 48] = BASE64URL_NOPAD
            .decode(text.as_bytes())
            .ok()?
            .try_into()
            .ok()?;
        let (session, secret) = bytes.split_first_chunk()?;
        Some(Self {
            session: Uuid::from_bytes(*session),
            secret: secret.try_into().ok()?,
        })
    }

    fn text(&self) -> String {
        BASE64URL_NOPAD.encode(&[self.session.as_bytes(), &self.secret[..]].concat())
    }

    fn digest(&self) -> [u8; 32] {
        Sha256::digest(self.secret).into()
    }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
pub fn alive(now: PrimitiveDateTime) -> Condition {
    Condition::any()
        .add(session::Column::Kind.ne(SessionKind::Browser))
        .add(session::Column::LastUsedAt.gt(now - Duration::days(1)))
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
pub async fn start<C: ConnectionTrait>(
    db: &C,
    account: Uuid,
    kind: SessionKind,
    name: String,
    limit: u64,
) -> Result<(Uuid, String), ApiError> {
    let now = now_utc();
    let sessions = session::Entity::find()
        .filter(session::Column::AccountId.eq(account))
        .filter(alive(now))
        .count(db)
        .await?;
    if sessions >= limit {
        return Err(ApiError::TooManySessions);
    }
    let token = Token {
        session: Uuid::new_v4(),
        secret: random(),
    };
    session::Entity::insert(session::ActiveModel {
        id: Set(token.session),
        account_id: Set(account),
        digest: Set(token.digest().to_vec()),
        kind: Set(kind),
        name: Set(name),
        created_at: Set(now),
        last_used_at: Set(now),
    })
    .exec_without_returning(db)
    .await?;
    Ok((token.session, token.text()))
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
pub struct Session(pub session::Model);

impl FromRequestParts<AppState> for Session {
    type Rejection = ApiError;

    async fn from_request_parts(parts: &mut Parts, state: &AppState) -> Result<Self, ApiError> {
        let token = credentials(&parts.headers, SCHEME)
            .and_then(Token::read)
            .ok_or(ApiError::Unauthorized)?;
        let now = now_utc();
        let session = session::Entity::find_by_id(token.session)
            .filter(alive(now))
            .one(&state.db)
            .await?
            .filter(|session| token.digest().ct_eq(session.digest.as_slice()).into())
            .ok_or(ApiError::Unauthorized)?;
        state.rates.count_account(session.account_id)?;
        if (session.last_used_at < now - Duration::minutes(1) || session.last_used_at > now)
            && let Err(cause) = session::Entity::update_many()
                .col_expr(session::Column::LastUsedAt, Expr::value(now))
                .filter(session::Column::Id.eq(session.id))
                .exec(&state.db)
                .await
        {
            warn!(%cause, "could not record session use");
        }
        Ok(Self(session))
    }
}

impl OperationInput for Session {
    fn operation_input(_: &mut GenContext, operation: &mut Operation) {
        describe_security(operation, SCHEME, [] as [&str; 0]);
    }
}

/// @agent claude-opus-5-6
pub struct Phone(pub session::Model);

impl FromRequestParts<AppState> for Phone {
    type Rejection = ApiError;

    async fn from_request_parts(parts: &mut Parts, state: &AppState) -> Result<Self, ApiError> {
        let Session(session) = Session::from_request_parts(parts, state).await?;
        match session.kind {
            SessionKind::Phone => Ok(Self(session)),
            SessionKind::Browser => Err(ApiError::PhoneOnly),
        }
    }
}

impl OperationInput for Phone {
    fn operation_input(ctx: &mut GenContext, operation: &mut Operation) {
        Session::operation_input(ctx, operation);
    }
}
