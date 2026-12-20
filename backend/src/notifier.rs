use crate::config::AppConfig;
use crate::models::{EmergencyContact, SosIncident, User};
use serde_json::json;
use sqlx::PgPool;
use tracing::{info, warn};
use uuid::Uuid;

pub fn build_google_maps_url(lat: f64, lng: f64) -> String {
    format!("https://www.google.com/maps?q={:.6},{:.6}", lat, lng)
}

pub fn build_sms_alert_message(
    user: &User,
    incident: &SosIncident,
    live_tracking_url: &str,
) -> String {
    let mode_tag = if incident.safety_mode == "night_strict" {
        "NIGHT HIGH-RISK"
    } else {
        "DAY"
    };
    format!(
        "SOS EMERGENCY ({})! {} ({}, Vehicle: {}, Blood: {}) is UNRESPONSIVE ({}) at {:.0} km/h! Map: {} | Live Track: {} | Call 112 if unreachable.",
        mode_tag,
        user.full_name,
        user.mobile_number,
        if user.vehicle_number.is_empty() { "N/A" } else { &user.vehicle_number },
        if user.blood_group.is_empty() { "N/A" } else { &user.blood_group },
        incident.incident_type,
        incident.speed_kmh,
        incident.google_maps_url,
        live_tracking_url
    )
}

/// Dispatches emergency notifications to all saved contacts (Wife / Family)
/// and logs every notification in PostgreSQL `alert_notifications`.
pub async fn dispatch_emergency_alerts(
    pool: &PgPool,
    config: &AppConfig,
    user: &User,
    contacts: &[EmergencyContact],
    incident: &SosIncident,
) -> Vec<String> {
    let live_tracking_url = format!("{}/track/{}", config.public_base_url, incident.id);
    let message_body = build_sms_alert_message(user, incident, &live_tracking_url);
    let http_client = reqwest::Client::new();
    let mut notified_summary = Vec::new();

    if contacts.is_empty() {
        info!("SOS ALERT [No family contacts saved yet]: {}", message_body);
    }

    for contact in contacts {
        let mut channel = "app_sms_and_server_alert".to_string();
        let mut delivery_status = "dispatched".to_string();

        // Optional Free Telegram Instant Alert if Telegram Bot Token + Chat ID exist
        if let (Some(bot_token), Some(chat_id)) =
            (&config.telegram_bot_token, &contact.telegram_chat_id)
        {
            if !chat_id.trim().is_empty() {
                let tg_url = format!("https://api.telegram.org/bot{}/sendMessage", bot_token);
                match http_client
                    .post(&tg_url)
                    .json(&json!({
                        "chat_id": chat_id,
                        "text": message_body,
                    }))
                    .send()
                    .await
                {
                    Ok(resp) if resp.status().is_success() => {
                        channel = "telegram_bot_and_sms".to_string();
                        delivery_status = "delivered".to_string();
                    }
                    Ok(resp) => {
                        warn!("Telegram alert non-200 status: {}", resp.status());
                    }
                    Err(e) => {
                        warn!("Telegram alert network error: {}", e);
                    }
                }
            }
        }

        info!(
            "🚨 EMERGENCY ALERT -> {} ({}, {}): {}",
            contact.contact_name, contact.relation, contact.phone_number, message_body
        );

        let _ = sqlx::query(
            r#"
            INSERT INTO alert_notifications
                (id, incident_id, contact_name, contact_phone, channel, message_body, delivery_status)
            VALUES ($1, $2, $3, $4, $5, $6, $7)
            "#,
        )
        .bind(Uuid::new_v4())
        .bind(incident.id)
        .bind(&contact.contact_name)
        .bind(&contact.phone_number)
        .bind(&channel)
        .bind(&message_body)
        .bind(&delivery_status)
        .execute(pool)
        .await;

        notified_summary.push(format!(
            "{} ({}) - {}",
            contact.contact_name, contact.relation, contact.phone_number
        ));
    }

    notified_summary
}
