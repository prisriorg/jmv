#[derive(Debug, Clone)]
pub struct Config {
    pub port: u16,
    pub database_url: String,
    pub r2_account_id: Option<String>,
    pub r2_bucket: String,
    pub r2_public_base_url: Option<String>,
    pub r2_access_key_id: Option<String>,
    pub r2_secret_access_key: Option<String>,
    pub admin_password: String,
    pub allow_demo_otp: bool,
}

impl Config {
    pub fn from_env() -> Self {
        let port = std::env::var("PORT")
            .ok()
            .and_then(|v| v.parse().ok())
            .unwrap_or(3000);

        let database_url = std::env::var("DATABASE_URL")
            .unwrap_or_else(|_| "sqlite://jmv.db?mode=rwc".to_string());

        let opt_env = |k: &str| {
            std::env::var(k)
                .ok()
                .map(|s| s.trim().to_string())
                .filter(|s| !s.is_empty())
        };

        let r2_account_id = opt_env("R2_ACCOUNT_ID");
        let r2_bucket =
            std::env::var("R2_BUCKET").unwrap_or_else(|_| "jmv-media".to_string());
        let r2_public_base_url = opt_env("R2_PUBLIC_BASE_URL")
            .map(|s| s.trim_end_matches('/').to_string());
        let r2_access_key_id = opt_env("R2_ACCESS_KEY_ID");
        let r2_secret_access_key = opt_env("R2_SECRET_ACCESS_KEY");

        let admin_password = opt_env("ADMIN_PASSWORD")
            .expect("ADMIN_PASSWORD environment variable must be set");

        let allow_demo_otp = std::env::var("ALLOW_DEMO_OTP")
            .ok()
            .map(|v| matches!(v.trim().to_ascii_lowercase().as_str(), "true" | "1" | "yes"))
            .unwrap_or(false);

        Self {
            port,
            database_url,
            r2_account_id,
            r2_bucket,
            r2_public_base_url,
            r2_access_key_id,
            r2_secret_access_key,
            admin_password,
            allow_demo_otp,
        }
    }

    /// Maps an asset key/path to its optimized WebP Cloudflare R2 URL when configured.
    pub fn resolve_image_url(&self, path: &str) -> String {
        if path.starts_with("http://") || path.starts_with("https://") {
            return path.to_string();
        }
        match &self.r2_public_base_url {
            Some(base) => {
                let clean = path
                    .trim_start_matches("assets/images/")
                    .trim_start_matches('/');
                let stem = clean
                    .rsplit_once('.')
                    .map(|(s, _)| s)
                    .unwrap_or(clean);
                format!("{base}/products/{stem}.webp")
            }
            None => path.to_string(),
        }
    }
}
