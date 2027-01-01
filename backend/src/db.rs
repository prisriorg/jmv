use sqlx::{sqlite::SqlitePoolOptions, SqlitePool};

use crate::seed;

const SCHEMA_SQL: &str = r#"
CREATE TABLE IF NOT EXISTS categories (
    name TEXT PRIMARY KEY,
    sort_order INTEGER NOT NULL,
    image TEXT NOT NULL DEFAULT ''
);

CREATE TABLE IF NOT EXISTS products (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    category TEXT NOT NULL,
    image TEXT NOT NULL,
    price INTEGER NOT NULL,
    mrp INTEGER NOT NULL,
    discount_pct INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS product_variants (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    color_hex TEXT NOT NULL,
    image TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS addresses (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    phone TEXT NOT NULL,
    line TEXT NOT NULL,
    city TEXT NOT NULL,
    pincode TEXT NOT NULL,
    is_default INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS orders (
    id TEXT PRIMARY KEY,
    date_label TEXT NOT NULL,
    item_count INTEGER NOT NULL,
    subtotal INTEGER NOT NULL,
    discount INTEGER NOT NULL,
    delivery_fee INTEGER NOT NULL,
    total INTEGER NOT NULL,
    payment_method TEXT NOT NULL,
    address_summary TEXT NOT NULL,
    status TEXT NOT NULL,
    step_index INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS order_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    order_id TEXT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    product_id TEXT NOT NULL,
    name TEXT NOT NULL,
    image TEXT NOT NULL,
    price INTEGER NOT NULL,
    qty INTEGER NOT NULL,
    size TEXT NOT NULL,
    color TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS notifications (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    body TEXT NOT NULL,
    time TEXT NOT NULL,
    is_read INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS otp_codes (
    phone TEXT PRIMARY KEY,
    code TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS coupons (
    code TEXT PRIMARY KEY,
    discount_pct INTEGER NOT NULL,
    min_order INTEGER NOT NULL DEFAULT 0,
    is_active INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE IF NOT EXISTS admin_sessions (
    token TEXT PRIMARY KEY,
    created_at INTEGER NOT NULL,
    expires_at INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS user_sessions (
    token TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    created_at INTEGER NOT NULL,
    expires_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS notification_reads (
    user_id TEXT NOT NULL,
    notification_id TEXT NOT NULL,
    PRIMARY KEY (user_id, notification_id)
);

CREATE TABLE IF NOT EXISTS order_seq (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    next_val INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS store_settings (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    delivery_type TEXT NOT NULL DEFAULT 'fixed',
    delivery_value INTEGER NOT NULL DEFAULT 79,
    free_delivery_above INTEGER NOT NULL DEFAULT 999,
    gst_enabled INTEGER NOT NULL DEFAULT 0,
    gst_type TEXT NOT NULL DEFAULT 'percent',
    gst_value INTEGER NOT NULL DEFAULT 5
);

CREATE TABLE IF NOT EXISTS inventory_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    product_id TEXT NOT NULL,
    product_name TEXT NOT NULL,
    change_qty INTEGER NOT NULL,
    previous_stock INTEGER NOT NULL,
    new_stock INTEGER NOT NULL,
    reason TEXT NOT NULL,
    note TEXT NOT NULL DEFAULT '',
    created_at TEXT NOT NULL
);
"#;

pub async fn init_db(database_url: &str) -> Result<SqlitePool, sqlx::Error> {
    let pool = SqlitePoolOptions::new()
        .max_connections(5)
        .connect(database_url)
        .await?;

    sqlx::query("PRAGMA foreign_keys = ON;")
        .execute(&pool)
        .await?;

    for stmt in SCHEMA_SQL.split(';').map(str::trim).filter(|s| !s.is_empty()) {
        sqlx::query(stmt).execute(&pool).await?;
    }

    // Safe idempotent column upgrades for existing databases
    for alter in [
        "ALTER TABLE products ADD COLUMN sku TEXT NOT NULL DEFAULT ''",
        "ALTER TABLE products ADD COLUMN stock INTEGER NOT NULL DEFAULT 20",
        "ALTER TABLE products ADD COLUMN low_stock_threshold INTEGER NOT NULL DEFAULT 5",
        "ALTER TABLE categories ADD COLUMN image TEXT NOT NULL DEFAULT ''",
        "ALTER TABLE admin_sessions ADD COLUMN expires_at INTEGER NOT NULL DEFAULT 0",
        "ALTER TABLE orders ADD COLUMN user_id TEXT NOT NULL DEFAULT ''",
        "ALTER TABLE addresses ADD COLUMN user_id TEXT NOT NULL DEFAULT ''",
        "ALTER TABLE notifications ADD COLUMN user_id TEXT NOT NULL DEFAULT ''",
        "ALTER TABLE orders ADD COLUMN gst_amount INTEGER NOT NULL DEFAULT 0",
        "ALTER TABLE products ADD COLUMN images TEXT NOT NULL DEFAULT '[]'",
    ] {
        let _ = sqlx::query(alter).execute(&pool).await;
    }

    let _ = sqlx::query(
        "INSERT OR IGNORE INTO store_settings (id, delivery_type, delivery_value, free_delivery_above, gst_enabled, gst_type, gst_value)
         VALUES (1, 'fixed', 79, 999, 0, 'percent', 5)",
    )
    .execute(&pool)
    .await;

    // Initialize monotonic order sequence safely without resetting existing data
    let existing_seq: Option<(i64,)> =
        sqlx::query_as("SELECT next_val FROM order_seq WHERE id = 1")
            .fetch_optional(&pool)
            .await?;
    if existing_seq.is_none() {
        let max_num: Option<(i64,)> = sqlx::query_as(
            "SELECT MAX(CAST(SUBSTR(id, 4) AS INTEGER)) FROM orders WHERE id GLOB 'JMV[0-9]*'",
        )
        .fetch_optional(&pool)
        .await
        .ok()
        .flatten();
        let start = max_num.map(|(n,)| n + 1).unwrap_or(1001).max(1001);
        sqlx::query("INSERT OR IGNORE INTO order_seq (id, next_val) VALUES (1, ?)")
            .bind(start)
            .execute(&pool)
            .await?;
    }

    seed_if_empty(&pool).await?;

    // Backfill SKUs for any existing rows with empty SKU
    let _ = sqlx::query(
        "UPDATE products SET sku = 'JMV-' || printf('%03s', id) WHERE sku = ''",
    )
    .execute(&pool)
    .await;

    // Backfill default category images for existing categories without an image
    for (cat_name, img_path) in [
        ("Sarees", "assets/images/cat_saree.jpg"),
        ("Kurtis", "assets/images/cat_kurti.jpg"),
        ("Suits", "assets/images/cat_suit.jpg"),
        ("Lehengas", "assets/images/cat_lehenga.jpg"),
        ("Men's Wear", "assets/images/cat_men.jpg"),
    ] {
        let _ = sqlx::query(
            "UPDATE categories SET image = ? WHERE name = ? AND (image IS NULL OR image = '')",
        )
        .bind(img_path)
        .bind(cat_name)
        .execute(&pool)
        .await;
    }

    Ok(pool)
}

async fn seed_if_empty(pool: &SqlitePool) -> Result<(), sqlx::Error> {
    let (cat_count,): (i64,) = sqlx::query_as("SELECT COUNT(*) FROM categories")
        .fetch_one(pool)
        .await?;
    if cat_count == 0 {
        for (i, cat) in seed::categories().into_iter().enumerate() {
            sqlx::query("INSERT INTO categories (name, sort_order) VALUES (?, ?)")
                .bind(cat)
                .bind(i as i64)
                .execute(pool)
                .await?;
        }
    }

    let (prod_count,): (i64,) = sqlx::query_as("SELECT COUNT(*) FROM products")
        .fetch_one(pool)
        .await?;
    if prod_count == 0 {
        for p in seed::products() {
            sqlx::query(
                "INSERT INTO products (id, name, category, image, price, mrp, discount_pct)
                 VALUES (?, ?, ?, ?, ?, ?, ?)",
            )
            .bind(&p.id)
            .bind(&p.name)
            .bind(&p.category)
            .bind(&p.image)
            .bind(p.price as i64)
            .bind(p.mrp as i64)
            .bind(p.discount_pct as i64)
            .execute(pool)
            .await?;

            for v in p.variants {
                sqlx::query(
                    "INSERT INTO product_variants (product_id, name, color_hex, image)
                     VALUES (?, ?, ?, ?)",
                )
                .bind(&p.id)
                .bind(v.name)
                .bind(v.color_hex)
                .bind(v.image)
                .execute(pool)
                .await?;
            }
        }
    }

    let (addr_count,): (i64,) = sqlx::query_as("SELECT COUNT(*) FROM addresses")
        .fetch_one(pool)
        .await?;
    if addr_count == 0 {
        for a in seed::addresses() {
            sqlx::query(
                "INSERT INTO addresses (id, name, phone, line, city, pincode, is_default)
                 VALUES (?, ?, ?, ?, ?, ?, ?)",
            )
            .bind(a.id)
            .bind(a.name)
            .bind(a.phone)
            .bind(a.line)
            .bind(a.city)
            .bind(a.pincode)
            .bind(if a.is_default { 1_i64 } else { 0_i64 })
            .execute(pool)
            .await?;
        }
    }

    let (notif_count,): (i64,) = sqlx::query_as("SELECT COUNT(*) FROM notifications")
        .fetch_one(pool)
        .await?;
    if notif_count == 0 {
        for n in seed::notifications() {
            sqlx::query(
                "INSERT INTO notifications (id, title, body, time, is_read)
                 VALUES (?, ?, ?, ?, ?)",
            )
            .bind(n.id)
            .bind(n.title)
            .bind(n.body)
            .bind(n.time)
            .bind(if n.is_read { 1_i64 } else { 0_i64 })
            .execute(pool)
            .await?;
        }
    }

    let (coupon_count,): (i64,) = sqlx::query_as("SELECT COUNT(*) FROM coupons")
        .fetch_one(pool)
        .await?;
    if coupon_count == 0 {
        sqlx::query(
            "INSERT INTO coupons (code, discount_pct, min_order, is_active)
             VALUES ('JMV10', 10, 0, 1)",
        )
        .execute(pool)
        .await?;
    }

    Ok(())
}
