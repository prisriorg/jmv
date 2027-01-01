use std::collections::HashMap;
use std::sync::{Arc, Mutex};

use sqlx::SqlitePool;

use crate::config::Config;

#[derive(Clone)]
pub struct AppState {
    pub pool: SqlitePool,
    pub config: Config,
    pub admin_login_attempts: Arc<Mutex<HashMap<String, Vec<i64>>>>,
}

impl AppState {
    pub fn new(pool: SqlitePool, config: Config) -> Self {
        Self {
            pool,
            config,
            admin_login_attempts: Arc::new(Mutex::new(HashMap::new())),
        }
    }
}
