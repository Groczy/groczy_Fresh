# Groczy Customer Web

Flutter Web front-end for **Groczy** — a fresh grocery & veggies delivery app.
Customers browse the catalog, manage cart & wishlist, place orders and track deliveries.
Admins use a separate app ([groczy_admin](https://github.com/Groczy/groczy_admin)).

## Tech Stack

| Concern | Choice |
|---|---|
| Framework | Flutter 3.50.1 (web) |
| Backend | Firebase — Auth, Cloud Firestore, Storage |
| State | Riverpod (`flutter_riverpod`) |
| Routing | `go_router` (hash strategy → `#/route`, GH Pages friendly) |
| Payments | Razorpay Checkout |
| Styling | Google Fonts (Poppins) + Material 3 |

## Live Site

https://groczy.github.io/groczy_customer/

## Getting Started

```bash
flutter pub get
flutter run -d chrome
```

### Build for production

```bash
flutter build web --release --base-href "/groczy_customer/"
```

`--base-href` must match the repository name, since the app is served from the
`/groczy_customer/` sub-path on GitHub Pages.

## Deployment

Pushes to `main` automatically trigger **Deploy to GitHub Pages**
(`.github/workflows/deploy.yml`), which builds the Flutter web bundle and
publishes it to the `gh-pages` branch via GitHub Actions.

To deploy manually, go to **Actions → Deploy to GitHub Pages → Run workflow**.

## Firebase

Configuration lives in `lib/firebase_options.dart` (Firebase web API keys are
public by design — access is enforced by `firestore.rules`).

```bash
flutterfire configure   # only needed if the Firebase project changes
```

Security rules live in [`firestore.rules`](firestore.rules) and must be applied
with:

```bash
firebase deploy --only firestore:rules
```

## Project Layout

```
lib/
├── main.dart              # App entry, GoRouter config, Firebase init
├── constants/             # Theme, strings, responsive breakpoints
├── models/                # Data models
├── providers/             # Riverpod providers
├── services/              # Auth + product data services
├── screens/               # Home, product, cart, orders, profile, auth…
├── widgets/               # Shared UI widgets
└── firebase_options.dart  # Firebase web config
```
