# URL Shortener Starter

This workspace contains:

- `backend/`: FastAPI + Firebase Auth verification + Firestore storage
- `frontend/`: Flutter app using Riverpod, dio, and Firebase Auth

## Backend setup

1. Create and activate a Python virtual environment.
2. Install dependencies:
   - `pip install -r backend/requirements.txt`
3. Copy `backend/.env.example` to `backend/.env` and set values.
4. Add your Firebase service account file at the path from `FIREBASE_CREDENTIALS_PATH`.
5. Start API:
   - `uvicorn app.main:app --reload --app-dir backend`

### Implemented endpoints

- `GET /health`
- `POST /api/v1/shorten` (requires `Authorization: Bearer <firebase-id-token>`)
- `GET /api/v1/links` (requires `Authorization: Bearer <firebase-id-token>`)
- `GET /r/{code}` (302 redirect)

## Frontend setup

1. Install Flutter dependencies:
   - `cd frontend`
   - `flutter pub get`
2. Configure Firebase for Flutter app (required before first run):
   - install FlutterFire CLI: `dart pub global activate flutterfire_cli`
   - from `frontend/`: `flutterfire configure`
   - this adds Firebase platform files and config
3. Enable Email/Password sign-in in Firebase Console Authentication settings.
4. Run app:
   - `flutter run`

The screen includes:
- long URL input
- Firebase email/password registration and sign in
- short URL creation call to backend
- copy short URL action
- user link history list with refresh
