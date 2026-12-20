use crate::auth::{create_jwt, hash_password};
use crate::handlers::user::build_offline_bundle;
use crate::models::{
    EmergencyContact, User, WhatsAppSendOtpRequest, WhatsAppVerifyOtpRequest,
    WhatsAppVerifyOtpResponse,
};
use crate::AppState;
use axum::{extract::State, http::StatusCode, Json};
use rand_core::{OsRng, RngCore};
use serde_json::{json, Value};
use std::sync::Arc;
use std::time::Duration;
use uuid::Uuid;

fn normalize_whatsapp_phone(raw: &str) -> Result<String, String> {
    let digits: String = raw.chars().filter(|c| c.is_ascii_digit()).collect();
    if digits.len() < 8 || digits.len() > 15 {
        return Err("Enter a valid WhatsApp mobile number with country code".to_string());
    }
    if digits.len() == 10 {
        Ok(format!("+91{}", digits))
    } else {
        Ok(format!("+{}", digits))
    }
}

fn generate_6_digit_otp() -> String {
    let num = 100_000 + (OsRng.next_u32() % 900_000);
    num.to_string()
}

/// GET /api/auth/whatsapp/status
pub async fn whatsapp_sender_status(
    State(state): State<Arc<AppState>>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    if state.config.whatsapp_cloud_access_token.is_some()
        && state.config.whatsapp_phone_number_id.is_some()
    {
        return Ok(Json(json!({
            "sender_linked": true,
            "mode": "whatsapp_cloud_api"
        })));
    }

    let client = reqwest::Client::builder()
        .timeout(Duration::from_secs(4))
        .build()
        .map_err(|e| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": e.to_string() })),
            )
        })?;

    let status_url = format!(
        "{}/status",
        state.config.whatsapp_gateway_url.trim_end_matches('/')
    );
    match client.get(&status_url).send().await {
        Ok(resp) => {
            let body: Value = resp.json().await.unwrap_or_else(|_| json!({}));
            let connected = body
                .get("connected")
                .and_then(|v| v.as_bool())
                .unwrap_or(false);
            let sender_number = body.get("sender_number").cloned().unwrap_or(Value::Null);
            Ok(Json(json!({
                "sender_linked": connected,
                "sender_number": sender_number,
                "mode": "linked_whatsapp_device"
            })))
        }
        Err(_) => Ok(Json(json!({
            "sender_linked": false,
            "sender_number": null,
            "mode": "linked_whatsapp_device"
        }))),
    }
}

/// POST /api/auth/whatsapp/send-otp
pub async fn send_whatsapp_otp(
    State(state): State<Arc<AppState>>,
    Json(req): Json<WhatsAppSendOtpRequest>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let normalized_phone = normalize_whatsapp_phone(&req.mobile_number).map_err(|msg| {
        (
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": msg })),
        )
    })?;

    let otp_code = generate_6_digit_otp();
    let otp_id = Uuid::new_v4();

    sqlx::query(
        r#"
        INSERT INTO whatsapp_otp_codes (id, phone_number, otp_code, expires_at, verified, delivery_channel)
        VALUES ($1, $2, $3, NOW() + INTERVAL '5 minutes', FALSE, 'whatsapp')
        "#,
    )
    .bind(otp_id)
    .bind(&normalized_phone)
    .bind(&otp_code)
    .execute(&state.pool)
    .await
    .map_err(internal_db_err)?;

    let client = reqwest::Client::builder()
        .timeout(Duration::from_secs(10))
        .build()
        .map_err(|e| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": e.to_string() })),
            )
        })?;

    // 1. Meta WhatsApp Cloud API if configured
    if let (Some(token), Some(phone_id)) = (
        state.config.whatsapp_cloud_access_token.as_ref(),
        state.config.whatsapp_phone_number_id.as_ref(),
    ) {
        let digits: String = normalized_phone
            .chars()
            .filter(|c| c.is_ascii_digit())
            .collect();
        let url = format!("https://graph.facebook.com/v20.0/{}/messages", phone_id);
        let text_body = format!(
            "DriveGuard Login OTP: *{}*\n\nValid for 5 minutes. Do not share this code with anyone.",
            otp_code
        );
        let resp = client
            .post(&url)
            .bearer_auth(token)
            .json(&json!({
                "messaging_product": "whatsapp",
                "to": digits,
                "type": "text",
                "text": { "body": text_body }
            }))
            .send()
            .await
            .map_err(|e| {
                (
                    StatusCode::BAD_GATEWAY,
                    Json(json!({ "error": format!("WhatsApp Cloud API request failed: {}", e) })),
                )
            })?;

        if !resp.status().is_success() {
            let err_txt = resp.text().await.unwrap_or_default();
            return Err((
                StatusCode::BAD_GATEWAY,
                Json(json!({ "error": format!("WhatsApp Cloud delivery failed: {}", err_txt) })),
            ));
        }

        return Ok(Json(json!({
            "sent": true,
            "channel": "whatsapp_cloud",
            "mobile_number": normalized_phone,
            "expires_in_sec": 300,
            "message": format!("6-digit OTP sent on WhatsApp to {}", normalized_phone)
        })));
    }

    // 2. Self-Hosted Linked WhatsApp Sender Gateway
    let gw_url = format!(
        "{}/send-otp",
        state.config.whatsapp_gateway_url.trim_end_matches('/')
    );
    let gw_resp = client
        .post(&gw_url)
        .json(&json!({
            "to_phone": normalized_phone,
            "otp_code": otp_code
        }))
        .send()
        .await
        .map_err(|e| {
            (
                StatusCode::SERVICE_UNAVAILABLE,
                Json(json!({
                    "sent": false,
                    "sender_linked": false,
                    "error": format!("WhatsApp OTP sender service unreachable: {}", e)
                })),
            )
        })?;

    let status = gw_resp.status();
    let body: Value = gw_resp.json().await.unwrap_or_else(|_| json!({}));
    if !status.is_success() {
        let err_msg = body
            .get("error")
            .and_then(|v| v.as_str())
            .unwrap_or("WhatsApp sender number is not linked yet");
        let code = if status == StatusCode::BAD_REQUEST {
            StatusCode::BAD_REQUEST
        } else {
            StatusCode::SERVICE_UNAVAILABLE
        };
        return Err((
            code,
            Json(json!({
                "sent": false,
                "sender_linked": body.get("sender_linked").and_then(|v| v.as_bool()).unwrap_or(false),
                "error": err_msg
            })),
        ));
    }

    Ok(Json(json!({
        "sent": true,
        "channel": "whatsapp",
        "mobile_number": normalized_phone,
        "expires_in_sec": 300,
        "message": format!("6-digit OTP sent on WhatsApp to {}", normalized_phone)
    })))
}

/// POST /api/auth/whatsapp/verify-otp
pub async fn verify_whatsapp_otp(
    State(state): State<Arc<AppState>>,
    Json(req): Json<WhatsAppVerifyOtpRequest>,
) -> Result<Json<WhatsAppVerifyOtpResponse>, (StatusCode, Json<Value>)> {
    let normalized_phone = normalize_whatsapp_phone(&req.mobile_number).map_err(|msg| {
        (
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": msg })),
        )
    })?;
    let entered_otp = req.otp_code.trim();
    if entered_otp.len() < 4 {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Enter the 6-digit WhatsApp OTP" })),
        ));
    }

    let row: Option<(Uuid, String)> = sqlx::query_as(
        r#"
        SELECT id, otp_code
        FROM whatsapp_otp_codes
        WHERE phone_number = $1
          AND verified = FALSE
          AND expires_at > NOW()
        ORDER BY created_at DESC
        LIMIT 1
        "#,
    )
    .bind(&normalized_phone)
    .fetch_optional(&state.pool)
    .await
    .map_err(internal_db_err)?;

    let (otp_id, expected_otp) = row.ok_or_else(|| {
        (
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "OTP expired or not requested. Please tap Send WhatsApp OTP again." })),
        )
    })?;

    if expected_otp != entered_otp {
        return Err((
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "Incorrect WhatsApp OTP. Please check WhatsApp and try again." })),
        ));
    }

    sqlx::query("UPDATE whatsapp_otp_codes SET verified = TRUE WHERE id = $1")
        .bind(otp_id)
        .execute(&state.pool)
        .await
        .map_err(internal_db_err)?;

    // Check if user already exists for this verified WhatsApp phone number
    let existing_user: Option<User> = sqlx::query_as::<_, User>(
        "SELECT * FROM users WHERE mobile_number = $1",
    )
    .bind(&normalized_phone)
    .fetch_optional(&state.pool)
    .await
    .map_err(internal_db_err)?;

    let (user, is_new_user) = match existing_user {
        Some(u) => (u, false),
        None => {
            // Create brand-new user with ZERO default name or vehicle — user MUST type and save their own details!
            let random_secret = format!("wa_otp_verified_{}", Uuid::new_v4());
            let pw_hash = hash_password(&random_secret).map_err(|e| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": e })),
                )
            })?;
            let created: User = sqlx::query_as::<_, User>(
                r#"
                INSERT INTO users (
                    id, full_name, mobile_number, password_hash,
                    vehicle_number, blood_group, preferred_emergency_number,
                    email, vehicle_type, vehicle_model, avatar_index,
                    face_registered, profile_completed
                )
                VALUES ($1, '', $2, $3, '', '', '112', '', '', '', 0, FALSE, FALSE)
                RETURNING *
                "#,
            )
            .bind(Uuid::new_v4())
            .bind(&normalized_phone)
            .bind(&pw_hash)
            .fetch_one(&state.pool)
            .await
            .map_err(internal_db_err)?;
            (created, true)
        }
    };

    let contacts: Vec<EmergencyContact> = sqlx::query_as::<_, EmergencyContact>(
        "SELECT * FROM emergency_contacts WHERE user_id = $1 ORDER BY is_primary DESC, created_at ASC",
    )
    .bind(user.id)
    .fetch_all(&state.pool)
    .await
    .map_err(internal_db_err)?;

    let needs_profile_setup = !user.profile_completed
        || user.full_name.trim().is_empty()
        || user.vehicle_number.trim().is_empty()
        || contacts.is_empty();

    let token = create_jwt(user.id, &state.config.jwt_secret).map_err(|e| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": e })),
        )
    })?;

    let offline_ready_profile = build_offline_bundle(&user, &contacts);

    Ok(Json(WhatsAppVerifyOtpResponse {
        token,
        user,
        emergency_contacts: contacts,
        offline_ready_profile,
        is_new_user,
        needs_profile_setup,
    }))
}

fn internal_db_err(e: sqlx::Error) -> (StatusCode, Json<Value>) {
    (
        StatusCode::INTERNAL_SERVER_ERROR,
        Json(json!({ "error": format!("Database error: {}", e) })),
    )
}
