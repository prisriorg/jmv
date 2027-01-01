# JMV Backend (Rust + Axum)

REST API backend for the **Jai Maa Vaishno Garments** Flutter app.

## Run

```bash
cd backend
cargo run
```

Server listens on `http://0.0.0.0:3000` (override with `PORT=8080`).

## Endpoints

- `GET    /api/health`
- `POST   /api/auth/send-otp` `{ "phone": "9876543210" }`
- `POST   /api/auth/verify-otp` `{ "phone": "9876543210", "otp": "1234" }`
- `GET    /api/categories`
- `GET    /api/products?category=Sarees&q=silk&sort=price_asc`
- `GET    /api/products/:id`
- `GET    /api/addresses`
- `POST   /api/addresses`
- `PUT    /api/addresses/:id/default`
- `DELETE /api/addresses/:id`
- `GET    /api/orders`
- `POST   /api/orders`
- `GET    /api/orders/:id`
- `POST   /api/orders/:id/cancel`
- `GET    /api/notifications`
- `POST   /api/notifications/read-all`
