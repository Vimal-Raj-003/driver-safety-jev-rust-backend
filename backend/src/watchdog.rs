use crate::config::AppConfig;
use crate::models::{EmergencyContact, SosIncident, Trip, User};
use crate::notifier::{build_google_maps_url, dispatch_emergency_alerts};
use chrono::Utc;
use sqlx::PgPool;
use std::time::Duration;
use tracing::{error, info, warn};
use uuid::Uuid;

/// Background Dead-Zone / No-Signal Watchdog:
/// Runs every 30 seconds on the Rust Server.
/// Even if the driver's phone enters a 0% signal forest/ghat zone or breaks in a crash:
/// - In `night_strict` mode (or if driver already had drowsiness warnings): alerts family after 2 mins of signal loss!
/// - In `morning_day` mode: alerts family after 5 mins of signal loss!
/// Sends the driver's LAST KNOWN GPS LOCATION automatically!
pub fn spawn_dead_zone_watchdog(pool: PgPool, config: AppConfig) {
    tokio::spawn(async move {
        let mut interval = tokio::time::interval(Duration::from_secs(30));
        info!("Dead-Zone Signal-Lost Watchdog started (checking active trips every 30s).");

        loop {
            interval.tick().await;
            if let Err(err) = check_stale_active_trips(&pool, &config).await {
                error!("Watchdog check error: {}", err);
            }
        }
    });
}

async fn check_stale_active_trips(pool: &PgPool, config: &AppConfig) -> Result<(), sqlx::Error> {
    // Find active driving trips that haven't already triggered a watchdog alert
    // and have valid last_lat / last_lng coordinates
    let active_trips: Vec<Trip> = sqlx::query_as::<_, Trip>(
        r#"
        SELECT * FROM trips
        WHERE status = 'driving'
          AND watchdog_alerted = FALSE
          AND last_lat IS NOT NULL
          AND last_lng IS NOT NULL
        "#,
    )
    .fetch_all(pool)
    .await?;

    let now = Utc::now();

    for trip in active_trips {
        let elapsed_secs = (now - trip.last_heartbeat_at).num_seconds();
        // Stricter 2-minute timeout at Night or if driver already had sleep warnings!
        let timeout_secs = if trip.safety_mode == "night_strict" || trip.drowsiness_warning_count > 0 {
            120
        } else {
            300
        };

        if elapsed_secs < timeout_secs {
            continue;
        }

        let lat = trip.last_lat.unwrap_or(0.0);
        let lng = trip.last_lng.unwrap_or(0.0);

        warn!(
            "Watchdog detected SIGNAL LOST for trip {} ({}s without heartbeat, mode={})!",
            trip.id, elapsed_secs, trip.safety_mode
        );

        let user_opt: Option<User> = sqlx::query_as::<_, User>("SELECT * FROM users WHERE id = $1")
            .bind(trip.user_id)
            .fetch_optional(pool)
            .await?;

        let Some(user) = user_opt else {
            continue;
        };

        let contacts: Vec<EmergencyContact> = sqlx::query_as::<_, EmergencyContact>(
            "SELECT * FROM emergency_contacts WHERE user_id = $1 ORDER BY is_primary DESC",
        )
        .bind(user.id)
        .fetch_all(pool)
        .await?;

        let maps_url = build_google_maps_url(lat, lng);
        let incident_id = Uuid::new_v4();
        let notes = format!(
            "AUTO WATCHDOG: Phone signal lost for {} seconds (Drowsiness warnings before signal loss: {}). Last known GPS coordinates attached.",
            elapsed_secs, trip.drowsiness_warning_count
        );

        let incident: SosIncident = sqlx::query_as::<_, SosIncident>(
            r#"
            INSERT INTO sos_incidents
                (id, user_id, trip_id, incident_type, safety_mode, latitude, longitude, speed_kmh,
                 google_maps_url, emergency_dial_number, was_offline_queued, status, notes)
            VALUES ($1, $2, $3, 'signal_lost_watchdog', $4, $5, $6, $7, $8, $9, FALSE, 'active', $10)
            RETURNING *
            "#,
        )
        .bind(incident_id)
        .bind(user.id)
        .bind(Some(trip.id))
        .bind(&trip.safety_mode)
        .bind(lat)
        .bind(lng)
        .bind(trip.current_speed_kmh)
        .bind(&maps_url)
        .bind(&user.preferred_emergency_number)
        .bind(&notes)
        .fetch_one(pool)
        .await?;

        sqlx::query("UPDATE trips SET watchdog_alerted = TRUE, status = 'signal_lost' WHERE id = $1")
            .bind(trip.id)
            .execute(pool)
            .await?;

        dispatch_emergency_alerts(pool, config, &user, &contacts, &incident).await;
    }

    Ok(())
}
