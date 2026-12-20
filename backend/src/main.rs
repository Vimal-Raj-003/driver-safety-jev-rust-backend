mod auth;
mod config;
mod db;
mod handlers;
mod jev;
mod models;
mod notifier;
mod routes;
mod safety;
mod watchdog;

use crate::config::AppConfig;
use sqlx::PgPool;
use std::sync::Arc;
use tokio::net::TcpListener;
use tower_http::cors::{Any, CorsLayer};
use tracing::info;

pub struct AppState {
    pub pool: PgPool,
    pub config: AppConfig,
}

#[tokio::main]
async fn main() {
    let _ = dotenvy::dotenv();

    tracing_subscriber::fmt()
        .with_env_filter(
            tracing_subscriber::EnvFilter::try_from_default_env()
                .unwrap_or_else(|_| "driver_safety_backend=info,tower_http=info".into()),
        )
        .init();

    let config = AppConfig::from_env();
    info!("Connecting to PostgreSQL...");

    let pool = db::connect_and_migrate(&config.database_url)
        .await
        .expect("Failed to connect to PostgreSQL. Check DATABASE_URL in .env");

    watchdog::spawn_dead_zone_watchdog(pool.clone(), config.clone());

    let bind_addr = format!("{}:{}", config.host, config.port);
    let state = Arc::new(AppState { pool, config });

    let cors = CorsLayer::new()
        .allow_origin(Any)
        .allow_methods(Any)
        .allow_headers(Any);

    let app = routes::create_router(state).layer(cors);

    let listener = TcpListener::bind(&bind_addr)
        .await
        .expect("Failed to bind server port");

    info!("Driver Safety Rust Backend listening on http://{}", bind_addr);
    axum::serve(listener, app)
        .await
        .expect("Axum server crashed");
}
