# gold-valuation-app

A Flutter app for gold shops to calculate jewelry valuations, manage shop rates, export PDF/Excel reports, and sync records with Supabase.

You enter item details (gross weight, stone weight, purity/karat, making charges, wastage), and the app computes the net gold weight, fine weight, and total valuation in real time, then saves the valuation and lets you share a formatted PDF receipt or Excel sheet.

---

### How it works

1. **State & Auth (`lib/providers/`)**: `AuthProvider` handles local shop admin login (`SharedPreferences`), `SettingsProvider` stores shop profile/logo and gold rates, and `ValuationProvider` manages the active valuation items and totals.
2. **Persistence (`lib/repositories/`)**: `ValuationRepository` reads and writes valuation history to Supabase.
3. **Export (`lib/services/pdf_service.dart`)**: Generates printable/shareable PDF valuation slips (`pdf`, `printing`, `share_plus`) alongside Excel exports (`excel`).

---

### Codebase layout

```text
lib/
  main.dart                 # HTTP timeout setup, Supabase init, Provider wiring
  app_theme.dart            # App theme and colors
  models/                   # valuation, valuation_item, shop_settings
  providers/                # auth_provider, settings_provider, valuation_provider
  repositories/             # valuation_repository (Supabase persistence)
  screens/                  # login_screen, valuation_screen, history_screen, settings_screen
  services/                 # pdf_service (PDF generation & sharing)
  widgets/                  # item_row_widget, summary_card
```

---

### Packages

* **Container Package (GitHub Packages):** The Flutter Web build is packaged as an `nginx:alpine` Docker image and published to GitHub Container Registry (`ghcr.io/harshvishwakarma0/gold-valuation-app:latest`).
  ```bash
  docker pull ghcr.io/harshvishwakarma0/gold-valuation-app:latest
  docker run -p 8080:80 ghcr.io/harshvishwakarma0/gold-valuation-app:latest
  ```
* **Flutter Dependencies (`pubspec.yaml`):** `provider`, `supabase_flutter`, `http`, `shared_preferences`, `pdf`, `printing`, `file_picker`, `share_plus`, `path_provider`, `uuid`, `intl`, `image_picker`, `excel`.

---

### Releases

Pre-built Android APKs (`app-release.apk`) are published in the **GitHub Releases** tab via `.github/workflows/release.yml`, which runs `flutter analyze`, `flutter test`, builds the release APK and Web bundle, and tags `v1.0.0`.

*(Local valuation calculation and PDF/Excel export work offline; pass `--dart-define` when building from source to connect your own Supabase project.)*

---

### Run locally

1. **Install dependencies**
   ```bash
   flutter pub get
   ```

2. **Run with your Supabase credentials**
   ```bash
   flutter run \
     --dart-define=SUPABASE_URL=https://YOUR_PROJECT_ID.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
   ```

   *(Default local admin credentials on first launch: `admin` / `admin123` — changeable in Settings.)*
