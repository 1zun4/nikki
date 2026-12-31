use std::any::TypeId;
use std::time::{Duration, Instant};

use aide::OperationInput;
use aide::generate::GenContext;
use aide::openapi::Operation;
use aide_doc::operation::{describe_body, describe_security};
use axum::extract::{FromRequest, Request};
use axum::http::{HeaderMap, Method};
use data_encoding::BASE64URL_NOPAD;
use ed25519_dalek::{Signature, VerifyingKey};
use moka::policy::EvictionPolicy;
use moka::sync::Cache;
use rand::random;
use schemars::JsonSchema;
use sea_orm::{ColumnTrait, EntityTrait, QueryFilter};
use serde::de::DeserializeOwned;
use serde_json::from_slice;

use crate::entities::account;
use crate::http::error::ApiError;
use crate::http::{body_exceeds_limit, credentials, read_body};
use crate::state::AppState;

pub const SCHEME: &str = "Signature";
pub const MAX_NONCES: u64 = 100_000;
pub const SIGNED_BODY_BYTES: usize = 4 * 1024;
const NONCE_LIFETIME: Duration = Duration::from_secs(60);

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
pub struct Nonces {
    cache: Cache<[u8; 32], Instant>,
    lifetime: Duration,
}

impl Default for Nonces {
    fn default() -> Self {
        Self::with(MAX_NONCES, NONCE_LIFETIME)
    }
}

impl Nonces {
    pub fn with(max_capacity: u64, lifetime: Duration) -> Self {
        Self {
            cache: Cache::builder()
                .max_capacity(max_capacity)
                .time_to_live(lifetime)
                .eviction_policy(EvictionPolicy::lru())
                .build(),
            lifetime,
        }
    }

    pub fn issue(&self) -> [u8; 32] {
        let nonce = random();
        self.cache.insert(nonce, Instant::now());
        nonce
    }

    pub fn take(&self, nonce: &[u8; 32]) -> bool {
        self.cache
            .remove(nonce)
            .is_some_and(|issued| issued.elapsed() < self.lifetime)
    }

    pub fn count(&self) -> u64 {
        self.cache.run_pending_tasks();
        self.cache.entry_count()
    }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
struct Proof {
    key: VerifyingKey,
    nonce: [u8; 32],
    signature: Signature,
}

impl Proof {
    fn read(headers: &HeaderMap) -> Option<Self> {
        let mut fields = credentials(headers, SCHEME)?.split('.');
        let key_bytes = decoded::<32>(fields.next()?)?;
        let key = VerifyingKey::from_bytes(&key_bytes).ok()?;
        let point = key.to_edwards();
        if point.is_small_order() || !point.is_torsion_free() {
            return None;
        }
        let proof = Self {
            key,
            nonce: decoded(fields.next()?)?,
            signature: Signature::from_bytes(&decoded(fields.next()?)?),
        };
        fields.next().is_none().then_some(proof)
    }
}

/// @agent claude-opus-5-6
fn decoded<const N: usize>(field: &str) -> Option<[u8; N]> {
    BASE64URL_NOPAD
        .decode(field.as_bytes())
        .ok()?
        .try_into()
        .ok()
}

/// @agent claude-opus-5-6
fn purpose(request: &Request) -> String {
    let path = request
        .uri()
        .path_and_query()
        .map_or("", |path| path.as_str());
    format!("{} {path}", request.method())
}

/// @agent claude-opus-5-6
pub fn signed_message(host: &str, purpose: &str, nonce: &[u8; 32], body: &[u8]) -> Vec<u8> {
    let nonce = BASE64URL_NOPAD.encode(nonce);
    [format!("{host}\n{purpose}\n{nonce}\n").as_bytes(), body].concat()
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
pub struct SignedBy<T> {
    pub key: VerifyingKey,
    pub body: T,
}

impl<T: DeserializeOwned> FromRequest<AppState> for SignedBy<T> {
    type Rejection = ApiError;

    async fn from_request(request: Request, state: &AppState) -> Result<Self, ApiError> {
        let max_bytes = if request.method() == Method::DELETE {
            0
        } else {
            SIGNED_BODY_BYTES.min(state.config.limits.request_bytes.get())
        };
        if body_exceeds_limit(request.headers(), request.body(), max_bytes) {
            return Err(ApiError::TooLarge);
        }
        let proof = Proof::read(request.headers())
            .filter(|proof| state.nonces.take(&proof.nonce))
            .ok_or(ApiError::Unauthorized)?;
        let purpose = purpose(&request);
        let (parts, body) = request.into_parts();
        let body = read_body(&parts.headers, body, max_bytes).await?;
        let message = signed_message(&state.config.public_host, &purpose, &proof.nonce, &body);
        proof
            .key
            .verify_strict(&message, &proof.signature)
            .map_err(|_| ApiError::Unauthorized)?;
        let body = if body.is_empty() { b"null" } else { &body[..] };
        Ok(Self {
            key: proof.key,
            body: from_slice(body).map_err(|error| ApiError::InvalidRequest(error.to_string()))?,
        })
    }
}

impl<T: JsonSchema + 'static> OperationInput for SignedBy<T> {
    fn operation_input(ctx: &mut GenContext, operation: &mut Operation) {
        describe_security(operation, SCHEME, [] as [&str; 0]);
        if TypeId::of::<T>() != TypeId::of::<()>() {
            describe_body::<T>(ctx, operation);
        }
    }
}

/// @agent claude-opus-5-6
pub struct Signed<T> {
    pub account: account::Model,
    pub body: T,
}

impl<T: DeserializeOwned + Send> FromRequest<AppState> for Signed<T> {
    type Rejection = ApiError;

    async fn from_request(request: Request, state: &AppState) -> Result<Self, ApiError> {
        let SignedBy { key, body } = SignedBy::from_request(request, state).await?;
        let account = account::Entity::find()
            .filter(account::Column::PublicKey.eq(key.to_bytes().to_vec()))
            .one(&state.db)
            .await?
            .ok_or(ApiError::UnknownAccount)?;
        state.rates.count_account(account.id)?;
        Ok(Self { account, body })
    }
}

impl<T: JsonSchema + 'static> OperationInput for Signed<T> {
    fn operation_input(ctx: &mut GenContext, operation: &mut Operation) {
        SignedBy::<T>::operation_input(ctx, operation);
    }
}
