use std::time::Duration;

use sea_orm::{ColumnTrait, EntityTrait, QueryFilter};
use time::Duration as TimeDuration;
use tokio::time::{Instant, interval_at};
use tracing::error;

use crate::entities::session::SessionKind;
use crate::entities::{account, session};
use crate::http::error::ApiError;
use crate::http::now_utc;
use crate::state::AppState;

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
pub async fn run_hourly(state: AppState) {
    let period = Duration::from_secs(60 * 60);
    let mut hours = interval_at(Instant::now() + period, period);
    loop {
        hours.tick().await;
        state.rates.forget_old();
        if let Err(cause) = run(&state).await {
            error!(?cause, "cleanup failed");
        }
    }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
pub async fn run(state: &AppState) -> Result<(), ApiError> {
    let cutoff = now_utc() - TimeDuration::days(1);
    session::Entity::delete_many()
        .filter(session::Column::Kind.eq(SessionKind::Browser))
        .filter(session::Column::LastUsedAt.lte(cutoff))
        .exec(&state.db)
        .await?;
    for ids in state.deleted_accounts.ids().await?.chunks(1000) {
        account::Entity::delete_many()
            .filter(account::Column::Id.is_in(ids.iter().copied()))
            .exec(&state.db)
            .await?;
    }
    Ok(())
}
