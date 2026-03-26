# Couple Companion – AI Powered Relationship App

Monorepo layout:

| Path | Stack |
|------|--------|
| `mobile/` | Flutter (Android + iOS), Provider, Firebase, Google Maps |
| `backend/` | Node.js 18+ (Express), MVC-style folders, MySQL |
| `backend/migrations/` | MySQL schema |
| `backend/seed/` | Dummy data for QA |

## Prerequisites

- Node.js 18+
- MySQL 8+
- Flutter 3.24+ (SDK on `PATH`)
- Firebase project with **Auth** (Email, Google, Phone), **Firestore**, **Storage**
- API keys: Gemini, Hugging Face, TMDB, Google Places, Amadeus, OpenWeather
- Google Maps SDK keys for Android & iOS

## 1. Database

```bash
mysql -u root -p < backend/migrations/001_schema.sql
mysql -u root -p couple_companion < backend/seed/dummy_data.sql
```

Or:

```bash
cd backend
cp .env.example .env   # edit credentials
npm install
npm run migrate
```

## 2. Backend API

```bash
cd backend
cp .env.example .env
```

Fill:

- `MYSQL_*`, `GEMINI_API_KEY`, `HUGGINGFACE_API_TOKEN`, `TMDB_API_KEY`, `GOOGLE_PLACES_API_KEY`, `AMADEUS_API_KEY` / `AMADEUS_API_SECRET`, `OPENWEATHER_API_KEY`
- `FIREBASE_SERVICE_ACCOUNT_JSON` (full JSON string of a Firebase service account) for token verification
- Local dev shortcut: `DEV_AUTH_BYPASS=1` (never use in production)

```bash
npm run dev
# http://localhost:4000/health
```

### REST map

| Area | Base path |
|------|-----------|
| Auth / user | `/api/auth` |
| Couple link & QR | `/api/couple` |
| Budget & expenses & Gemini summary | `/api/budget` |
| Travel (Places + Amadeus + Weather + Gemini) | `/api/travel` |
| Movies (TMDB + JustWatch + Gemini) | `/api/movies` |
| Memories (multipart + Storage) | `/api/memories` |
| Mood / shayari / tips (Gemini + HF) | `/api/ai` |
| Location MySQL snapshot | `/api/location` |
| Chat | `/api/chat` |

## 3. Flutter app

```bash
cd mobile
flutter create . --project-name couple_companion --org com.couple.companion
```

This adds `android/`, `ios/`, etc., next to the existing `lib/` and `pubspec.yaml`.

```bash
cp .env.example .env
flutter pub get
dart run flutterfire configure
```

`flutterfire configure` overwrites `lib/firebase_options.dart` with real values.

### Maps

- **Android**: `android/app/src/main/AndroidManifest.xml` — add `meta-data` `com.google.android.geo.API_KEY`
- **iOS**: `AppDelegate` / `Info.plist` — add `GMSApiKey`

### Run

```bash
flutter run
```

Use `API_BASE_URL` in `.env` so the emulator/device can reach the API (see `.env.example`).

## 4. Feature ↔ implementation notes

- **Realtime location**: `mobile/lib/services/live_location_service.dart` writes `couples/{coupleId}/locations/{firebaseUid}` every ~2s (plus position stream). Partner reads the same doc. **Safe mode** stores `safeModeUntil` on the doc; extend the client to auto-call `stop()` when expired.
- **Presence**: `LiveLocationService.setOnline` → `couples/{id}/presence/{uid}`.
- **Watch together**: Firestore `couples/{id}/watch/sync` for play/pause + timer; MySQL `/api/movies/sync` stores session row.
- **Budget AI**: `GET /api/budget/ai-summary` → Gemini.
- **Travel**: `POST /api/travel/plan` aggregates Places, Amadeus (IATA codes), OpenWeather, Gemini itinerary, saves `trips` row.
- **JustWatch**: unofficial GraphQL/search in `backend/src/services/justwatchService.js` — endpoints change; treat as best-effort and swap URLs if needed.
- **Gesture unlock (in-app)**: `GestureUnlockSheet` — wire detected gestures to your chat / map routes.
- **Android Quick Settings tile & photo widgets**: require small Kotlin/Swift bridges (`MethodChannel`) and optionally `home_widget`; see comments in `settings_screen.dart` and extend `android/` after `flutter create`.

## 5. External APIs (references)

- [Google AI Gemini](https://ai.google.dev/)
- [Hugging Face Inference](https://huggingface.co/inference-api)
- [TMDB](https://www.themoviedb.org/documentation/api)
- [Amadeus for Developers](https://developers.amadeus.com/)
- [OpenWeather](https://openweathermap.org/api)
- [Google Places](https://developers.google.com/maps/documentation/places/web-service)

## 6. Security

- Never commit `.env` or service account JSON.
- Keep `DEV_AUTH_BYPASS` off outside local dev.
- Firestore rules must restrict reads/writes to the authenticated couple only (deploy rules before production).

## License

Private / your product — adjust as needed.
