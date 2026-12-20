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
use axum::http::{header, HeaderValue, Method};
use tower_http::cors::CorsLayer;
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
        .allow_origin([
            HeaderValue::from_static("https://driveguard.vimsenterprise.com"),
            HeaderValue::from_static("https://driveguard.194-164-148-104.sslip.io"),
            HeaderValue::from_static("http://127.0.0.1:8080"),
            HeaderValue::from_static("http://localhost:3000"),
            HeaderValue::from_static("http://localhost:8080"),
        ])
        .allow_methods([
            Method::GET,
            Method::POST,
            Method::PUT,
            Method::DELETE,
            Method::OPTIONS,
        ])
        .allow_headers([header::AUTHORIZATION, header::CONTENT_TYPE, header::ACCEPT]);

    let app = routes::create_router(state).layer(cors);

    let listener = TcpListener::bind(&bind_addr)
        .await
        .expect("Failed to bind server port");

    info!("Driver Safety Rust Backend listening on http://{}", bind_addr);
    axum::serve(listener, app)
        .await
        .expect("Axum server crashed");
}
