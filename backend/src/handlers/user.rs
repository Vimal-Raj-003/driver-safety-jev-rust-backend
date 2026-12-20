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

    let existing: Option<(Uuid,)> =
        sqlx::query_as("SELECT id FROM users WHERE mobile_number = $1")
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
    .bind(req.mobile_number.trim())
    .bind(&password_hash)
    .bind(req.vehicle_number.unwrap_or_default().trim())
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
pub async fn login(
    State(state): State<Arc<AppState>>,
    Json(req): Json<LoginRequest>,
) -> Result<Json<AuthResponse>, (StatusCode, Json<Value>)> {
    let user: User = sqlx::query_as::<_, User>("SELECT * FROM users WHERE mobile_number = $1")
        .bind(req.mobile_number.trim())
        .fetch_optional(&state.pool)
        .await
        .map_err(internal_err)?
        .ok_or_else(|| {
            (
                StatusCode::UNAUTHORIZED,
                Json(json!({ "error": "Invalid mobile number or password" })),
            )
        })?;

    if !verify_password(&req.password, &user.password_hash) {
        return Err((
            StatusCode::UNAUTHORIZED,
            Json(json!({ "error": "Invalid mobile number or password" })),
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
        .map(|s| s.trim().to_string())
        .filter(|s| !s.is_empty())
        .unwrap_or(existing.mobile_number);
    let email = req
        .email
        .map(|s| s.trim().to_string())
        .unwrap_or(existing.email);
    let vehicle_type = req
        .vehicle_type
        .map(|s| s.trim().to_string())
        .unwrap_or(existing.vehicle_type);
    let vehicle_model = req
        .vehicle_model
        .map(|s| s.trim().to_string())
        .unwrap_or(existing.vehicle_model);
    let vehicle = req
        .vehicle_number
        .map(|s| s.trim().to_string())
        .unwrap_or(existing.vehicle_number);
    let blood = req
        .blood_group
        .map(|s| s.trim().to_string())
        .unwrap_or(existing.blood_group);
    let avatar_index = req.avatar_index.unwrap_or(existing.avatar_index);
    let face_registered = req.face_registered.unwrap_or(existing.face_registered);
    let profile_completed = !full_name.trim().is_empty() && !vehicle.trim().is_empty();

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
            profile_completed = $10
        WHERE id = $11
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
