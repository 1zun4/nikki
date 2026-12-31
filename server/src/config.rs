use std::net::SocketAddr;
use std::num::NonZeroU32;
use std::path::PathBuf;

use anyhow::Result;
use figment::Figment;
use figment::providers::Env;
use ipnet::IpNet;
use schemars::JsonSchema;
use serde::de::DeserializeOwned;
use serde::{Deserialize, Serialize};

/// @agent claude-opus-5-6
#[derive(Debug, Clone, Deserialize)]
pub struct Config {
    pub database_url: String,
    pub public_host: String,
    pub deleted_accounts: PathBuf,
    #[serde(default = "every_address")]
    pub listen: SocketAddr,
    #[serde(default)]
    pub sign_up: SignUp,
    pub tunnel: Option<IpNet>,
    #[serde(skip)]
    pub limits: Limits,
}

/// @agent claude-opus-5-6
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, JsonSchema)]
#[serde(rename_all = "snake_case")]
pub enum SignUp {
    #[default]
    Closed,
    Invite,
    Open,
}

/// @agent claude-opus-5-6
#[derive(Debug, Clone, Deserialize)]
#[serde(default)]
pub struct Limits {
    pub request_bytes: usize,
    pub item_bytes: usize,
    pub account_items: u32,
    pub account_bytes: u64,
    pub account_sessions: u64,
    #[serde(rename = "account_requests_per_minute")]
    pub account_requests: NonZeroU32,
    #[serde(rename = "address_requests_per_minute")]
    pub address_requests: NonZeroU32,
}

impl Default for Limits {
    fn default() -> Self {
        Self {
            request_bytes: 1024 * 1024,
            item_bytes: 64 * 1024,
            account_items: 200_000,
            account_bytes: 256 * 1024 * 1024,
            account_sessions: 100,
            account_requests: NonZeroU32::new(600).expect("not zero"),
            address_requests: NonZeroU32::new(300).expect("not zero"),
        }
    }
}

impl Config {
    pub fn from_env() -> Result<Self> {
        Ok(Self {
            limits: from_env()?,
            ..from_env()?
        })
    }
}

/// @agent claude-opus-5-6
fn from_env<T: DeserializeOwned>() -> Result<T> {
    Ok(Figment::from(Env::raw()).extract()?)
}

/// @agent claude-opus-5-6
fn every_address() -> SocketAddr {
    SocketAddr::from(([0, 0, 0, 0], 8080))
}
