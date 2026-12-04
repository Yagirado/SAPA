# Flutter Auth and Profile Integration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Connect SAPA's existing Flutter auth and profile screens to the PHP users API, persist sessions securely, and support profile photos, logout, and account deletion.

**Architecture:** Put HTTP and secure token handling in focused service classes. Keep widgets responsible for form state and navigation, restore the saved session before showing the app, and reuse the identity form for onboarding and profile edits. Add a small authenticated backend logout route so user logout revokes the current token.

**Tech Stack:** Flutter/Dart, `http`, `image_picker`, `flutter_secure_storage`, PHP/PDO, MySQL/MariaDB.

---

## Files and Responsibilities

- Modify: `android/app/src/debug/AndroidManifest.xml`: permit cleartext HTTP only in Android debug builds for the local Laragon API.

- Modify `pubspec.yaml` and `pubspec.lock`: add `flutter_secure_storage` for the Bearer token.
- Modify `lib/api.dart`: configure the real backend path with a `SAPA_API_BASE_URL` override; retain active-user accessors and image URL helper.
- Create `lib/services/sapa_api_service.dart`: JSON/multipart requests, response decoding, and API error type.
- Create `lib/services/session_service.dart`: token save/read/delete, restore `/users/me.php`, and session clearing.
- Modify `lib/main.dart`: initialize Flutter bindings and choose Login or Bottom after session restore.
- Modify `lib/login/login.dart`: controllers, login API call, busy/error states, and post-login routing.
- Modify `lib/login/regist.dart`: call registration, then login, and continue into profile completion.
- Modify `lib/login/identity.dart`: support onboarding and edit mode, prefill user fields, choose/upload an optional photo, and submit the authenticated profile update.
- Modify `lib/profile/profilesaya.dart`: render the authenticated profile/photo, open edit mode, revoke session on logout, and confirm/delete the account.
- Create `backend/sapa_api/users/logout.php`: revoke only the current Bearer token.
- Modify `backend/sapa_api/users/auth.php`: expose one shared validated Bearer token helper for auth and logout.
- Modify `backend/sapa_api/README.md`: document logout and Flutter base URL configuration.

## Task 1: Add authenticated token revocation

**Files:**
- Modify: `backend/sapa_api/users/auth.php`
- Create: `backend/sapa_api/users/logout.php`
- Modify: `backend/sapa_api/README.md`

- [x] Add `currentUserBearerToken(): string` to `auth.php`. Move the existing header lookup and `Bearer <64 lowercase hex>` validation into it; malformed/missing tokens return the existing JSON 401 envelope. Change `requireAuthenticatedUser(PDO $db)` to call it and query using `hash('sha256', $token)`.
- [x] Create `logout.php`: accept POST only, call `currentUserBearerToken()`, delete `auth_tokens` by `token_hash = hash('sha256', $token)`, and return the standard success envelope. Log database exceptions and return generic HTTP 500 JSON.
- [x] Add `POST /users/logout.php` to the API README with its required Authorization header and 200/401/405/500 responses.
- [x] Check PHP syntax for `auth.php` and `logout.php` with `php -l`.

## Task 2: Add configurable API and session services

**Files:**
- Modify: `pubspec.yaml`
- Modify: `pubspec.lock`
- Modify: `lib/api.dart`
- Create: `lib/services/sapa_api_service.dart`
- Create: `lib/services/session_service.dart`

- [x] Add `flutter_secure_storage: ^11.2.0` and resolve dependencies. The project SDK constraint is Dart `^3.13.3`; the package supports Dart 3.8 and newer.
- [x] Add the configured API base URL: if `String.fromEnvironment('SAPA_API_BASE_URL')` is nonempty, use it; otherwise use `http://10.0.2.2/sapa/backend/sapa_api` on Android emulator and `http://localhost/sapa/backend/sapa_api` elsewhere. Keep the URLs overridable for devices or custom Laragon aliases.
- [x] Add `android:usesCleartextTraffic="true"` to the debug manifest application so the emulator can call the local HTTP server during development; do not enable cleartext for release builds.
- [x] Implement `ApiException(statusCode, message)` and `SapaApiService` methods:
  - `register({required nama, required email, required noWa, required password})` → `POST users/register.php` JSON.
  - `login({required email, required password})` → `POST users/login.php` JSON; parse and return `{token, user}`.
  - `me(token)` → `GET users/me.php` with `Authorization: Bearer ...`.
  - `updateProfile(token, fields, {XFile? foto})` → JSON POST when no photo, multipart POST with `foto` otherwise.
  - `logout(token)` and `deleteAccount(token)` → authenticated POST.
- [x] Require a 2xx HTTP status and `sukses == true`; convert API envelope failures to `ApiException`, and convert timeout/socket failures to a user-safe connection message. Never include passwords or tokens in exceptions/logs.
- [x] Implement `SessionService` with `FlutterSecureStorage`: write token after login, read token at launch, fetch fresh profile through `/me`, set `Api.userAktif`, and clear both the token and active user on logout, deletion, or invalid/expired token.
- [x] Ensure photo multipart reads bytes from `XFile` so it works without assuming a filesystem path; use the picked file name and field name `foto`.

## Task 3: Connect startup, registration, and login

**Files:**
- Modify: `lib/main.dart`
- Modify: `lib/login/login.dart`
- Modify: `lib/login/regist.dart`
- Use: `lib/services/sapa_api_service.dart`
- Use: `lib/services/session_service.dart`

- [x] In `main`, call `WidgetsFlutterBinding.ensureInitialized()`, restore the session before `runApp`, and pass an initial authenticated state to the root widget. A failed/expired restore starts at Login.
- [x] Add email/password controllers and disposal to Login. On submit, validate nonempty inputs, disable the button while pending, call login, persist token and profile, and replace the navigation stack with `Identity` if required identity fields are incomplete or `Bottom` otherwise.
- [x] On login error, keep typed fields and show the API-safe error message; always re-enable controls while the widget remains mounted.
- [x] Change registration submit to call `register`, then `login` with the same email/password because registration does not return a token. Store the session and route to `Identity`. If registration succeeds but the follow-up login fails, return the user to Login with a message that registration completed and login can be retried.
- [x] Preserve the existing terms checkbox, form validators, and visual structure. Dispose all controllers and guard state/navigation calls with `mounted` after awaits.

## Task 4: Connect identity completion and profile editing/photo

**Files:**
- Modify: `lib/login/identity.dart`
- Use: `lib/api.dart`
- Use: `lib/services/sapa_api_service.dart`

- [x] Add an edit-mode constructor argument. In `initState`, prefill name, campus, faculty, program, NIM, class year, and kos area from `Api.userAktif`; use onboarding mode after new registration and edit mode from the profile page.
- [x] Replace the decorative camera icon with an image-picker action. Display a local preview when a photo is selected and the current server photo when editing; use `image_picker` already declared in `pubspec.yaml`.
- [x] On submit, send the supported profile fields to `/users/update.php`, optionally with the picked `foto`. Replace `Api.userAktif` with the returned profile and route onboarding to Bottom; in edit mode return to the profile page with the updated profile.
- [x] Show pending, API error, and success states without changing the existing overall layout. Keep photo optional and do not send an empty multipart field when no new photo was selected.

## Task 5: Connect profile, logout, and account deletion

**Files:**
- Modify: `lib/profile/profilesaya.dart`
- Use: `lib/api.dart`
- Use: `lib/login/identity.dart`
- Use: `lib/services/session_service.dart`
- Use: `lib/services/sapa_api_service.dart`

- [x] Replace hard-coded profile values with `Api.userAktif` data: name, program/year, NIM, email, and photo. Render the photo using `gambarServer` with the existing local asset fallback.
- [x] Add an edit action that opens `Identity(editMode: true)`.
- [x] Change logout to call `/users/logout.php`; clear local session in a `finally` path and reset navigation to Login even if the network is unavailable.
- [x] Add an account-delete action with a confirmation dialog. On success call `/users/delete.php`, clear local session, and reset navigation to Login. On failure retain the session and show the server-safe error.

## Task 6: Static verification and documentation

**Files:**
- Review: all changed Dart and PHP files
- Modify: `backend/sapa_api/README.md`

- [x] Run `flutter analyze` and resolve issues in changed Dart files.
- [x] Run `php -l` for `backend/sapa_api/users/auth.php` and `backend/sapa_api/users/logout.php`.
- [x] Confirm README contains the logout contract and the direct Laragon URLs plus the `SAPA_API_BASE_URL` override example.
- [x] Do not import `backend/sapa_db.sql`; the local `sapa_db.auth_tokens` table has been inspected and already matches the expected schema.

## Plan Self-Review

- **Spec coverage:** all spec requirements map to Tasks 1–6: URL configuration and secure storage (Task 2), restore/register/login (Task 3), profile read/edit/photo (Task 4), logout revocation (Tasks 1 and 5), account deletion (Task 5), and error handling/documentation/static checks (Tasks 1, 2, and 6).
- **Placeholder scan:** no TBD/TODO requirements remain; each service method, endpoint, screen, and route outcome is named.
- **Type consistency:** `SapaApiService.login` returns token and profile, `SessionService` owns persistence/restoration, `Api.userAktif` remains the active profile map, and both identity/profile widgets consume that shared map.
- **Scope note:** no automated test suite will be added or run; static analysis and PHP syntax checks are the planned verification.
