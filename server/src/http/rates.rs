use std::hash::Hash;
use std::net::{IpAddr, Ipv6Addr, SocketAddr};
use std::sync::Arc;
use std::time::Duration;

use axum::extract::{ConnectInfo, Request, State};
use axum::http::HeaderMap;
use axum::middleware::Next;
use axum::response::Response;
use governor::clock::{Clock, DefaultClock};
use governor::{DefaultDirectRateLimiter, Quota, RateLimiter};
use ipnet::IpNet;
use moka::policy::EvictionPolicy;
use moka::sync::Cache;
use uuid::Uuid;

use crate::config::Limits;
use crate::http::error::ApiError;
use crate::state::AppState;

pub const MAX_ADDRESSES: u64 = 100_000;
const MAX_ACCOUNTS: u64 = 100_000;
const IDLE_LIFETIME: Duration = Duration::from_secs(120);

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
pub struct Rates {
    addresses: Cache<IpAddr, Arc<DefaultDirectRateLimiter>>,
    accounts: Cache<Uuid, Arc<DefaultDirectRateLimiter>>,
    address_quota: Quota,
    account_quota: Quota,
}

impl Rates {
    pub fn new(limits: &Limits) -> Self {
        Self::with_capacity(limits, MAX_ADDRESSES)
    }

    pub fn with_capacity(limits: &Limits, max_addresses: u64) -> Self {
        Self {
            addresses: Cache::builder()
                .max_capacity(max_addresses)
                .time_to_idle(IDLE_LIFETIME)
                .eviction_policy(EvictionPolicy::lru())
                .build(),
            accounts: Cache::builder()
                .max_capacity(MAX_ACCOUNTS)
                .time_to_idle(IDLE_LIFETIME)
                .eviction_policy(EvictionPolicy::lru())
                .build(),
            address_quota: Quota::per_minute(limits.address_requests),
            account_quota: Quota::per_minute(limits.account_requests),
        }
    }

    pub fn count_address_ip(&self, address: IpAddr) -> Result<(), ApiError> {
        count(&self.addresses, network(address), self.address_quota)
    }

    pub fn count_account(&self, id: Uuid) -> Result<(), ApiError> {
        count(&self.accounts, id, self.account_quota)
    }

    pub fn forget_old(&self) {
        self.addresses.run_pending_tasks();
        self.accounts.run_pending_tasks();
    }

    pub fn address_count(&self) -> u64 {
        self.addresses.run_pending_tasks();
        self.addresses.entry_count()
    }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
fn count<K: Hash + Eq + Send + Sync + 'static>(
    cache: &Cache<K, Arc<DefaultDirectRateLimiter>>,
    key: K,
    quota: Quota,
) -> Result<(), ApiError> {
    let limiter = cache.get_with(key, || Arc::new(RateLimiter::direct(quota)));
    limiter.check().map_err(|full| {
        ApiError::TooManyRequests(full.wait_time_from(DefaultClock::default().now()))
    })
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
pub async fn count_address(
    State(state): State<AppState>,
    ConnectInfo(peer): ConnectInfo<SocketAddr>,
    request: Request,
    next: Next,
) -> Result<Response, ApiError> {
    let address = client_address(peer.ip(), request.headers(), state.config.tunnel)?;
    state.rates.count_address_ip(address)?;
    Ok(next.run(request).await)
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
pub fn client_address(
    peer: IpAddr,
    headers: &HeaderMap,
    tunnel: Option<IpNet>,
) -> Result<IpAddr, ApiError> {
    let mut claimed = headers.get_all("CF-Connecting-IP").iter();
    let header = claimed.next();
    if claimed.next().is_some() {
        return Err(ApiError::InvalidRequest(
            "multiple CF-Connecting-IP headers".into(),
        ));
    }
    let peer = peer.to_canonical();
    if !tunnel.is_some_and(|tunnel| tunnel.contains(&peer)) {
        return Ok(peer);
    }
    Ok(header
        .and_then(|value| value.to_str().ok()?.parse::<IpAddr>().ok())
        .map_or(peer, |address| address.to_canonical()))
}

/// @agent claude-opus-5-6
pub fn network(address: IpAddr) -> IpAddr {
    match address {
        IpAddr::V4(_) => address,
        IpAddr::V6(address) => {
            Ipv6Addr::from_bits(address.to_bits() & !u128::from(u64::MAX)).into()
        }
    }
}
