use std::env::args;
use std::io::stderr;
use std::net::{IpAddr, Ipv4Addr, Ipv6Addr, SocketAddr};
use std::time::Duration;

use anyhow::{Context, Result, bail};
use axum::extract::ConnectInfo;
use axum::http::Request;
use hyper::body::Incoming;
use hyper::server::conn::http1::Builder as Http1Builder;
use hyper_util::rt::{TokioIo, TokioTimer};
use hyper_util::server::graceful::GracefulShutdown;
use hyper_util::service::TowerToHyperService;
use nikki_server::cleanup;
use nikki_server::config::Config;
use nikki_server::invitation;
use nikki_server::migration::Migrator;
use nikki_server::routes::router;
use nikki_server::state::AppState;
use sea_orm::{ConnectOptions, Database, DatabaseConnection};
use sea_orm_migration::MigratorTrait;
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::{TcpListener, TcpStream};
use tokio::signal::ctrl_c;
use tokio::signal::unix::{SignalKind, signal};
use tokio::time::{sleep, timeout};
use tokio::{pin, select, spawn};
use tower::ServiceExt;
use tracing::{info, warn};
use tracing_subscriber::{EnvFilter, fmt};

const HEADER_READ_TIMEOUT: Duration = Duration::from_secs(10);
const HEALTH_TIMEOUT: Duration = Duration::from_secs(2);

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[tokio::main]
async fn main() -> Result<()> {
    fmt()
        .with_env_filter(
            EnvFilter::try_from_default_env().unwrap_or_else(|_| EnvFilter::new("info")),
        )
        .with_writer(stderr)
        .init();
    match args().nth(1).as_deref() {
        None => {
            let config = Config::from_env()?;
            let db = connect(&config.database_url).await?;
            serve(AppState::new(db, config)).await
        }
        Some("invite") => {
            let database_url = Config::database_url_from_env()?;
            let db = connect(&database_url).await?;
            println!("{}", invitation::create(&db).await?);
            Ok(())
        }
        Some("health") => health().await,
        Some(other) => bail!("unknown command {other}, there is only `invite` and `health`"),
    }
}

/// @agent gemini-4-neon
async fn connect(database_url: &str) -> Result<DatabaseConnection> {
    let mut options = ConnectOptions::new(database_url);
    options.sqlx_logging(false);
    let db = Database::connect(options)
        .await
        .context("connecting to the database")?;
    Migrator::up(&db, None).await.context("migrating")?;
    Ok(db)
}

/// @agent gemini-4-neon
async fn health() -> Result<()> {
    let listen = Config::listen_from_env()?;
    let target = match listen.ip() {
        IpAddr::V4(ip) if ip.is_unspecified() => {
            SocketAddr::new(Ipv4Addr::LOCALHOST.into(), listen.port())
        }
        IpAddr::V6(ip) if ip.is_unspecified() => {
            SocketAddr::new(Ipv6Addr::LOCALHOST.into(), listen.port())
        }
        _ => listen,
    };
    let mut stream = timeout(HEALTH_TIMEOUT, TcpStream::connect(target))
        .await
        .context("connecting timed out")?
        .context("connecting to server")?;
    let request = format!("GET /server HTTP/1.1\r\nHost: {target}\r\nConnection: close\r\n\r\n");
    timeout(HEALTH_TIMEOUT, stream.write_all(request.as_bytes()))
        .await
        .context("writing request timed out")?
        .context("writing request")?;
    let mut response = [0u8; 32];
    let read = timeout(HEALTH_TIMEOUT, stream.read(&mut response))
        .await
        .context("reading response timed out")?
        .context("reading response")?;
    let line = String::from_utf8_lossy(&response[..read]);
    if !line.starts_with("HTTP/1.1 200") {
        bail!("unhealthy response: {}", line.lines().next().unwrap_or(""));
    }
    Ok(())
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
async fn serve(state: AppState) -> Result<()> {
    state
        .deleted_accounts
        .open()
        .await
        .context("opening DELETED_ACCOUNTS")?;
    cleanup::run(&state).await.context("initial cleanup")?;
    let app = router(state.clone())?;
    let listener = TcpListener::bind(state.config.listen).await?;
    info!(address = %state.config.listen, sign_up = ?state.config.sign_up, "listening");
    spawn(cleanup::run_hourly(state));
    let graceful = GracefulShutdown::new();
    let mut http = Http1Builder::new();
    http.timer(TokioTimer::new())
        .header_read_timeout(HEADER_READ_TIMEOUT);
    let shutdown = stopped();
    pin!(shutdown);
    loop {
        select! {
            _ = &mut shutdown => break,
            accepted = listener.accept() => {
                let (stream, peer) = match accepted {
                    Ok(pair) => pair,
                    Err(cause) => {
                        warn!(%cause, "accept failed");
                        sleep(Duration::from_secs(1)).await;
                        continue;
                    }
                };
                let service = app.clone().map_request(move |mut request: Request<Incoming>| {
                    request.extensions_mut().insert(ConnectInfo(peer));
                    request
                });
                let connection = http.serve_connection(
                    TokioIo::new(stream),
                    TowerToHyperService::new(service),
                );
                let connection = graceful.watch(connection);
                spawn(async move {
                    let _ = connection.await;
                });
            }
        }
    }
    graceful.shutdown().await;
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
