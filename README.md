# Astra Finance

AI-powered personal finance tracker with realtime Supabase sync, SwiftData caching, Apple Charts insights, and OpenAI coaching.

---

## Features

- Email/password auth with Supabase session restoration.
- Transactions dashboard with realtime updates, caching, charts, and search filters.
- Budget planning with progress tracking, warnings at 80%, and toast notifications.
- AI assistant for spending insights and conversational guidance.
- Settings module with theme, currency, locale, logout, and account deletion flow.

---

## Requirements

- macOS Sonoma (14) or later
- Xcode 15.0 or later
- iOS 17 SDK
- Supabase project credentials (URL + anon key)
- OpenAI API key

---

## Environment Configuration

1. Copy `.env.example` to `.env` at the repository root.
2. Fill in secrets:
   ```
   SUPABASE_URL=your-project-url
   SUPABASE_ANON_KEY=your-anon-key
   OPENAI_API_KEY=your-openai-api-key
   ```
3. Optionally mirror keys into `Config.plist` if you prefer bundled configuration.

Supabase setup instructions and SQL schema live in `SupabaseSetup.md`.

---

## Install & Run

```bash
git clone <repo-url>
cd AstraFinanceApp
open AstraFinance.xcodeproj
```

1. Select the `AstraFinance` scheme.
2. Choose an iOS 17 simulator or physical device.
3. Build & run with `⌘ + R`.

The app depends only on Swift Package Manager—no CocoaPods step required.

---

## Project Structure

```
AstraFinanceApp/
├─ AstraFinance.xcodeproj
├─ AstraFinance/
│  ├─ AstraFinanceApp.swift         // App entry point + SwiftData container
│  ├─ ContentView.swift             // Auth gate + tab navigation
│  ├─ Models/                       // SwiftData Codable models
│  ├─ ViewModels/                   // MVVM logic per feature
│  ├─ Views/                        // SwiftUI screens
│  ├─ Services/                     // Supabase, OpenAI, domain services
│  ├─ Components/                   // Shared UI (toast, etc.)
│  └─ Utils/                        // Helpers (color, theme)
├─ SupabaseSetup.md                 // Backend configuration guide
├─ .env.example
└─ README.md
```

---

## Testing Checklist

- ✅ Build succeeds on iOS 17 simulator.
- ✅ Authentication, dashboard, transactions, budgets, AI assistant, and settings flows smoke-tested.
- ☐ Automated unit/UI tests pending (add targets as needed).

---

## App Store Submission Checklist

- [ ] Update app name, icon, and bundle ID to production values.
- [ ] Configure App Store Connect metadata, privacy policy, and review notes.
- [ ] Provide marketing screenshots (Dashboard, Transactions, Budgets, AI Assistant, Settings).
- [ ] Verify GDPR/CCPA compliance for Supabase + OpenAI data handling.
- [ ] Enable Push Notifications if extending alerts beyond in-app toasts.
- [ ] Run on physical devices covering light/dark modes and different locales.
- [ ] Archive build (`Product > Archive`) and validate via Xcode Organizer before upload.

---

## License

Proprietary – All rights reserved.

