use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ProductVariant {
    pub name: String,
    pub color_hex: String,
    pub image: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Product {
    pub id: String,
    pub name: String,
    pub category: String,
    pub image: String,
    pub price: u32,
    pub mrp: u32,
    pub discount_pct: u32,
    #[serde(default)]
    pub sku: String,
    #[serde(default)]
    pub stock: i64,
    #[serde(default)]
    pub low_stock_threshold: i64,
    #[serde(default)]
    pub images: Vec<String>,
    pub variants: Vec<ProductVariant>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Address {
    pub id: String,
    pub name: String,
    pub phone: String,
    pub line: String,
    pub city: String,
    pub pincode: String,
    pub is_default: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CreateAddressRequest {
    pub name: String,
    pub phone: String,
    pub line: String,
    pub city: String,
    pub pincode: String,
    #[serde(default)]
    pub is_default: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct OrderItem {
    pub product_id: String,
    pub name: String,
    pub image: String,
    pub price: u32,
    pub qty: u32,
    pub size: String,
    pub color: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct OrderRecord {
    pub id: String,
    pub date_label: String,
    pub items: Vec<OrderItem>,
    pub item_count: u32,
    pub subtotal: u32,
    pub discount: u32,
    pub delivery_fee: u32,
    #[serde(default)]
    pub gst_amount: u32,
    pub total: u32,
    pub payment_method: String,
    pub address_summary: String,
    pub status: String,
    pub step_index: i32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct StoreSettingsDto {
    pub delivery_type: String,
    pub delivery_value: u32,
    pub free_delivery_above: u32,
    pub gst_enabled: bool,
    pub gst_type: String,
    pub gst_value: u32,
}

#[derive(Debug, Clone, Deserialize)]
pub struct CreateOrderItem {
    pub product_id: String,
    pub qty: u32,
    pub size: String,
    pub color: String,
}

#[derive(Debug, Clone, Deserialize)]
pub struct CreateOrderRequest {
    pub items: Vec<CreateOrderItem>,
    pub payment_method: String,
    pub address_summary: String,
    #[serde(default)]
    pub coupon_code: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AppNotification {
    pub id: String,
    pub title: String,
    pub body: String,
    pub time: String,
    pub is_read: bool,
}

#[derive(Debug, Deserialize)]
pub struct SendOtpRequest {
    pub phone: String,
}

#[derive(Debug, Serialize)]
pub struct SendOtpResponse {
    pub message: String,
    pub phone: String,
    pub demo_otp: String,
}

#[derive(Debug, Deserialize)]
pub struct VerifyOtpRequest {
    pub phone: String,
    pub otp: String,
}

#[derive(Debug, Serialize)]
pub struct VerifyOtpResponse {
    pub token: String,
    pub phone: String,
}
