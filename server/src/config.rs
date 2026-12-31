use std::net::SocketAddr;
use std::num::{NonZeroU32, NonZeroU64, NonZeroUsize};
use std::path::PathBuf;

use figment::Figment;
use figment::providers::Env;
use ipnet::IpNet;
use schemars::JsonSchema;
use serde::de::DeserializeOwned;
use serde::{Deserialize, Serialize};
use thiserror::Error;

/// @agent gemini-4-neon
#[derive(Debug, Error)]
pub enum ConfigError {
    #[error("{0}")]
    Env(#[from] Box<figment::Error>),
    #[error("{0} must not be blank")]
    Blank(&'static str),
    #[error("{0} must not contain whitespace or control characters")]
    Invalid(&'static str),
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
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
/// @agent gemini-4-neon
#[derive(Debug, Clone, Deserialize)]
#[serde(default)]
pub struct Limits {
    pub request_bytes: NonZeroUsize,
    pub item_bytes: NonZeroUsize,
    pub account_items: NonZeroU32,
    pub account_bytes: NonZeroU64,
    pub account_sessions: NonZeroU64,
    #[serde(rename = "account_requests_per_minute")]
    pub account_requests: NonZeroU32,
    #[serde(rename = "address_requests_per_minute")]
    pub address_requests: NonZeroU32,
}

impl Default for Limits {
    fn default() -> Self {
        Self {
            request_bytes: NonZeroUsize::new(1024 * 1024).expect("not zero"),
            item_bytes: NonZeroUsize::new(64 * 1024).expect("not zero"),
            account_items: NonZeroU32::new(200_000).expect("not zero"),
            account_bytes: NonZeroU64::new(256 * 1024 * 1024).expect("not zero"),
            account_sessions: NonZeroU64::new(100).expect("not zero"),
            account_requests: NonZeroU32::new(600).expect("not zero"),
            address_requests: NonZeroU32::new(300).expect("not zero"),
        }
    }
}

/// @agent gemini-4-neon
#[derive(Deserialize)]
struct DatabaseOnly {
    database_url: String,
}

/// @agent gemini-4-neon
#[derive(Deserialize)]
struct ListenOnly {
    #[serde(default = "every_address")]
    listen: SocketAddr,
}

impl Config {
    pub fn from_env() -> Result<Self, ConfigError> {
        let mut config: Self = from_env()?;
        config.limits = from_env()?;
        validate_non_blank("DATABASE_URL", &config.database_url)?;
        validate_non_blank("PUBLIC_HOST", &config.public_host)?;
        if config
            .public_host
            .chars()
            .any(|ch| ch.is_whitespace() || ch.is_control())
        {
            return Err(ConfigError::Invalid("PUBLIC_HOST"));
        }
        if config
            .deleted_accounts
            .as_os_str()
            .to_string_lossy()
            .trim()
            .is_empty()
        {
            return Err(ConfigError::Blank("DELETED_ACCOUNTS"));
        }
        Ok(config)
    }

    pub fn database_url_from_env() -> Result<String, ConfigError> {
        let DatabaseOnly { database_url } = from_env()?;
        validate_non_blank("DATABASE_URL", &database_url)?;
        Ok(database_url)
    }

    pub fn listen_from_env() -> Result<SocketAddr, ConfigError> {
        let ListenOnly { listen } = from_env()?;
        Ok(listen)
    }
}

/// @agent gemini-4-neon
fn validate_non_blank(name: &'static str, value: &str) -> Result<(), ConfigError> {
    if value.trim().is_empty() {
        return Err(ConfigError::Blank(name));
    }
    Ok(())
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
fn from_env<T: DeserializeOwned>() -> Result<T, ConfigError> {
    Figment::from(Env::raw())
        .extract()
        .map_err(|error| ConfigError::Env(Box::new(error)))
}

/// @agent claude-opus-5-6
fn every_address() -> SocketAddr {
    SocketAddr::from(([0, 0, 0, 0], 8080))
}
