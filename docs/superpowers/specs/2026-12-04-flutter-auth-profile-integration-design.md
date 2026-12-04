# Flutter Auth and Profile Integration Design

## Goal

Connect the existing SAPA Flutter login, registration, identity, and profile screens to the PHP users API while preserving the current visual design.

## Current State

- `lib/login/login.dart` navigates to the identity screen without sending credentials.
- `lib/login/regist.dart` validates fields locally but does not register an account.
- `lib/login/identity.dart` collects identity fields and navigates to the app without saving them.
- `lib/profile/profilesaya.dart` displays hard-coded profile data and only clears the navigation stack on logout.
- `http` and `image_picker` are already dependencies. A token-storage package is not currently listed.
- `Api.baseUrl` currently points to `/sapa_api`, but the direct Laragon path in this checkout is `/sapa/backend/sapa_api` unless the server has a matching alias.
- The local `sapa_db.auth_tokens` table already exists and matches the backend migration's columns, indexes, and user cascade.

## Proposed Design

Add a small API/session service rather than putting HTTP and storage logic into widgets. The service will own JSON decoding, status handling, Bearer headers, register/login/profile/logout/delete calls, and photo multipart updates. The API base URL will support a `SAPA_API_BASE_URL` Dart define, with defaults for the Android emulator and local desktop/browser. Add `flutter_secure_storage` for the raw Bearer token; do not persist the password.

At app startup, load the saved token and call `GET /users/me.php`. A valid response restores `Api.userAktif` and opens the app; an invalid/expired token clears local session data and opens Login. Login sends credentials, stores the returned token, updates `Api.userAktif`, and routes to identity completion when required profile fields are missing, otherwise to the existing bottom navigation. Registration calls the register endpoint and then logs in using the submitted credentials; after success, it follows the same profile-completion routing.

Reuse the identity form for onboarding and profile editing. It will prefill fields from `Api.userAktif`, submit profile changes to `POST /users/update.php`, and use the already installed `image_picker` to select an optional photo. The profile screen will render the live user data and server photo, provide an edit action, and confirm account deletion. Logout will clear local token/session data and return to Login.

The current backend has no token-revocation endpoint. Add `POST /users/logout.php`, authenticated with the current Bearer token, to delete only that token hash. The Flutter client must clear the local token even if the network request fails, while surfacing any server failure appropriately.

## Data and Error Handling

- Keep the existing API response vocabulary (`sukses`, `pesan`, `data`) and show the server's safe `pesan` on form errors.
- Disable submit actions while requests are pending; show progress and clear connection/server errors without losing form entries.
- On HTTP 401 from a protected request, clear local session state and send the user to Login.
- Store only the opaque token in secure storage. Never store passwords or token hashes in Flutter.
- Profile/photo update sends JSON for text-only changes and `multipart/form-data` with `foto` for photo changes.
- Account deletion requires a confirmation step; on success, clear session and return to Login.

## Scope

Included: API URL configuration, API/session service, secure token restore, register/login, profile completion/edit/read/photo, logout revocation, account deletion, and focused PHP/Dart syntax or analyzer checks.

Excluded: redesigning screens, password reset, Google sign-in, role-based admin UI, and broad changes to item/request APIs.

## Verification

Inspect the running MySQL table definition, verify PHP syntax for the new logout endpoint, run Flutter analysis on the touched Dart files, and exercise the auth/profile flows against the local Laragon API when available. Do not import the destructive full SQL reset file; the token table is already present in `sapa_db`.
