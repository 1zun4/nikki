use aide_doc::extract::Created;
use axum::extract::State;
use axum::response::NoContent;
use chrono::{DateTime, Utc};
use schemars::JsonSchema;
use sea_orm::{ColumnTrait, EntityTrait, QueryFilter, QueryOrder};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

use crate::entities::session::{self, SessionKind};
use crate::http::error::ApiError;
use crate::http::extract::{Json, Path};
use crate::http::input::DeviceName;
use crate::http::session::{Phone, alive, start as start_session};
use crate::http::signature::Signed;
use crate::routes::accounts::SignedIn;
use crate::state::AppState;

/// @agent claude-opus-5-6
#[derive(Deserialize, JsonSchema)]
pub struct NewSession {
    name: DeviceName,
    kind: SessionKind,
}

/// @agent claude-opus-5-6
pub async fn start(
    State(state): State<AppState>,
    Signed { account, body }: Signed<NewSession>,
) -> Result<Created<SignedIn>, ApiError> {
    let (session, token) = start_session(
        &state.db,
        account.id,
        body.kind,
        body.name.into(),
        state.config.limits.account_sessions,
    )
    .await?;
    Ok(Created(SignedIn {
        account: account.id,
        session,
        token,
    }))
}

/// @agent claude-opus-5-6
#[derive(Serialize, JsonSchema)]
#[serde(rename_all = "camelCase")]
pub struct SessionInfo {
    id: Uuid,
    name: String,
    kind: SessionKind,
    created_at: DateTime<Utc>,
    last_used_at: DateTime<Utc>,
}

/// @agent claude-opus-5-6
pub async fn list(
    State(state): State<AppState>,
    Phone(own): Phone,
) -> Result<Json<Vec<SessionInfo>>, ApiError> {
    let sessions = session::Entity::find()
        .filter(session::Column::AccountId.eq(own.account_id))
        .filter(alive(Utc::now().naive_utc()))
        .order_by_desc(session::Column::LastUsedAt)
        .all(&state.db)
        .await?;
    Ok(Json(
        sessions
            .into_iter()
            .map(|session| SessionInfo {
                id: session.id,
                name: session.name,
                kind: session.kind,
                created_at: session.created_at.and_utc(),
                last_used_at: session.last_used_at.and_utc(),
            })
            .collect(),
    ))
}

/// @agent claude-opus-5-6
pub async fn end(
    State(state): State<AppState>,
    Path(id): Path<Uuid>,
    Signed { account, .. }: Signed<()>,
) -> Result<NoContent, ApiError> {
    let ended = session::Entity::delete_many()
        .filter(session::Column::Id.eq(id))
        .filter(session::Column::AccountId.eq(account.id))
        .exec(&state.db)
        .await?;
    if ended.rows_affected == 0 {
        return Err(ApiError::UnknownSession);
    }
    Ok(NoContent)
}
