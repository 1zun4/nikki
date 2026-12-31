use std::collections::{HashMap, HashSet};
use std::time::Duration;

use aide::OperationInput;
use aide::generate::GenContext;
use aide::openapi::Operation;
use aide_doc::operation::describe_body;
use axum::extract::{FromRequest, Request, State};
use schemars::JsonSchema;
use sea_orm::ActiveValue::{Set, Unchanged};
use sea_orm::sea_query::OnConflict;
use sea_orm::{
    AccessMode, ColumnTrait, ConnectionTrait, EntityTrait, IsolationLevel, QueryFilter, QueryOrder,
    QuerySelect, TransactionTrait,
};
use serde::de::DeserializeOwned;
use serde::{Deserialize, Serialize};
use serde_json::from_slice;
use tokio::sync::OwnedSemaphorePermit;
use tokio::time::timeout;
use uuid::Uuid;

use crate::entities::{account, item};
use crate::http::error::ApiError;
use crate::http::extract::{Json, Query};
use crate::http::input::{Base64, ItemId};
use crate::http::session::Session;
use crate::http::{body_exceeds_limit, read_body};
use crate::state::AppState;

const MAX_UPLOAD_ITEMS: usize = 1000;
const UPLOAD_WAIT: Duration = Duration::from_secs(1);

/// @agent gemini-4-neon
pub struct Upload<T> {
    pub body: T,
    _permit: OwnedSemaphorePermit,
}

impl<T: DeserializeOwned> FromRequest<AppState> for Upload<T> {
    type Rejection = ApiError;

    async fn from_request(request: Request, state: &AppState) -> Result<Self, ApiError> {
        let limit = state.config.limits.request_bytes.get();
        if body_exceeds_limit(request.headers(), request.body(), limit) {
            return Err(ApiError::TooLarge);
        }
        let permit = timeout(UPLOAD_WAIT, state.uploads.clone().acquire_owned())
            .await
            .map_err(|_| ApiError::ServerBusy)?
            .map_err(|_| ApiError::ServerBusy)?;
        let (parts, body) = request.into_parts();
        let body = read_body(&parts.headers, body, limit).await?;
        let body = from_slice(&body)
            .map_err(|error| ApiError::InvalidRequest(format!("JSON: {error}")))?;
        Ok(Self {
            body,
            _permit: permit,
        })
    }
}

impl<T: JsonSchema + 'static> OperationInput for Upload<T> {
    fn operation_input(ctx: &mut GenContext, operation: &mut Operation) {
        describe_body::<T>(ctx, operation);
    }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[derive(Deserialize, JsonSchema)]
pub struct NewItem {
    id: ItemId,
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
/// @agent gemini-4-neon
pub async fn store(
    State(state): State<AppState>,
    Session(session): Session,
    Upload { body: new, _permit }: Upload<Vec<NewItem>>,
) -> Result<Json<Stored>, ApiError> {
    let limits = &state.config.limits;
    if new.len() > MAX_UPLOAD_ITEMS {
        return Err(ApiError::TooManyItems);
    }
    let mut seen = HashSet::with_capacity(new.len());
    if new.iter().any(|item| !seen.insert(item.id)) {
        return Err(ApiError::DuplicateItem);
    }
    if new
        .iter()
        .any(|item| item.data.0.len() > limits.item_bytes.get())
    {
        return Err(ApiError::TooLarge);
    }
    let transaction = state.db.begin().await?;
    let mut account = account::Entity::find_by_id(session.account_id)
        .lock_exclusive()
        .one(&transaction)
        .await?
        .ok_or(ApiError::Unauthorized)?;
    let mut known: HashMap<[u8; 32], (u64, u32)> = item::Entity::find()
        .select_only()
        .columns([item::Column::Id, item::Column::Number, item::Column::Size])
        .filter(item::Column::AccountId.eq(account.id))
        .filter(item::Column::Id.is_in(new.iter().map(|item| item.id.0.to_vec())))
        .into_tuple::<(Vec<u8>, u64, u32)>()
        .all(&transaction)
        .await?
        .into_iter()
        .filter_map(|(id, number, size)| Some((id.try_into().ok()?, (number, size))))
        .collect();
    let mut rows = Vec::with_capacity(new.len());
    for NewItem { id, replaces, data } in new {
        let size = data.0.len() as u32;
        account.last_number += 1;
        let before = known.insert(id.0, (account.last_number, size));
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
            id: Set(id.0.to_vec()),
            number: Set(account.last_number),
            size: Set(size),
            data: Set(data.0),
        });
    }
    if account.items > limits.account_items.get() || account.bytes > limits.account_bytes.get() {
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
/// @agent gemini-4-neon
#[derive(Serialize, JsonSchema)]
pub struct StoredItem {
    id: ItemId,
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
/// @agent gemini-4-neon
pub async fn list(
    State(state): State<AppState>,
    Session(session): Session,
    Query(After { after }): Query<After>,
) -> Result<Json<Page>, ApiError> {
    let transaction = state
        .db
        .begin_with_config(
            Some(IsolationLevel::RepeatableRead),
            Some(AccessMode::ReadOnly),
        )
        .await?;
    let last_number = last_number(&transaction, session.account_id).await?;
    let newer = item::Entity::find()
        .filter(item::Column::AccountId.eq(session.account_id))
        .filter(item::Column::Number.gt(after))
        .filter(item::Column::Number.lte(last_number))
        .order_by_asc(item::Column::Number);
    let mut room = state.config.limits.request_bytes.get() as i64;
    let mut taken = 0usize;
    let page_end = newer
        .clone()
        .select_only()
        .columns([item::Column::Number, item::Column::Size])
        .limit(1000)
        .into_tuple::<(u64, u32)>()
        .all(&transaction)
        .await?
        .into_iter()
        .take_while(|(_, size)| {
            room -= i64::from(*size);
            let fits = taken == 0 || room >= 0;
            if fits {
                taken += 1;
            }
            fits
        })
        .last()
        .map_or(after, |(number, _)| number);
    let items = newer
        .filter(item::Column::Number.lte(page_end))
        .all(&transaction)
        .await?
        .into_iter()
        .filter_map(|item| {
            Some(StoredItem {
                id: ItemId(item.id.try_into().ok()?),
                number: item.number,
                data: Base64(item.data),
            })
        })
        .collect();
    transaction.commit().await?;
    Ok(Json(Page { items, last_number }))
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
async fn last_number<C: ConnectionTrait>(db: &C, account: Uuid) -> Result<u64, ApiError> {
    account::Entity::find_by_id(account)
        .one(db)
        .await?
        .map(|account| account.last_number)
        .ok_or(ApiError::Unauthorized)
}
