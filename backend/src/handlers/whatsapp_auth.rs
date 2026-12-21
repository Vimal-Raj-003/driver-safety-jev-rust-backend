use crate::auth::{create_jwt, hash_password};
use crate::handlers::user::build_offline_bundle;
use crate::models::{
    AuthResponse, EmailSendOtpRequest, EmailVerifyOtpRequest, EmergencyContact,
    ForgotPasswordResetRequest, ForgotPasswordSendOtpRequest, User, WhatsAppSendOtpRequest,
    WhatsAppVerifyOtpRequest, WhatsAppVerifyOtpResponse,
};
use crate::AppState;
use axum::{extract::State, http::StatusCode, response::Html, Json};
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
    let num = 1000 + (OsRng.next_u32() % 9000);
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

    // Rate-limit: max 6 WhatsApp OTP requests per phone number per hour
    let recent_count: (i64,) = sqlx::query_as(
        "SELECT COUNT(*) FROM whatsapp_otp_codes WHERE phone_number = $1 AND created_at > NOW() - INTERVAL '1 hour'",
    )
    .bind(&normalized_phone)
    .fetch_one(&state.pool)
    .await
    .map_err(internal_db_err)?;
    if recent_count.0 >= 6 {
        return Err((
            StatusCode::TOO_MANY_REQUESTS,
            Json(json!({ "error": "Too many OTP requests. Please wait before trying again." })),
        ));
    }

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
            "message": format!("4-digit OTP sent on WhatsApp to {}", normalized_phone)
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
        "message": format!("4-digit OTP sent on WhatsApp to {}", normalized_phone)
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

    let row: Option<(Uuid, String, i32)> = sqlx::query_as(
        r#"
        SELECT id, otp_code, COALESCE(failed_attempts, 0)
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

    let (otp_id, expected_otp, failed_attempts) = row.ok_or_else(|| {
        (
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "OTP expired or not requested. Please tap Send WhatsApp OTP again." })),
        )
    })?;

    if failed_attempts >= 5 {
        let _ = sqlx::query("UPDATE whatsapp_otp_codes SET expires_at = NOW() WHERE id = $1")
            .bind(otp_id)
            .execute(&state.pool)
            .await;
        return Err((
            StatusCode::TOO_MANY_REQUESTS,
            Json(json!({ "error": "Too many incorrect OTP attempts. Please request a new OTP." })),
        ));
    }

    if expected_otp != entered_otp {
        let _ = sqlx::query("UPDATE whatsapp_otp_codes SET failed_attempts = COALESCE(failed_attempts, 0) + 1 WHERE id = $1")
            .bind(otp_id)
            .execute(&state.pool)
            .await;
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

/// POST /api/auth/email/send-otp
pub async fn send_email_otp(
    State(state): State<Arc<AppState>>,
    Json(req): Json<EmailSendOtpRequest>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let email = req.email.trim().to_lowercase();
    if !email.contains('@') || !email.contains('.') || email.len() < 5 {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Enter a valid email address" })),
        ));
    }

    // Rate-limit: max 6 Email OTP requests per email address per hour
    let recent_count: (i64,) = sqlx::query_as(
        "SELECT COUNT(*) FROM whatsapp_otp_codes WHERE phone_number = $1 AND created_at > NOW() - INTERVAL '1 hour'",
    )
    .bind(&email)
    .fetch_one(&state.pool)
    .await
    .map_err(internal_db_err)?;
    if recent_count.0 >= 6 {
        return Err((
            StatusCode::TOO_MANY_REQUESTS,
            Json(json!({ "error": "Too many OTP requests. Please wait before trying again." })),
        ));
    }

    let otp_code = generate_6_digit_otp();
    sqlx::query(
        r#"
        INSERT INTO whatsapp_otp_codes (id, phone_number, otp_code, expires_at, verified, delivery_channel)
        VALUES ($1, $2, $3, NOW() + INTERVAL '5 minutes', FALSE, 'email_ses')
        "#,
    )
    .bind(Uuid::new_v4())
    .bind(&email)
    .bind(&otp_code)
    .execute(&state.pool)
    .await
    .map_err(internal_db_err)?;

    let client = reqwest::Client::builder()
        .timeout(Duration::from_secs(12))
        .build()
        .map_err(|e| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": e.to_string() })),
            )
        })?;

    let gw_url = format!(
        "{}/send-email-otp",
        state.config.whatsapp_gateway_url.trim_end_matches('/')
    );
    let gw_resp = client
        .post(&gw_url)
        .json(&json!({
            "to_email": email,
            "otp_code": otp_code
        }))
        .send()
        .await
        .map_err(|e| {
            (
                StatusCode::SERVICE_UNAVAILABLE,
                Json(json!({ "sent": false, "error": format!("Email OTP service unreachable: {}", e) })),
            )
        })?;

    let status = gw_resp.status();
    let body: Value = gw_resp.json().await.unwrap_or_else(|_| json!({}));
    if !status.is_success() {
        let err_msg = body
            .get("error")
            .and_then(|v| v.as_str())
            .unwrap_or("Unable to deliver Email OTP via SES SMTP");
        return Err((
            StatusCode::BAD_GATEWAY,
            Json(json!({
                "sent": false,
                "error": err_msg
            })),
        ));
    }

    Ok(Json(json!({
        "sent": true,
        "channel": "email",
        "email": email,
        "expires_in_sec": 300,
        "message": format!("4-digit OTP sent to {}", email)
    })))
}

/// POST /api/auth/email/verify-otp
pub async fn verify_email_otp(
    State(state): State<Arc<AppState>>,
    Json(req): Json<EmailVerifyOtpRequest>,
) -> Result<Json<WhatsAppVerifyOtpResponse>, (StatusCode, Json<Value>)> {
    let email = req.email.trim().to_lowercase();
    let entered_otp = req.otp_code.trim();
    if !email.contains('@') || entered_otp.len() < 4 {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Enter valid email and 6-digit OTP" })),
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
    .bind(&email)
    .fetch_optional(&state.pool)
    .await
    .map_err(internal_db_err)?;

    let (otp_id, expected_otp) = row.ok_or_else(|| {
        (
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "Email OTP expired or not requested. Tap Send Email OTP again." })),
        )
    })?;

    if expected_otp != entered_otp {
        return Err((
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "Incorrect Email OTP. Check your inbox/spam and try again." })),
        ));
    }

    sqlx::query("UPDATE whatsapp_otp_codes SET verified = TRUE WHERE id = $1")
        .bind(otp_id)
        .execute(&state.pool)
        .await
        .map_err(internal_db_err)?;

    let existing_user: Option<User> = sqlx::query_as::<_, User>(
        "SELECT * FROM users WHERE LOWER(email) = $1 ORDER BY profile_completed DESC, created_at DESC LIMIT 1",
    )
    .bind(&email)
    .fetch_optional(&state.pool)
    .await
    .map_err(internal_db_err)?;

    let (user, is_new_user) = match existing_user {
        Some(u) => (u, false),
        None => {
            let random_secret = format!("email_otp_verified_{}", Uuid::new_v4());
            let pw_hash = hash_password(&random_secret).map_err(|e| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": e })),
                )
            })?;
            let placeholder_mobile = format!("pending_{}", &Uuid::new_v4().simple().to_string()[..12]);
            let created: User = sqlx::query_as::<_, User>(
                r#"
                INSERT INTO users (
                    id, full_name, mobile_number, password_hash,
                    vehicle_number, blood_group, preferred_emergency_number,
                    email, vehicle_type, vehicle_model, avatar_index,
                    face_registered, profile_completed
                )
                VALUES ($1, '', $2, $3, '', '', '112', $4, '', '', 0, FALSE, FALSE)
                RETURNING *
                "#,
            )
            .bind(Uuid::new_v4())
            .bind(&placeholder_mobile)
            .bind(&pw_hash)
            .bind(&email)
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
        || user.mobile_number.starts_with("pending_")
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

/// POST /api/auth/forgot-password/send-otp
/// Verifies that an account exists for the given Email or WhatsApp Mobile Number, then sends a 6-digit Reset OTP.
pub async fn forgot_password_send_otp(
    State(state): State<Arc<AppState>>,
    Json(req): Json<ForgotPasswordSendOtpRequest>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let raw = req.identifier.trim();
    if raw.is_empty() {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Enter your registered Email or WhatsApp number" })),
        ));
    }

    if raw.contains('@') {
        let email = raw.to_lowercase();
        let exists: Option<(Uuid,)> = sqlx::query_as(
            "SELECT id FROM users WHERE LOWER(email) = $1 ORDER BY profile_completed DESC, created_at DESC LIMIT 1",
        )
        .bind(&email)
        .fetch_optional(&state.pool)
        .await
        .map_err(internal_db_err)?;

        if exists.is_none() {
            return Err((
                StatusCode::NOT_FOUND,
                Json(json!({ "error": "No account found with this email address. Please Sign Up first." })),
            ));
        }

        return send_email_otp(State(state), Json(EmailSendOtpRequest { email })).await;
    } else {
        let norm_phone = normalize_whatsapp_phone(raw).map_err(|msg| {
            (
                StatusCode::BAD_REQUEST,
                Json(json!({ "error": msg })),
            )
        })?;
        let digits: String = norm_phone.chars().filter(|c| c.is_ascii_digit()).collect();
        let last10 = if digits.len() >= 10 {
            &digits[digits.len() - 10..]
        } else {
            digits.as_str()
        };

        let exists: Option<(Uuid,)> = sqlx::query_as(
            "SELECT id FROM users WHERE mobile_number = $1 OR mobile_number = $2 LIMIT 1",
        )
        .bind(&norm_phone)
        .bind(last10)
        .fetch_optional(&state.pool)
        .await
        .map_err(internal_db_err)?;

        if exists.is_none() {
            return Err((
                StatusCode::NOT_FOUND,
                Json(json!({ "error": "No account found with this WhatsApp number. Please Sign Up first." })),
            ));
        }

        return send_whatsapp_otp(
            State(state),
            Json(WhatsAppSendOtpRequest {
                mobile_number: norm_phone,
            }),
        )
        .await;
    }
}

/// POST /api/auth/forgot-password/reset
/// Verifies the 6-digit Reset OTP and updates `password_hash` in PostgreSQL `users`.
pub async fn forgot_password_reset(
    State(state): State<Arc<AppState>>,
    Json(req): Json<ForgotPasswordResetRequest>,
) -> Result<Json<AuthResponse>, (StatusCode, Json<Value>)> {
    let raw = req.identifier.trim();
    let otp = req.otp_code.trim();
    let new_pw = req.new_password.trim();

    if new_pw.len() < 6 {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "New password must be at least 6 characters" })),
        ));
    }
    if otp.len() < 4 {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Enter the 6-digit Reset OTP" })),
        ));
    }

    let lookup_key = if raw.contains('@') {
        raw.to_lowercase()
    } else {
        normalize_whatsapp_phone(raw).map_err(|msg| {
            (
                StatusCode::BAD_REQUEST,
                Json(json!({ "error": msg })),
            )
        })?
    };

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
    .bind(&lookup_key)
    .fetch_optional(&state.pool)
    .await
    .map_err(internal_db_err)?;

    let (otp_id, expected_otp) = row.ok_or_else(|| {
        (
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "Reset OTP expired or not requested. Please request a new OTP." })),
        )
    })?;

    if expected_otp != otp {
        return Err((
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "Incorrect Reset OTP. Please check and try again." })),
        ));
    }

    sqlx::query("UPDATE whatsapp_otp_codes SET verified = TRUE WHERE id = $1")
        .bind(otp_id)
        .execute(&state.pool)
        .await
        .map_err(internal_db_err)?;

    let pw_hash = hash_password(new_pw).map_err(|e| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": e })),
        )
    })?;

    let user: User = if raw.contains('@') {
        sqlx::query_as::<_, User>(
            r#"
            UPDATE users
            SET password_hash = $1
            WHERE id = (
                SELECT id FROM users WHERE LOWER(email) = $2
                ORDER BY profile_completed DESC, created_at DESC LIMIT 1
            )
            RETURNING *
            "#,
        )
        .bind(&pw_hash)
        .bind(&lookup_key)
        .fetch_optional(&state.pool)
        .await
        .map_err(internal_db_err)?
    } else {
        let digits: String = lookup_key.chars().filter(|c| c.is_ascii_digit()).collect();
        let last10 = if digits.len() >= 10 {
            &digits[digits.len() - 10..]
        } else {
            digits.as_str()
        };
        sqlx::query_as::<_, User>(
            r#"
            UPDATE users
            SET password_hash = $1
            WHERE id = (
                SELECT id FROM users WHERE mobile_number = $2 OR mobile_number = $3
                ORDER BY profile_completed DESC, created_at DESC LIMIT 1
            )
            RETURNING *
            "#,
        )
        .bind(&pw_hash)
        .bind(&lookup_key)
        .bind(last10)
        .fetch_optional(&state.pool)
        .await
        .map_err(internal_db_err)?
    }
    .ok_or_else(|| {
        (
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "Account not found" })),
        )
    })?;

    let contacts: Vec<EmergencyContact> = sqlx::query_as::<_, EmergencyContact>(
        "SELECT * FROM emergency_contacts WHERE user_id = $1 ORDER BY is_primary DESC, created_at ASC",
    )
    .bind(user.id)
    .fetch_all(&state.pool)
    .await
    .map_err(internal_db_err)?;

    let token = create_jwt(user.id, &state.config.jwt_secret).map_err(|e| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": e })),
        )
    })?;
    let offline_ready_profile = build_offline_bundle(&user, &contacts);

    Ok(Json(AuthResponse {
        token,
        user,
        emergency_contacts: contacts,
        offline_ready_profile,
    }))
}

/// POST /api/auth/whatsapp/pair-sender
/// Generates a fresh 8-character WhatsApp Link-Device Pairing Code STRICTLY for the configured sender number (919940660868).
pub async fn pair_configured_whatsapp_sender(
    State(state): State<Arc<AppState>>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let client = reqwest::Client::builder()
        .timeout(Duration::from_secs(12))
        .build()
        .map_err(|e| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": e.to_string() })),
            )
        })?;
    let url = format!(
        "{}/pair",
        state.config.whatsapp_gateway_url.trim_end_matches('/')
    );
    let resp = client
        .post(&url)
        .json(&json!({}))
        .send()
        .await
        .map_err(|e| {
            (
                StatusCode::SERVICE_UNAVAILABLE,
                Json(json!({ "error": e.to_string() })),
            )
        })?;
    let body: Value = resp.json().await.unwrap_or_else(|_| json!({}));
    Ok(Json(body))
}

/// GET /whatsapp-link
/// Simple one-click page for linking the configured DriveGuard WhatsApp Sender (+91 9940660868).
pub async fn whatsapp_sender_link_page() -> Html<&'static str> {
    Html(
        r#"<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>DriveGuard — Link WhatsApp Sender (+91 9940660868)</title>
  <style>
    body { font-family: system-ui, -apple-system, sans-serif; background: #EEF6FF; color: #0F1E36; margin: 0; padding: 24px; display: flex; justify-content: center; }
    .card { max-width: 440px; width: 100%; background: #fff; border-radius: 24px; padding: 26px; box-shadow: 0 12px 32px rgba(30,100,200,0.12); text-align: center; }
    .badge { display: inline-block; padding: 6px 14px; border-radius: 20px; font-size: 12px; font-weight: 800; background: #DCFCE7; color: #166534; margin-bottom: 12px; }
    .code-box { font-size: 32px; font-weight: 900; letter-spacing: 5px; color: #1E78F0; background: #F0F7FF; border: 2px dashed #93C5FD; border-radius: 16px; padding: 18px; margin: 16px 0; }
    button { width: 100%; padding: 15px; border: 0; border-radius: 28px; background: linear-gradient(90deg,#1E78F0,#155EEF); color: #fff; font-size: 15.5px; font-weight: 800; cursor: pointer; }
    button:disabled { opacity: 0.6; }
    ol { text-align: left; font-size: 13.5px; line-height: 1.6; color: #334155; padding-left: 20px; }
    img.qr { width: 220px; height: 220px; margin: 12px auto; border-radius: 14px; border: 1px solid #E2E8F0; display: none; }
  </style>
</head>
<body>
  <div class="card">
    <div id="statusBadge" class="badge">Checking WhatsApp Status...</div>
    <h2 style="margin:4px 0 6px;">Link WhatsApp OTP Sender</h2>
    <p style="margin:0 0 14px;font-size:14px;color:#475569;">Sender Number: <b>+91 9940660868</b></p>
    <div id="codeBox" class="code-box" style="display:none;">----</div>
    <img id="qrImg" class="qr" alt="WhatsApp QR" />
    <button id="pairBtn" onclick="generateCode()">Get 8-Digit WhatsApp Pairing Code</button>
    <ol>
      <li>Open <b>WhatsApp</b> on phone <b>9940660868</b>.</li>
      <li>Tap <b>⋮ (Menu) → Linked devices → Link a device</b>.</li>
      <li>Tap <b>"Link with phone number instead"</b> at the bottom (or scan the QR above) and enter the 8-digit code shown here.</li>
    </ol>
  </div>
  <script>
    async function checkStatus() {
      try {
        const r = await fetch('/api/auth/whatsapp/status');
        const d = await r.json();
        const b = document.getElementById('statusBadge');
        if (d.sender_linked) {
          b.textContent = 'CONNECTED ✓ (+' + (d.sender_number || '919940660868') + ')';
          b.style.background = '#DCFCE7';
          document.getElementById('pairBtn').textContent = 'WhatsApp Connected & Sending OTPs ✓';
          document.getElementById('pairBtn').disabled = true;
          document.getElementById('codeBox').style.display = 'none';
          document.getElementById('qrImg').style.display = 'none';
        } else {
          b.textContent = 'NOT LINKED YET — READY TO PAIR';
          b.style.background = '#FEF3C7';
          b.style.color = '#92400E';
        }
      } catch (_) {}
    }
    async function generateCode() {
      const btn = document.getElementById('pairBtn');
      btn.disabled = true;
      btn.textContent = 'Generating Pairing Code...';
      try {
        const r = await fetch('/api/auth/whatsapp/pair-sender', { method: 'POST' });
        const d = await r.json();
        if (d.already_connected) {
          checkStatus();
          return;
        }
        if (d.pairing_code) {
          const cb = document.getElementById('codeBox');
          cb.textContent = d.pairing_code;
          cb.style.display = 'block';
        }
        if (d.qr_data_url) {
          const qi = document.getElementById('qrImg');
          qi.src = d.qr_data_url;
          qi.style.display = 'block';
        }
        btn.textContent = 'Refresh Pairing Code';
      } catch (e) {
        btn.textContent = 'Try Again';
      }
      btn.disabled = false;
    }
    checkStatus();
    setInterval(checkStatus, 4000);
  </script>
</body>
</html>"#,
    )
}


/// POST /api/auth/phone/direct — Direct Mobile/WhatsApp Number Registration & Login (No OTP Required)
pub async fn direct_phone_auth(
    State(state): State<Arc<AppState>>,
    Json(req): Json<WhatsAppSendOtpRequest>,
) -> Result<Json<WhatsAppVerifyOtpResponse>, (StatusCode, Json<Value>)> {
    let normalized_phone = normalize_whatsapp_phone(&req.mobile_number).map_err(|msg| {
        (
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": msg })),
        )
    })?;

    let existing_user: Option<User> =
        sqlx::query_as::<_, User>("SELECT * FROM users WHERE mobile_number = $1")
            .bind(&normalized_phone)
            .fetch_optional(&state.pool)
            .await
            .map_err(internal_db_err)?;

    let (user, is_new_user) = match existing_user {
        Some(u) => (u, false),
        None => {
            let random_secret = format!("direct_phone_{}", Uuid::new_v4());
            let pw_hash = hash_password(&random_secret).map_err(|e| {
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(json!({ "error": e })),
                )
            })?;
            let created: User = sqlx::query_as::<_, User>(
                r#"
                INSERT INTO users (id, full_name, mobile_number, password_hash, vehicle_number, blood_group, preferred_emergency_number, email, vehicle_type, vehicle_model, avatar_index, face_registered, profile_completed)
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
        "SELECT * FROM emergency_contacts WHERE user_id = $1 ORDER BY is_primary DESC, created_at DESC",
    )
    .bind(user.id)
    .fetch_all(&state.pool)
    .await
    .map_err(internal_db_err)?;

    let token = create_jwt(user.id, &state.config.jwt_secret).map_err(|e| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": e })),
        )
    })?;

    let needs_profile_setup = user.full_name.trim().is_empty()
        || user.vehicle_number.trim().is_empty()
        || contacts.is_empty();
    let offline_bundle = build_offline_bundle(&user, &contacts);

    Ok(Json(WhatsAppVerifyOtpResponse {
        token,
        user,
        emergency_contacts: contacts,
        offline_ready_profile: offline_bundle,
        is_new_user,
        needs_profile_setup,
    }))
}
