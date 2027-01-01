<div align="center">
  <img src="assets/images/jmv_logo.png" alt="JMV Logo" width="220" />
  <h1>JMV — Jai Maa Vaishno Garments &amp; Shumitra Saree Ghar</h1>
  <p><strong>Luxury Indian Ethnic Fashion E-Commerce App + Rust Backend + Mobile-Friendly Admin Panel</strong></p>

  <p>
    <a href="https://github.com/prisriorg/jmv/releases/latest/download/app-release.apk">
      <img src="https://img.shields.io/badge/Download_APK-Latest_Release-8C1633?style=for-the-badge&logo=android&logoColor=white" alt="Download Latest APK" />
    </a>
    <a href="https://jmv.devsri.com/admin">
      <img src="https://img.shields.io/badge/Admin_Panel-Live-6B0A1E?style=for-the-badge&logo=googlechrome&logoColor=FFE0A3" alt="Live Admin Panel" />
    </a>
    <a href="https://jmv.devsri.com/api/health">
      <img src="https://img.shields.io/badge/API-Rust_+_Axum-0E6245?style=for-the-badge&logo=rust&logoColor=white" alt="Rust Backend API" />
    </a>
  </p>

  <p>
    <strong>Package ID:</strong> <code>org.prisri.jmv</code> &nbsp;•&nbsp;
    <strong>Database:</strong> SQLite (<code>sqlx</code>) &nbsp;•&nbsp;
    <strong>Media CDN:</strong> Cloudflare R2 (WebP)
  </p>
</div>

---

## 📥 Download Latest Android APK

- **Direct Download (Latest Release):** [app-release.apk](https://github.com/prisriorg/jmv/releases/latest/download/app-release.apk)
- **All Releases:** [GitHub Releases](https://github.com/prisriorg/jmv/releases)

---

## 📸 Screenshots

<p align="center">
  <img src="docs/screenshots/splash.jpg" alt="Splash Screen" width="24%" />
  <img src="docs/screenshots/onboarding.jpg" alt="Onboarding Screen" width="24%" />
  <img src="docs/screenshots/header.jpg" alt="Home Header" width="44%" />
</p>

<p align="center">
  <img src="docs/screenshots/admin_dashboard.jpg" alt="JMV Admin Panel" width="88%" />
</p>

---

## ✨ Features

### Flutter App (`org.prisri.jmv`)
- **Animated Splash Screen:** Flowing ruby silk backdrop, falling rose petals, glowing golden lines sweeping from both sides, and golden lotus.
- **Onboarding & Phone OTP Login:** 3-slide onboarding with `Hero` JMV logo continuity into `+91` phone number + 4-digit OTP login (demo OTP: `1234`) and guest `Skip`.
- **Home Storefront:** Silk JMV header, live search, auto-sliding banners, real circular category photos, New Arrivals, Shop by Occasion, Best Sellers, Price Picks, Bridal Spotlight, and Trust Strip.
- **30 Products & Color Variants:** 6 items per category (`Sarees`, `Kurtis`, `Suits`, `Lehengas`, `Men's Wear`) with live color swatch selectors and size options.
- **Flying Add-to-Cart Animation:** Product image arcs smoothly into the bouncing AppBar cart icon with haptic feedback.
- **Complete Order Flow:** Cart (free delivery banner, live coupon codes like `JMV10`), Checkout (saved addresses, COD/UPI/Card), **Boom Order Confirmed** celebration, Order History, Tracking Timeline, Cancel & Reorder.
- **Hardware Back Handling:** Closes drawer → returns to Home tab → double-press to exit.
- **Live Backend Sync:** Fetches products, WebP R2 image URLs, active coupons, addresses, orders, and notifications from `https://jmv.devsri.com/api`.

### Rust Backend (`backend/`)
- Built with **Rust + Axum + Tokio + SQLx (SQLite)** with automatic schema setup & seeding.
- **Cloudflare R2 WebP CDN:** All 19 images transcoded to WebP (`9.5 MB → 686 KB`, **93% smaller**) with immutable caching.
- **Live Mobile-Friendly Admin Panel** at [`https://jmv.devsri.com/admin`](https://jmv.devsri.com/admin):
  - Dashboard KPIs, Revenue Analytics chart, Top Products, Recent Orders
  - Products CRUD (Add / Edit / Delete), Categories, Inventory & Pricing
  - Orders management with live status updates (auto-notifies app users)
  - Customers directory, Transactions CSV export, Coupons CRUD, Broadcast Notifications
- **GitHub Actions CI/CD:** `.github/workflows/deploy-backend.yml` builds the release binary on GitHub Actions (`ubuntu-latest`) and deploys only the compiled binary to the VPS.

---

## 📁 Project Structure

```text
jai_maa_vaishno_garments_app/
├── lib/                        # Flutter frontend
│   ├── main.dart               # App entry & live backend sync
│   ├── core/                   # Theme tokens & animations (flyToCart, Shine, Reveal)
│   ├── data/                   # ApiService & Store state management
│   ├── widgets/                # Reusable ProductCard & R2 ProductImage
│   └── screens/                # Splash, Onboarding, Login, Shell, Home, Categories,
│                               # Product, Wishlist, Cart, Checkout, OrderSuccess,
│                               # Orders, OrderDetails, Addresses, Notifications, Help, Profile
├── backend/                    # Rust + Axum + SQLite REST API
│   ├── Cargo.toml
│   ├── .env.example
│   ├── static/admin.html       # Embedded mobile-friendly Admin Panel
│   └── src/
│       ├── main.rs             # Server & routes
│       ├── config.rs           # Env & R2 WebP URL resolver
│       ├── db.rs               # SQLite schema & auto-seeding
│       ├── models.rs           # DTOs
│       ├── seed.rs             # 30 products + variants seed
│       └── routes/             # health, auth, catalog, addresses, orders, notifications, admin, media
├── docs/screenshots/           # README screenshots
└── .github/workflows/          # GitHub Actions release build & deploy
```

---

## 🚀 Run Locally

### Flutter App
```bash
flutter pub get
flutter run
```

### Rust Backend
```bash
cd backend
cp .env.example .env
cargo run
```
Server runs on `http://0.0.0.0:3000`. Health check: `GET /api/health`. Admin UI: `GET /admin`.

---

## 🌐 Live Endpoints

- **Admin Panel:** `https://jmv.devsri.com/admin`
- **API Health:** `https://jmv.devsri.com/api/health`
- **Products API:** `https://jmv.devsri.com/api/products`
- **Media Config:** `https://jmv.devsri.com/api/media/config`
