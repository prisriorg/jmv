<div align="center">
  <img src="assets/images/jmv_logo.png" alt="JMV Logo" width="200" />
  <h1>JMV — Jai Maa Vaishno Garments &amp; Shumitra Saree Ghar</h1>
  <p><strong>Indian Ethnic Fashion E-Commerce App • Rust Backend • Complete Inventory &amp; Admin Panel</strong></p>

  <p>
    <a href="https://github.com/prisriorg/jmv/releases/latest/download/app-release.apk">
      <img src="https://img.shields.io/badge/Download_APK-v1.0.0_(Build_2)-8C1633?style=for-the-badge&logo=android&logoColor=white" alt="Download Latest APK" />
    </a>
    <a href="https://github.com/prisriorg/jmv/releases/latest/download/app-release.aab">
      <img src="https://img.shields.io/badge/Download_AAB-Play_Store-137A54?style=for-the-badge&logo=googleplay&logoColor=white" alt="Download Play Store AAB" />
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
    <strong>Version:</strong> <code>1.0.0+2</code> &nbsp;•&nbsp;
    <strong>Database:</strong> SQLite (<code>sqlx</code>) &nbsp;•&nbsp;
    <strong>Media CDN:</strong> Cloudflare R2 (WebP)
  </p>
</div>

<p align="center">
  <img src="docs/screenshots/feature_graphic.webp" alt="JMV Feature Banner" width="100%" />
</p>

---

## 📥 Download Latest Release (`v1.0.0+2`)

- **Android APK (Direct Install):** [app-release.apk](https://github.com/prisriorg/jmv/releases/latest/download/app-release.apk)
- **Android App Bundle (Google Play Store):** [app-release.aab](https://github.com/prisriorg/jmv/releases/latest/download/app-release.aab)
- **All Releases & Notes:** [GitHub Releases](https://github.com/prisriorg/jmv/releases)

---

## 📸 App Screenshots

<p align="center">
  <img src="docs/screenshots/inapp_splash.webp" alt="Splash Screen" width="23%" />
  <img src="docs/screenshots/inapp_onboarding.webp" alt="Onboarding Screen" width="23%" />
  <img src="docs/screenshots/inapp_login.webp" alt="Phone OTP Login" width="23%" />
  <img src="docs/screenshots/inapp_home.webp" alt="Home Storefront" width="23%" />
</p>

<p align="center">
  <img src="docs/screenshots/inapp_categories.webp" alt="Categories" width="23%" />
  <img src="docs/screenshots/inapp_product.webp" alt="Product Details & Variants" width="23%" />
  <img src="docs/screenshots/inapp_profile.webp" alt="Profile & Orders" width="23%" />
</p>

---

## 🖥️ Admin Panel

<p align="center">
  <img src="docs/screenshots/admin_dashboard.webp" alt="JMV Admin Dashboard" width="96%" />
</p>

---

## ✨ Features

### Flutter App (`org.prisri.jmv`)
- **Forced Google Play In-App Updates:** Uses `in_app_update` (`performImmediateUpdate`) so users always stay on the latest Play Store version with a full-screen blocking update prompt.
- **Animated Splash, Onboarding & Phone OTP Login:** Ruby silk splash with falling rose petals and golden comet lines, 3-slide onboarding with continuous `Hero` logo, and `+91` phone + OTP login (with guest `Skip`).
- **100% Live Backend Data + Shimmer Skeletons:** Zero hardcoded dummy catalog — products, category cover images, coupons, addresses, orders, and notifications load live from `https://jmv.devsri.com/api` with smooth shimmer loading skeletons and pull-to-refresh.
- **Color Variants & Exact Matching:** Product cards and product details stay perfectly synced to the displayed variant image, with live color swatch switching and size selection.
- **Flying Add-to-Cart & Complete Checkout Flow:** Product photo arcs into the bouncing cart icon; full cart, coupons, address validation, COD/UPI/Card checkout, boom order confirmation animation, order tracking timeline, cancel & reorder.
- **Hardware Back Handling:** Closes drawer → returns to Home tab → double-press to exit.
- **Play Store Legal Screens:** Privacy Policy, Terms of Service, Return Policy, and Delete Account.

### Rust Backend (`backend/`) & Admin Panel
- Built with **Rust + Axum + Tokio + SQLx (SQLite)** with automatic schema upgrades and seeding.
- **Login-Protected Responsive Admin Panel** ([`jmv.devsri.com/admin`](https://jmv.devsri.com/admin)):
  - Branded loading screen on refresh (no login flash), hash-based full-page routing (zero popups), pagination, and crisp SVG icons.
  - **Complete Inventory Management:** SKU tracking, stock KPI cards (Total SKUs, Units, Stock Value, Low Stock, Out of Stock), quick `-1` / `+1` / `+10` restock actions, CSV export, full-page Stock Settings editor, automatic sale deduction & cancellation restock, low-stock alerts, and Stock Movement History logs.
  - **Category Management:** Responsive cover-image grid, display order, full-page Category Editor with live WebP upload, and rename cascade across products.
  - **Products, Orders, Customers, Analytics, Transactions CSV, Coupons & Notifications.**
- **Cloudflare R2 WebP CDN:** Client-side live resize + WebP transcoding before upload for fast loading and immutable caching.
- **GitHub Actions CI/CD:** Automated Rust release binary deploy (`deploy-backend.yml`) and signed Android `.aab` + `.apk` builds (`build-android.yml`).

---

## 📁 Project Structure

```text
jai_maa_vaishno_garments_app/
├── lib/                        # Flutter frontend (org.prisri.jmv)
│   ├── main.dart               # App entry & live backend sync
│   ├── core/                   # Theme, effects & forced Play Store updates
│   ├── data/                   # ApiService & Store (live backend state)
│   ├── widgets/                # ProductCard, ProductImage, Shimmer Skeletons
│   └── screens/                # Splash, Onboarding, Login, Shell, Home, Categories,
│                               # Product, Wishlist, Cart, Checkout, OrderSuccess,
│                               # Orders, OrderDetails, Addresses, Notifications, Help, Profile, Legal
├── backend/                    # Rust + Axum + SQLite REST API
│   ├── Cargo.toml
│   ├── static/admin.html       # Responsive login-protected Admin Panel
│   ├── static/landing.html     # Public storefront landing page
│   ├── static/legal.html       # Privacy, Terms, Returns & Delete Account pages
│   └── src/
│       ├── main.rs             # Server & routes
│       ├── config.rs           # Env & R2 WebP URL resolver
│       ├── db.rs               # SQLite schema & safe migrations
│       ├── models.rs           # DTOs
│       ├── seed.rs             # Initial seed data
│       └── routes/             # health, auth, catalog, inventory, addresses, orders,
│                               # notifications, admin, upload, media
├── docs/screenshots/           # Real device screenshots & feature graphic
└── .github/workflows/          # GitHub Actions Android build & backend deploy
```

---

## 🌐 Live Links

- **Website:** `https://jmv.devsri.com`
- **Admin Panel:** `https://jmv.devsri.com/admin`
- **API Health:** `https://jmv.devsri.com/api/health`
- **Privacy Policy:** `https://jmv.devsri.com/privacy`
- **Terms of Service:** `https://jmv.devsri.com/terms`
- **Delete Account:** `https://jmv.devsri.com/delete-account`
