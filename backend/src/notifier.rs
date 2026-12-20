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

        // Optional Cloud PSTN Voice Call & SMS via Twilio REST API (works even from Browser / Hostinger!)
        if let (Some(sid), Some(token), Some(from_num)) = (
            &config.twilio_account_sid,
            &config.twilio_auth_token,
            &config.twilio_from_number,
        ) {
            let clean_raw: String = contact
                .phone_number
                .chars()
                .filter(|c| c.is_ascii_digit() || *c == '+')
                .collect();
            let e164_to = if clean_raw.starts_with('+') {
                clean_raw
            } else if clean_raw.len() == 10 {
                format!("+91{}", clean_raw)
            } else {
                format!("+{}", clean_raw)
            };

            let twiml = format!(
                "<Response><Say voice=\"alice\" language=\"en-IN\">Emergency Alert from Drive Guard. Driver {}, phone {}, vehicle {}, did not respond to the wake alarm for 10 seconds. Live GPS location has been sent to your phone.</Say></Response>",
                user.full_name, user.mobile_number, user.vehicle_number
            );
            let call_url = format!(
                "https://api.twilio.com/2010-04-01/Accounts/{}/Calls.json",
                sid
            );
            if let Ok(resp) = http_client
                .post(&call_url)
                .basic_auth(sid, Some(token))
                .form(&[
                    ("To", e164_to.as_str()),
                    ("From", from_num.as_str()),
                    ("Twiml", twiml.as_str()),
                ])
                .send()
                .await
            {
                if let Ok(val) = resp.json::<serde_json::Value>().await {
                    if let Some(call_sid) = val.get("sid").and_then(|s| s.as_str()) {
                        channel = "twilio_pstn_voice_call".to_string();
                        delivery_status = format!("call_sid:{}", call_sid);
                    }
                }
            }

            // Also send SMS with Live GPS Map Link
            let sms_url = format!(
                "https://api.twilio.com/2010-04-01/Accounts/{}/Messages.json",
                sid
            );
            let _ = http_client
                .post(&sms_url)
                .basic_auth(sid, Some(token))
                .form(&[
                    ("To", e164_to.as_str()),
                    ("From", from_num.as_str()),
                    ("Body", message_body.as_str()),
                ])
                .send()
                .await;
        }

        // Optional Custom Telephony Webhook (Exotel / Vobiz / n8n Voice Call Gateway)
        if let Some(webhook_url) = &config.voice_call_webhook_url {
            let _ = http_client
                .post(webhook_url)
                .json(&json!({
                    "event": "PLACE_EMERGENCY_CALL",
                    "incident_id": incident.id,
                    "from_driver_phone": user.mobile_number,
                    "driver_name": user.full_name,
                    "vehicle_number": user.vehicle_number,
                    "to_family_name": contact.contact_name,
                    "to_family_phone": contact.phone_number,
                    "google_maps_url": incident.google_maps_url,
                    "live_tracking_url": live_tracking_url,
                    "message": message_body
                }))
                .send()
                .await;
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

/// Immediately cuts / hangs up any in-progress emergency voice call when the driver wakes up and opens their eyes!
pub async fn cancel_active_emergency_calls(
    pool: &PgPool,
    config: &AppConfig,
    incident_id: Uuid,
) {
    let http_client = reqwest::Client::new();
    let rows: Vec<(Uuid, String)> = sqlx::query_as(
        "SELECT id, delivery_status FROM alert_notifications WHERE incident_id = $1",
    )
    .bind(incident_id)
    .fetch_all(pool)
    .await
    .unwrap_or_default();

    if let (Some(sid), Some(token)) = (&config.twilio_account_sid, &config.twilio_auth_token) {
        for (notif_id, status) in &rows {
            if let Some(call_sid) = status.strip_prefix("call_sid:") {
                let hangup_url = format!(
                    "https://api.twilio.com/2010-04-01/Accounts/{}/Calls/{}.json",
                    sid, call_sid
                );
                let _ = http_client
                    .post(&hangup_url)
                    .basic_auth(sid, Some(token))
                    .form(&[("Status", "completed")])
                    .send()
                    .await;
                let _ = sqlx::query(
                    "UPDATE alert_notifications SET delivery_status = 'call_cut_driver_awake' WHERE id = $1",
                )
                .bind(notif_id)
                .execute(pool)
                .await;
            }
        }
    }

    if let Some(webhook_url) = &config.voice_call_webhook_url {
        let _ = http_client
            .post(webhook_url)
            .json(&json!({
                "event": "CUT_CALL_DRIVER_AWAKE",
                "incident_id": incident_id
            }))
            .send()
            .await;
    }

    let _ = sqlx::query(
        "UPDATE alert_notifications SET delivery_status = 'call_cut_driver_awake' WHERE incident_id = $1 AND delivery_status = 'dispatched'",
    )
    .bind(incident_id)
    .execute(pool)
    .await;
}
