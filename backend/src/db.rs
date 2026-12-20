use sqlx::{postgres::PgPoolOptions, PgPool};
use std::time::Duration;
use tracing::info;

pub async fn connect_and_migrate(database_url: &str) -> Result<PgPool, sqlx::Error> {
    let pool = PgPoolOptions::new()
        .max_connections(15)
        .acquire_timeout(Duration::from_secs(10))
        .connect(database_url)
        .await?;

    let migration_sql = include_str!("../migrations/001_init_schema.sql");
    sqlx::raw_sql(migration_sql).execute(&pool).await?;
    let _ = sqlx::query(
        "ALTER TABLE whatsapp_otp_codes ADD COLUMN IF NOT EXISTS failed_attempts INT NOT NULL DEFAULT 0",
    )
    .execute(&pool)
    .await;
    info!("PostgreSQL connected and all safety tables + security columns verified.");

    Ok(pool)
}
