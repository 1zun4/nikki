use std::env::args;
use std::io::stderr;
use std::net::SocketAddr;

use anyhow::{Context, Result, bail};
use axum::serve as serve_axum;
use nikki_server::cleanup;
use nikki_server::config::Config;
use nikki_server::invitation;
use nikki_server::migration::Migrator;
use nikki_server::routes::router;
use nikki_server::state::AppState;
use sea_orm::{ConnectOptions, Database};
use sea_orm_migration::MigratorTrait;
use tokio::net::TcpListener;
use tokio::signal::ctrl_c;
use tokio::signal::unix::{SignalKind, signal};
use tokio::{select, spawn};
use tracing::info;
use tracing_subscriber::{EnvFilter, fmt};

/// @agent claude-opus-5-6
#[tokio::main]
async fn main() -> Result<()> {
    fmt()
        .with_env_filter(
            EnvFilter::try_from_default_env().unwrap_or_else(|_| EnvFilter::new("info")),
        )
        .with_writer(stderr)
        .init();
    let config = Config::from_env()?;
    let mut options = ConnectOptions::new(&config.database_url);
    options.sqlx_logging(false);
    let db = Database::connect(options)
        .await
        .context("connecting to the database")?;
    Migrator::up(&db, None).await.context("migrating")?;
    match args().nth(1).as_deref() {
        None => serve(AppState::new(db, config)).await,
        Some("invite") => {
            println!("{}", invitation::create(&db).await?);
            Ok(())
        }
        Some(other) => bail!("unknown command {other}, there is only `invite`"),
    }
}

/// @agent claude-opus-5-6
async fn serve(state: AppState) -> Result<()> {
    state
        .deleted_accounts
        .open()
        .await
        .context("opening DELETED_ACCOUNTS")?;
    let app = router(state.clone())?;
    let listener = TcpListener::bind(state.config.listen).await?;
    info!(address = %state.config.listen, sign_up = ?state.config.sign_up, "listening");
    spawn(cleanup::run_hourly(state));
    serve_axum(
        listener,
        app.into_make_service_with_connect_info::<SocketAddr>(),
    )
    .with_graceful_shutdown(stopped())
    .await?;
    Ok(())
}

/// @agent claude-opus-5-6
async fn stopped() {
    let mut terminate = signal(SignalKind::terminate()).expect("signals can be handled");
    select! {
        _ = ctrl_c() => {}
        _ = terminate.recv() => {}
    }
}
