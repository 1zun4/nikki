use aide_doc::extract::Created;
use axum::extract::State;
use axum::response::NoContent;
use schemars::JsonSchema;
use sea_orm::ActiveValue::Set;
use sea_orm::{
    ColumnTrait, DbErr, EntityTrait, PaginatorTrait, QueryFilter, SqlErr, TransactionTrait,
};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

use crate::config::SignUp;
use crate::entities::account;
use crate::entities::session::SessionKind;
use crate::http::error::ApiError;
use crate::http::input::DeviceName;
use crate::http::now_utc;
use crate::http::session::start;
use crate::http::signature::{Signed, SignedBy};
use crate::invitation::redeem;
use crate::state::AppState;

/// @agent claude-opus-5-6
#[derive(Deserialize, JsonSchema)]
pub struct NewAccount {
    name: DeviceName,
    invitation: Option<String>,
}

/// @agent claude-opus-5-6
#[derive(Serialize, JsonSchema)]
pub struct SignedIn {
    pub account: Uuid,
    pub session: Uuid,
    pub token: String,
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
pub async fn create(
    State(state): State<AppState>,
    SignedBy { key, body }: SignedBy<NewAccount>,
) -> Result<Created<SignedIn>, ApiError> {
    let public_key = key.to_bytes().to_vec();
    let known = account::Entity::find()
        .filter(account::Column::PublicKey.eq(public_key.clone()))
        .count(&state.db)
        .await?;
    if known > 0 {
        return Err(ApiError::AccountExists);
    }
    let transaction = state.db.begin().await?;
    match state.config.sign_up {
        SignUp::Closed => return Err(ApiError::SignUpClosed),
        SignUp::Invite => {
            let code = body.invitation.ok_or(ApiError::InvitationNeeded)?;
            if !redeem(&transaction, &code).await? {
                return Err(ApiError::InvitationNeeded);
            }
        }
        SignUp::Open => {}
    }
    let account = Uuid::new_v4();
    account::Entity::insert(account::ActiveModel {
        id: Set(account),
        public_key: Set(public_key),
        created_at: Set(now_utc()),
        last_number: Set(0),
        items: Set(0),
        bytes: Set(0),
    })
    .exec_without_returning(&transaction)
    .await
    .map_err(taken)?;
    let (session, token) = start(
        &transaction,
        account,
        SessionKind::Phone,
        body.name.into(),
        state.config.limits.account_sessions.get(),
    )
    .await?;
    transaction.commit().await?;
    Ok(Created(SignedIn {
        account,
        session,
        token,
    }))
}

/// @agent claude-opus-5-6
fn taken(error: DbErr) -> ApiError {
    match error.sql_err() {
        Some(SqlErr::UniqueConstraintViolation(_)) => ApiError::AccountExists,
        _ => error.into(),
    }
}

/// @agent claude-opus-5-6
pub async fn delete(
    State(state): State<AppState>,
    Signed { account, .. }: Signed<()>,
) -> Result<NoContent, ApiError> {
    state.deleted_accounts.add(account.id).await?;
    account::Entity::delete_by_id(account.id)
        .exec(&state.db)
        .await?;
    Ok(NoContent)
}
