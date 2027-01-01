# JMV app

Needs Flutter 3.27 or newer.

    cd jmv_app
    flutter create . --project-name jmv_app --platforms=android,ios
    flutter pub get
    dart run flutter_launcher_icons
    flutter run

`flutter create .` adds the android/ios folders and keeps the existing code.

## Remove the white flash before the splash (Android)
In `android/app/src/main/res/drawable/launch_background.xml` and
`drawable-v21/launch_background.xml`, replace the first item's drawable with `#2A0208`
(add `<color name="splash">#2A0208</color>` in `res/values/colors.xml` and use `@color/splash`).
Android 12+ also shows the app icon briefly; that is system behaviour.

## Before going live
- Products are demo data in `lib/data.dart`.
- Product, model and gift images are low-resolution crops from the mockup. Replace them with real photos.
- Login, payment, orders and backend are not built.
- The 50% first-order offer is a banner only; the cart does not apply it.
