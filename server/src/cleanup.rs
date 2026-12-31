use std::time::Duration;

use chrono::Utc;
use sea_orm::{ColumnTrait, EntityTrait, QueryFilter};
use tokio::time::interval;
use tracing::error;

use crate::entities::{account, session};
use crate::http::error::ApiError;
use crate::http::session::alive;
use crate::state::AppState;

/// @agent claude-opus-5-6
pub async fn run_hourly(state: AppState) {
    let mut hours = interval(Duration::from_secs(60 * 60));
    loop {
        hours.tick().await;
        state.rates.forget_old();
        if let Err(cause) = run(&state).await {
            error!(?cause, "cleanup failed");
        }
    }
}

/// @agent claude-opus-5-6
pub async fn run(state: &AppState) -> Result<(), ApiError> {
    session::Entity::delete_many()
        .filter(alive(Utc::now().naive_utc()).not())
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
