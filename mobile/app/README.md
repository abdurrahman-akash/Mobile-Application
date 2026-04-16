# Money Manager Mobile App

Flutter client for Money Manager.

## Setup

1. Install dependencies:

```bash
flutter pub get
```

2. Run the app:

```bash
flutter run
```

## API Configuration

Auth datasource uses the backend API directly.

- Default base URL: `http://10.0.2.2:3000/api` (Android emulator)
- Override with dart-define:

```bash
flutter run --dart-define=API_BASE_URL=http://localhost:3000/api
```

## Auth Endpoints Used by Mobile

- `POST /auth/signup`
- `POST /auth/login`
- `POST /auth/refresh`
- `GET /auth/me`
- `POST /auth/logout`

Access and refresh tokens are persisted via `shared_preferences`.

## Quality Commands

```bash
flutter analyze
flutter test
```
