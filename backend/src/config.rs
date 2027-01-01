#[derive(Debug, Clone)]
pub struct Config {
    pub port: u16,
    pub database_url: String,
    pub r2_bucket: String,
    pub r2_public_base_url: Option<String>,
    pub admin_password: String,
}

impl Config {
    pub fn from_env() -> Self {
        let port = std::env::var("PORT")
            .ok()
            .and_then(|v| v.parse().ok())
            .unwrap_or(3000);

        let database_url = std::env::var("DATABASE_URL")
            .unwrap_or_else(|_| "sqlite://jmv.db?mode=rwc".to_string());

        let r2_bucket =
            std::env::var("R2_BUCKET").unwrap_or_else(|_| "jmv-media".to_string());

        let r2_public_base_url = std::env::var("R2_PUBLIC_BASE_URL")
            .ok()
            .map(|s| s.trim().trim_end_matches('/').to_string())
            .filter(|s| !s.is_empty());

        let admin_password =
            std::env::var("ADMIN_PASSWORD").unwrap_or_else(|_| "jmv-admin-2027".to_string());

        Self {
            port,
            database_url,
            r2_bucket,
            r2_public_base_url,
            admin_password,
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
