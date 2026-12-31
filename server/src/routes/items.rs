use std::collections::HashMap;

use axum::extract::State;
use schemars::JsonSchema;
use sea_orm::ActiveValue::{Set, Unchanged};
use sea_orm::sea_query::OnConflict;
use sea_orm::{ColumnTrait, EntityTrait, QueryFilter, QueryOrder, QuerySelect, TransactionTrait};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

use crate::entities::{account, item};
use crate::http::error::ApiError;
use crate::http::extract::{Json, Query};
use crate::http::input::Base64;
use crate::http::session::Session;
use crate::state::AppState;

/// @agent claude-opus-5-6
#[derive(Deserialize, JsonSchema)]
pub struct NewItem {
    id: Base64,
    replaces: Option<u64>,
    data: Base64,
}

/// @agent claude-opus-5-6
#[derive(Serialize, JsonSchema)]
#[serde(rename_all = "camelCase")]
pub struct Stored {
    last_number: u64,
}

/// @agent claude-opus-5-6
pub async fn store(
    State(state): State<AppState>,
    Session(session): Session,
    Json(new): Json<Vec<NewItem>>,
) -> Result<Json<Stored>, ApiError> {
    let limits = &state.config.limits;
    if new.iter().any(|item| item.id.0.len() != 32) {
        return Err(ApiError::InvalidRequest("an id has 32 bytes".into()));
    }
    if new.iter().any(|item| item.data.0.len() > limits.item_bytes) {
        return Err(ApiError::TooLarge);
    }
    let transaction = state.db.begin().await?;
    let mut account = account::Entity::find_by_id(session.account_id)
        .lock_exclusive()
        .one(&transaction)
        .await?
        .ok_or(ApiError::Unauthorized)?;
    let mut known: HashMap<Vec<u8>, (u64, u32)> = item::Entity::find()
        .select_only()
        .columns([item::Column::Id, item::Column::Number, item::Column::Size])
        .filter(item::Column::AccountId.eq(account.id))
        .filter(item::Column::Id.is_in(new.iter().map(|item| item.id.0.clone())))
        .into_tuple::<(Vec<u8>, u64, u32)>()
        .all(&transaction)
        .await?
        .into_iter()
        .map(|(id, number, size)| (id, (number, size)))
        .collect();
    let mut rows = Vec::with_capacity(new.len());
    for NewItem { id, replaces, data } in new {
        let size = data.0.len() as u32;
        account.last_number += 1;
        let before = known.insert(id.0.clone(), (account.last_number, size));
        if before.map(|(number, _)| number) != replaces {
            return Err(ApiError::Outdated);
        }
        match before {
            Some((_, before)) => account.bytes -= u64::from(before),
            None => account.items += 1,
        }
        account.bytes += u64::from(size);
        rows.push(item::ActiveModel {
            account_id: Set(account.id),
            id: Set(id.0),
            number: Set(account.last_number),
            size: Set(size),
            data: Set(data.0),
        });
    }
    if account.items > limits.account_items || account.bytes > limits.account_bytes {
        return Err(ApiError::AccountFull);
    }
    let last_number = account.last_number;
    if !rows.is_empty() {
        item::Entity::insert_many(rows)
            .on_conflict(
                OnConflict::columns([item::Column::AccountId, item::Column::Id])
                    .update_columns([item::Column::Number, item::Column::Size, item::Column::Data])
                    .to_owned(),
            )
            .exec_without_returning(&transaction)
            .await?;
        account::Entity::update(account::ActiveModel {
            id: Unchanged(account.id),
            last_number: Set(last_number),
            items: Set(account.items),
            bytes: Set(account.bytes),
            ..Default::default()
        })
        .exec(&transaction)
        .await?;
    }
    transaction.commit().await?;
    Ok(Json(Stored { last_number }))
}

/// @agent claude-opus-5-6
#[derive(Deserialize, JsonSchema)]
pub struct After {
    #[serde(default)]
    after: u64,
}

/// @agent claude-opus-5-6
#[derive(Serialize, JsonSchema)]
pub struct StoredItem {
    id: Base64,
    number: u64,
    data: Base64,
}

/// @agent claude-opus-5-6
#[derive(Serialize, JsonSchema)]
#[serde(rename_all = "camelCase")]
pub struct Page {
    items: Vec<StoredItem>,
    last_number: u64,
}

/// @agent claude-opus-5-6
pub async fn list(
    State(state): State<AppState>,
    Session(session): Session,
    Query(After { after }): Query<After>,
) -> Result<Json<Page>, ApiError> {
    let last_number = last_number(&state, session.account_id).await?;
    let newer = item::Entity::find()
        .filter(item::Column::AccountId.eq(session.account_id))
        .filter(item::Column::Number.gt(after))
        .order_by_asc(item::Column::Number);
    let mut room = state.config.limits.request_bytes as i64;
    let page_end = newer
        .clone()
        .select_only()
        .columns([item::Column::Number, item::Column::Size])
        .limit(1000)
        .into_tuple::<(u64, u32)>()
        .all(&state.db)
        .await?
        .into_iter()
        .take_while(|(_, size)| {
            let fits = room > 0;
            room -= i64::from(*size);
            fits
        })
        .last()
        .map_or(after, |(number, _)| number);
    let items = newer
        .filter(item::Column::Number.lte(page_end))
        .all(&state.db)
        .await?
        .into_iter()
        .map(|item| StoredItem {
            id: Base64(item.id),
            number: item.number,
            data: Base64(item.data),
        })
        .collect();
    Ok(Json(Page { items, last_number }))
}

/// @agent claude-opus-5-6
async fn last_number(state: &AppState, account: Uuid) -> Result<u64, ApiError> {
    account::Entity::find_by_id(account)
        .one(&state.db)
        .await?
        .map(|account| account.last_number)
        .ok_or(ApiError::Unauthorized)
}
