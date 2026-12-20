use std::env;

#[derive(Clone, Debug)]
pub struct AppConfig {
    pub database_url: String,
    pub jwt_secret: String,
    pub host: String,
    pub port: u16,
    pub public_base_url: String,
    pub telegram_bot_token: Option<String>,
    pub twilio_account_sid: Option<String>,
    pub twilio_auth_token: Option<String>,
    pub twilio_from_number: Option<String>,
    pub voice_call_webhook_url: Option<String>,
    pub whatsapp_gateway_url: String,
    pub whatsapp_cloud_access_token: Option<String>,
    pub whatsapp_phone_number_id: Option<String>,
    pub admin_config_key: Option<String>,
}

impl AppConfig {
    pub fn from_env() -> Self {
        let host = env::var("SERVER_HOST").unwrap_or_else(|_| "0.0.0.0".to_string());
        let port = env::var("SERVER_PORT")
            .ok()
            .and_then(|p| p.parse::<u16>().ok())
            .unwrap_or(8080);

        let public_base_url = env::var("PUBLIC_BASE_URL")
            .unwrap_or_else(|_| format!("http://127.0.0.1:{}", port));

        let database_url = env::var("DATABASE_URL").unwrap_or_else(|_| {
            "postgres://postgres:postgres@127.0.0.1:5432/driver_safety_db".to_string()
        });

        let jwt_secret = env::var("JWT_SECRET")
            .unwrap_or_else(|_| "driver_safety_super_secret_jwt_key_change_in_prod".to_string());

        let non_empty = |key: &str| env::var(key).ok().filter(|v| !v.trim().is_empty());

        Self {
            database_url,
            jwt_secret,
            host,
            port,
            public_base_url,
            telegram_bot_token: non_empty("TELEGRAM_BOT_TOKEN"),
            twilio_account_sid: non_empty("TWILIO_ACCOUNT_SID"),
            twilio_auth_token: non_empty("TWILIO_AUTH_TOKEN"),
            twilio_from_number: non_empty("TWILIO_FROM_NUMBER"),
            voice_call_webhook_url: non_empty("VOICE_CALL_WEBHOOK_URL"),
            whatsapp_gateway_url: env::var("WHATSAPP_GATEWAY_URL")
                .unwrap_or_else(|_| "http://127.0.0.1:3100".to_string()),
            whatsapp_cloud_access_token: non_empty("WHATSAPP_CLOUD_ACCESS_TOKEN"),
            whatsapp_phone_number_id: non_empty("WHATSAPP_PHONE_NUMBER_ID"),
            admin_config_key: non_empty("ADMIN_CONFIG_KEY"),
        }
    }
}
