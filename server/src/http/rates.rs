use std::hash::Hash;
use std::net::{IpAddr, Ipv6Addr, SocketAddr};

use axum::extract::{ConnectInfo, Request, State};
use axum::http::HeaderMap;
use axum::middleware::Next;
use axum::response::Response;
use governor::clock::{Clock, DefaultClock};
use governor::{DefaultKeyedRateLimiter, Quota};
use ipnet::IpNet;
use uuid::Uuid;

use crate::config::Limits;
use crate::http::error::ApiError;
use crate::state::AppState;

/// @agent claude-opus-5-6
pub struct Rates {
    addresses: DefaultKeyedRateLimiter<IpAddr>,
    accounts: DefaultKeyedRateLimiter<Uuid>,
}

impl Rates {
    pub fn new(limits: &Limits) -> Self {
        Self {
            addresses: DefaultKeyedRateLimiter::keyed(Quota::per_minute(limits.address_requests)),
            accounts: DefaultKeyedRateLimiter::keyed(Quota::per_minute(limits.account_requests)),
        }
    }

    pub fn count_account(&self, id: Uuid) -> Result<(), ApiError> {
        count(&self.accounts, id)
    }

    pub fn forget_old(&self) {
        self.addresses.retain_recent();
        self.accounts.retain_recent();
    }
}

/// @agent claude-opus-5-6
fn count<K: Hash + Eq + Clone>(
    limiter: &DefaultKeyedRateLimiter<K>,
    key: K,
) -> Result<(), ApiError> {
    limiter.check_key(&key).map_err(|full| {
        ApiError::TooManyRequests(full.wait_time_from(DefaultClock::default().now()))
    })
}

/// @agent claude-opus-5-6
pub async fn count_address(
    State(state): State<AppState>,
    ConnectInfo(peer): ConnectInfo<SocketAddr>,
    request: Request,
    next: Next,
) -> Result<Response, ApiError> {
    let address = client_address(peer.ip(), request.headers(), state.config.tunnel);
    count(&state.rates.addresses, network(address))?;
    Ok(next.run(request).await)
}

/// @agent claude-opus-5-6
pub fn client_address(peer: IpAddr, headers: &HeaderMap, tunnel: Option<IpNet>) -> IpAddr {
    let peer = peer.to_canonical();
    if !tunnel.is_some_and(|tunnel| tunnel.contains(&peer)) {
        return peer;
    }
    headers
        .get("CF-Connecting-IP")
        .and_then(|value| value.to_str().ok()?.parse::<IpAddr>().ok())
        .map_or(peer, |address| address.to_canonical())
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
