use std::sync::Arc;

use sea_orm::DatabaseConnection;

use crate::config::Config;
use crate::deleted_accounts::DeletedAccounts;
use crate::http::rates::Rates;
use crate::http::signature::Nonces;

/// @agent claude-opus-5-6
#[derive(Clone)]
pub struct AppState {
    pub db: DatabaseConnection,
    pub config: Arc<Config>,
    pub nonces: Arc<Nonces>,
    pub rates: Arc<Rates>,
    pub deleted_accounts: Arc<DeletedAccounts>,
}

impl AppState {
    pub fn new(db: DatabaseConnection, config: Config) -> Self {
        Self {
            db,
            nonces: Arc::default(),
            rates: Arc::new(Rates::new(&config.limits)),
            deleted_accounts: Arc::new(DeletedAccounts::new(config.deleted_accounts.clone())),
            config: Arc::new(config),
        }
    }
}
