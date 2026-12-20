use crate::auth::{create_jwt, hash_password, require_user_id, verify_password};
use crate::models::{
    AuthResponse, EmergencyContact, EmergencyContactInput, LoginRequest, OfflineProfileBundle,
    RegisterRequest, UpdateProfileRequest, User,
};
use crate::AppState;
use axum::{
    extract::{Path, State},
    http::{HeaderMap, StatusCode},
    Json,
};
use serde_json::{json, Value};
use std::sync::Arc;
use uuid::Uuid;

const VALID_INDIAN_STATES: &[&str] = &[
    "AN", "AP", "AR", "AS", "BR", "CG", "CH", "DD", "DL", "DN", "GA", "GJ", "HP", "HR", "JH",
    "JK", "KA", "KL", "LA", "LD", "MH", "ML", "MN", "MP", "MZ", "NL", "OD", "OR", "PB", "PY",
    "RJ", "SK", "TN", "TR", "TS", "TG", "UK", "UP", "WB",
];

pub fn normalize_phone_number(raw: &str) -> String {
    let trimmed = raw.trim();
    if trimmed.starts_with("pending_") {
        return trimmed.to_string();
    }
    let digits: String = trimmed.chars().filter(|c| c.is_ascii_digit()).collect();
    if digits.len() == 10 {
        format!("+91{}", digits)
    } else if digits.len() > 10 {
        format!("+{}", digits)
    } else {
        trimmed.to_string()
    }
}

/// Validates & formats an authentic Indian RTO Vehicle Registration Number (always UPPERCASE).
/// Standard RTO: `[STATE 2A] [RTO 2D] [SERIES 1-3A] [NUMBER 4D]` (e.g. `TN 09 DK 4582`)
/// Bharat Series: `[YY 2D] BH [NUMBER 4D] [SERIES 1-2A]` (e.g. `24 BH 1234 AA`)
pub fn normalize_and_validate_indian_vehicle_reg(raw: &str) -> Result<String, String> {
    let alnum: String = raw
        .chars()
        .filter(|c| c.is_ascii_alphanumeric())
        .map(|c| c.to_ascii_uppercase())
        .collect();

    if alnum.len() < 8 || alnum.len() > 11 {
        return Err(
            "Invalid Vehicle Registration Number. Use official RTO format in CAPS (e.g. TN 09 AB 1234)."
                .to_string(),
        );
    }

    // Check Bharat (BH) Series: 2 digits + BH + 4 digits + 1-2 letters
    if alnum.len() >= 9 && &alnum[2..4] == "BH" {
        let yy = &alnum[0..2];
        let num_part = &alnum[4..8];
        let series = &alnum[8..];
        if yy.chars().all(|c| c.is_ascii_digit())
            && num_part.chars().all(|c| c.is_ascii_digit())
            && num_part != "0000"
            && (1..=2).contains(&series.len())
            && series.chars().all(|c| c.is_ascii_uppercase())
        {
            return Ok(format!("{} BH {} {}", yy, num_part, series));
        }
    }

    // Standard State RTO: 2 uppercase state letters + 1-2 RTO digits + 1-3 uppercase letters + 4 digits
    let state = &alnum[0..2];
    if !VALID_INDIAN_STATES.contains(&state) {
        return Err(format!(
            "'{}' is not a valid Indian State RTO code (e.g. TN, KA, KL, DL, MH).",
            state
        ));
    }

    let tail_num_start = alnum.len() - 4;
    let unique_num = &alnum[tail_num_start..];
    if !unique_num.chars().all(|c| c.is_ascii_digit()) || unique_num == "0000" {
        return Err(
            "Vehicle number must end with 4 valid digits from 0001 to 9999 (e.g. TN 09 AB 1234)."
                .to_string(),
        );
    }

    let middle = &alnum[2..tail_num_start];
    let rto_digit_len = middle.chars().take_while(|c| c.is_ascii_digit()).count();
    if !(1..=2).contains(&rto_digit_len) {
        return Err(
            "Missing 2-digit district RTO code after state code (e.g. TN 09 AB 1234)."
                .to_string(),
        );
    }

    let rto_digits = &middle[0..rto_digit_len];
    if rto_digits == "0" || rto_digits == "00" {
        return Err("RTO district code cannot be 00 (e.g. TN 09 AB 1234).".to_string());
    }
    let rto_padded = if rto_digits.len() == 1 {
        format!("0{}", rto_digits)
    } else {
        rto_digits.to_string()
    };

    let series = &middle[rto_digit_len..];
    if series.is_empty()
        || series.len() > 3
        || !series.chars().all(|c| c.is_ascii_uppercase())
    {
        return Err(
            "Vehicle registration must include RTO series letters in CAPS (e.g. TN 09 AB 1234)."
                .to_string(),
        );
    }

    Ok(format!("{} {} {} {}", state, rto_padded, series, unique_num))
}

pub fn build_offline_bundle(user: &User, contacts: &[EmergencyContact]) -> OfflineProfileBundle {
    let primary = contacts
        .iter()
        .find(|c| c.is_primary)
        .or_else(|| contacts.first());
    OfflineProfileBundle {
        driver_name: user.full_name.clone(),
        driver_mobile: user.mobile_number.clone(),
        vehicle_number: user.vehicle_number.clone(),
        blood_group: user.blood_group.clone(),
        national_emergency_dial: user.preferred_emergency_number.clone(),
        primary_family_phone: primary.map(|c| c.phone_number.clone()),
        primary_family_name: primary.map(|c| c.contact_name.clone()),
    }
}

/// POST /api/auth/register
/// Registers driver + optional primary emergency contact (Wife / Family) in one step.
pub async fn register(
    State(state): State<Arc<AppState>>,
    Json(req): Json<RegisterRequest>,
) -> Result<(StatusCode, Json<AuthResponse>), (StatusCode, Json<Value>)> {
    if req.full_name.trim().is_empty()
        || req.mobile_number.trim().is_empty()
        || req.password.len() < 4
    {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "full_name, mobile_number and password (min 4 chars) are required" })),
        ));
    }

    let norm_mobile = normalize_phone_number(&req.mobile_number);
    let raw_veh = req.vehicle_number.unwrap_or_default();
    let norm_veh = if raw_veh.trim().is_empty() {
        String::new()
    } else {
        normalize_and_validate_indian_vehicle_reg(&raw_veh).map_err(|msg| {
            (
                StatusCode::BAD_REQUEST,
                Json(json!({ "error": msg })),
            )
        })?
    };

    let existing: Option<(Uuid,)> =
        sqlx::query_as("SELECT id FROM users WHERE mobile_number = $1 OR mobile_number = $2")
            .bind(&norm_mobile)
            .bind(req.mobile_number.trim())
            .fetch_optional(&state.pool)
            .await
            .map_err(internal_err)?;

    if existing.is_some() {
        return Err((
            StatusCode::CONFLICT,
            Json(json!({ "error": "Mobile number is already registered. Please login." })),
        ));
    }

    let password_hash = hash_password(&req.password).map_err(|e| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": e })),
        )
    })?;

    let user_id = Uuid::new_v4();
    let emergency_num = req
        .preferred_emergency_number
        .unwrap_or_else(|| "112".to_string());

    let user: User = sqlx::query_as::<_, User>(
        r#"
        INSERT INTO users (id, full_name, mobile_number, password_hash, vehicle_number, blood_group, preferred_emergency_number)
        VALUES ($1, $2, $3, $4, $5, $6, $7)
        RETURNING *
        "#,
    )
    .bind(user_id)
    .bind(req.full_name.trim())
    .bind(&norm_mobile)
    .bind(&password_hash)
    .bind(&norm_veh)
    .bind(req.blood_group.unwrap_or_default().trim())
    .bind(emergency_num.trim())
    .fetch_one(&state.pool)
    .await
    .map_err(internal_err)?;

    let mut contacts = Vec::new();
    if let Some(c) = req.primary_contact {
        if !c.phone_number.trim().is_empty() {
            let saved: EmergencyContact = sqlx::query_as::<_, EmergencyContact>(
                r#"
                INSERT INTO emergency_contacts (id, user_id, contact_name, relation, phone_number, telegram_chat_id, is_primary)
                VALUES ($1, $2, $3, $4, $5, $6, $7)
                RETURNING *
                "#,
            )
            .bind(Uuid::new_v4())
            .bind(user.id)
            .bind(c.contact_name.trim())
            .bind(c.relation.unwrap_or_else(|| "Wife/Family".to_string()).trim())
            .bind(c.phone_number.trim())
            .bind(c.telegram_chat_id)
            .bind(c.is_primary.unwrap_or(true))
            .fetch_one(&state.pool)
            .await
            .map_err(internal_err)?;
            contacts.push(saved);
        }
    }

    let token = create_jwt(user.id, &state.config.jwt_secret).map_err(|e| {
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "error": e })),
        )
    })?;

    let offline_ready_profile = build_offline_bundle(&user, &contacts);

    Ok((
        StatusCode::CREATED,
        Json(AuthResponse {
            token,
            user,
            emergency_contacts: contacts,
            offline_ready_profile,
        }),
    ))
}

/// POST /api/auth/login
/// Supports logging in with EITHER Email OR Mobile Number + Password (like a standard website).
pub async fn login(
    State(state): State<Arc<AppState>>,
    Json(req): Json<LoginRequest>,
) -> Result<Json<AuthResponse>, (StatusCode, Json<Value>)> {
    let raw_id = req
        .identifier
        .as_deref()
        .or(req.mobile_number.as_deref())
        .unwrap_or("")
        .trim();
    if raw_id.is_empty() || req.password.is_empty() {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "Enter your registered Email / Mobile number and Password" })),
        ));
    }

    let user_opt: Option<User> = if raw_id.contains('@') {
        sqlx::query_as::<_, User>(
            "SELECT * FROM users WHERE LOWER(email) = LOWER($1) ORDER BY profile_completed DESC, created_at DESC LIMIT 1",
        )
        .bind(raw_id)
        .fetch_optional(&state.pool)
        .await
        .map_err(internal_err)?
    } else {
        let norm = normalize_phone_number(raw_id);
        let digits: String = raw_id.chars().filter(|c| c.is_ascii_digit()).collect();
        let last10 = if digits.len() >= 10 {
            &digits[digits.len() - 10..]
        } else {
            digits.as_str()
        };
        sqlx::query_as::<_, User>(
            "SELECT * FROM users WHERE mobile_number = $1 OR mobile_number = $2 OR mobile_number = $3 ORDER BY profile_completed DESC, created_at DESC LIMIT 1",
        )
        .bind(&norm)
        .bind(raw_id)
        .bind(last10)
        .fetch_optional(&state.pool)
        .await
        .map_err(internal_err)?
    };

    let user = user_opt.ok_or_else(|| {
        (
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "Account not found. Please Sign Up via OTP first." })),
        )
    })?;

    if !verify_password(&req.password, &user.password_hash) {
        return Err((
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "Incorrect password. Use 'Forgot Password?' to reset via OTP." })),
        ));
    }

    let contacts: Vec<EmergencyContact> = sqlx::query_as::<_, EmergencyContact>(
        "SELECT * FROM emergency_contacts WHERE user_id = $1 ORDER BY is_primary DESC, created_at ASC",
    )
    .bind(user.id)
    .fetch_all(&state.pool)
    .await
    .map_err(internal_err)?;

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

/// GET /api/profile
pub async fn get_profile(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let user: User = sqlx::query_as::<_, User>("SELECT * FROM users WHERE id = $1")
        .bind(user_id)
        .fetch_optional(&state.pool)
        .await
        .map_err(internal_err)?
        .ok_or_else(|| {
            (
                StatusCode::NOT_FOUND,
                Json(json!({ "error": "User not found" })),
            )
        })?;

    let contacts: Vec<EmergencyContact> = sqlx::query_as::<_, EmergencyContact>(
        "SELECT * FROM emergency_contacts WHERE user_id = $1 ORDER BY is_primary DESC, created_at ASC",
    )
    .bind(user_id)
    .fetch_all(&state.pool)
    .await
    .map_err(internal_err)?;

    let offline_ready_profile = build_offline_bundle(&user, &contacts);

    Ok(Json(json!({
        "user": user,
        "emergency_contacts": contacts,
        "offline_ready_profile": offline_ready_profile
    })))
}

/// POST /api/profile/contacts
/// Adds an emergency contact (Wife / Parents / Friend)
pub async fn add_contact(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
    Json(req): Json<EmergencyContactInput>,
) -> Result<(StatusCode, Json<EmergencyContact>), (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    if req.contact_name.trim().is_empty() || req.phone_number.trim().is_empty() {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "contact_name and phone_number are required" })),
        ));
    }

    let is_primary = req.is_primary.unwrap_or(false);
    if is_primary {
        let _ = sqlx::query("UPDATE emergency_contacts SET is_primary = FALSE WHERE user_id = $1")
            .bind(user_id)
            .execute(&state.pool)
            .await;
    }

    let contact: EmergencyContact = sqlx::query_as::<_, EmergencyContact>(
        r#"
        INSERT INTO emergency_contacts (id, user_id, contact_name, relation, phone_number, telegram_chat_id, is_primary)
        VALUES ($1, $2, $3, $4, $5, $6, $7)
        RETURNING *
        "#,
    )
    .bind(Uuid::new_v4())
    .bind(user_id)
    .bind(req.contact_name.trim())
    .bind(req.relation.unwrap_or_else(|| "Family".to_string()).trim())
    .bind(req.phone_number.trim())
    .bind(req.telegram_chat_id)
    .bind(is_primary)
    .fetch_one(&state.pool)
    .await
    .map_err(internal_err)?;

    Ok((StatusCode::CREATED, Json(contact)))
}

/// DELETE /api/profile/contacts/:id
pub async fn delete_contact(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
    Path(contact_id): Path<Uuid>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let res = sqlx::query("DELETE FROM emergency_contacts WHERE id = $1 AND user_id = $2")
        .bind(contact_id)
        .bind(user_id)
        .execute(&state.pool)
        .await
        .map_err(internal_err)?;

    if res.rows_affected() == 0 {
        return Err((
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "Emergency contact not found" })),
        ));
    }

    Ok(Json(json!({ "deleted": true, "contact_id": contact_id })))
}

/// PUT /api/profile
/// Updates driver name, mobile, vehicle details, or blood group in PostgreSQL `users`.
pub async fn update_profile(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
    Json(req): Json<UpdateProfileRequest>,
) -> Result<Json<User>, (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let existing: User = sqlx::query_as::<_, User>("SELECT * FROM users WHERE id = $1")
        .bind(user_id)
        .fetch_optional(&state.pool)
        .await
        .map_err(internal_err)?
        .ok_or_else(|| {
            (
                StatusCode::NOT_FOUND,
                Json(json!({ "error": "Driver not found" })),
            )
        })?;

    let full_name = req
        .full_name
        .map(|s| s.trim().to_string())
        .filter(|s| !s.is_empty())
        .unwrap_or(existing.full_name);
    let mobile = req
        .mobile_number
        .map(|s| normalize_phone_number(&s))
        .filter(|s| !s.is_empty())
        .unwrap_or(existing.mobile_number);
    let email = req
        .email
        .map(|s| s.trim().to_lowercase())
        .unwrap_or(existing.email);
    let vehicle_type = req
        .vehicle_type
        .map(|s| s.trim().to_string())
        .unwrap_or(existing.vehicle_type);
    let vehicle_model = req
        .vehicle_model
        .map(|s| s.trim().to_string())
        .unwrap_or(existing.vehicle_model);
    let vehicle = match req.vehicle_number {
        Some(raw_v) if !raw_v.trim().is_empty() => {
            normalize_and_validate_indian_vehicle_reg(&raw_v).map_err(|msg| {
                (
                    StatusCode::BAD_REQUEST,
                    Json(json!({ "error": msg })),
                )
            })?
        }
        _ => existing.vehicle_number,
    };
    let blood = req
        .blood_group
        .map(|s| s.trim().to_string())
        .unwrap_or(existing.blood_group);
    let avatar_index = req.avatar_index.unwrap_or(existing.avatar_index);
    let face_registered = req.face_registered.unwrap_or(existing.face_registered);
    let profile_completed = !full_name.trim().is_empty() && !vehicle.trim().is_empty();

    let new_pw_hash = if let Some(pw) = req.password.as_ref().map(|s| s.trim()).filter(|s| s.len() >= 4) {
        Some(hash_password(pw).map_err(|e| {
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": e })),
            )
        })?)
    } else {
        None
    };

    // Safely resolve duplicate mobile_number if user first signed in via Email OTP and had an older phone row
    let conflicting: Option<(Uuid,)> = sqlx::query_as(
        "SELECT id FROM users WHERE mobile_number = $1 AND id <> $2 LIMIT 1",
    )
    .bind(&mobile)
    .bind(user_id)
    .fetch_optional(&state.pool)
    .await
    .map_err(internal_err)?;

    if let Some((other_id,)) = conflicting {
        // Reassign contacts & trips from older duplicate phone record into this active session and remove duplicate
        let _ = sqlx::query("UPDATE emergency_contacts SET user_id = $1 WHERE user_id = $2")
            .bind(user_id)
            .bind(other_id)
            .execute(&state.pool)
            .await;
        let _ = sqlx::query("UPDATE trips SET user_id = $1 WHERE user_id = $2")
            .bind(user_id)
            .bind(other_id)
            .execute(&state.pool)
            .await;
        let _ = sqlx::query("DELETE FROM users WHERE id = $1")
            .bind(other_id)
            .execute(&state.pool)
            .await;
    }

    let final_pw_hash = new_pw_hash.unwrap_or(existing.password_hash);

    let updated: User = sqlx::query_as::<_, User>(
        r#"
        UPDATE users
        SET full_name = $1,
            mobile_number = $2,
            vehicle_number = $3,
            blood_group = $4,
            email = $5,
            vehicle_type = $6,
            vehicle_model = $7,
            avatar_index = $8,
            face_registered = $9,
            profile_completed = $10,
            password_hash = $11
        WHERE id = $12
        RETURNING *
        "#,
    )
    .bind(full_name)
    .bind(mobile)
    .bind(vehicle)
    .bind(blood)
    .bind(email)
    .bind(vehicle_type)
    .bind(vehicle_model)
    .bind(avatar_index)
    .bind(face_registered)
    .bind(profile_completed)
    .bind(final_pw_hash)
    .bind(user_id)
    .fetch_one(&state.pool)
    .await
    .map_err(internal_err)?;

    Ok(Json(updated))
}

/// POST /api/profile/contacts/:id/primary
/// Sets a specific emergency contact as Primary SOS Auto-Call Contact in PostgreSQL.
pub async fn set_primary_contact(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
    Path(contact_id): Path<Uuid>,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let _ = sqlx::query("UPDATE emergency_contacts SET is_primary = FALSE WHERE user_id = $1")
        .bind(user_id)
        .execute(&state.pool)
        .await;

    let res = sqlx::query(
        "UPDATE emergency_contacts SET is_primary = TRUE WHERE id = $1 AND user_id = $2",
    )
    .bind(contact_id)
    .bind(user_id)
    .execute(&state.pool)
    .await
    .map_err(internal_err)?;

    if res.rows_affected() == 0 {
        return Err((
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "Contact not found" })),
        ));
    }

    Ok(Json(json!({ "primary_contact_id": contact_id, "updated": true })))
}

fn internal_err(e: sqlx::Error) -> (StatusCode, Json<Value>) {
    (
        StatusCode::INTERNAL_SERVER_ERROR,
        Json(json!({ "error": format!("Database error: {}", e) })),
    )
}


/// DELETE /api/profile/account — Google Play Store Mandatory In-App Account & Data Deletion
pub async fn delete_account(
    State(state): State<Arc<AppState>>,
    headers: HeaderMap,
) -> Result<Json<Value>, (StatusCode, Json<Value>)> {
    let user_id = require_user_id(&headers, &state.config.jwt_secret)?;

    let res = sqlx::query("DELETE FROM users WHERE id = $1")
        .bind(user_id)
        .execute(&state.pool)
        .await
        .map_err(internal_err)?;

    if res.rows_affected() == 0 {
        return Err((
            StatusCode::NOT_FOUND,
            Json(json!({ "error": "Account not found or already deleted." })),
        ));
    }

    Ok(Json(json!({
        "deleted": true,
        "message": "Your DriveGuard account, emergency contacts, trip logs, and SOS history have been permanently deleted."
    })))
}
