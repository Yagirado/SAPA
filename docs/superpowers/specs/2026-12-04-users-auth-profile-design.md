# Users Auth and Profile API Design

## Goal

Add backend authentication and self-service profile endpoints for the SAPA Flutter application using its existing PHP, PDO, and MySQL/MariaDB stack.

## Scope

- Register a user with name, email, WhatsApp number, and password.
- Log in with email and password.
- Read the authenticated user's profile.
- Update profile fields and optionally upload a profile photo.
- Delete the authenticated user's account.
- Document request and response formats for the Flutter client.

The API will not expose a public user directory or allow profile requests to target another user's ID. The profile endpoint will not allow callers to set their own role. Password reset, email verification, Google sign-in, and broader authorization features are out of scope.

## Authentication and Data Flow

Use opaque, cryptographically random Bearer tokens. Store only a SHA-256 hash of each token in an `auth_tokens` table, associated with `users.id` and an expiry timestamp. The raw token is returned at login and sent as `Authorization: Bearer <token>` on protected requests. Registration creates an account but does not create an authenticated session; the client follows registration with login.

Add a shared helper for extracting and validating Bearer tokens. Expired or invalid tokens return HTTP 401. A successful login creates a token with a fixed expiry; deleting the user removes associated tokens through a foreign key cascade. Logout and token refresh are not part of this initial scope.

## Endpoints

All endpoints return JSON using the existing `sukses`, `pesan`, and `data` response vocabulary. Registration and login accept either JSON request bodies or form fields. Profile updates accept JSON or form fields when no photo is uploaded; photo uploads use `multipart/form-data` with the file field `foto` and may include profile fields in the same request.

| Endpoint | Method | Access | Purpose |
| --- | --- | --- | --- |
| `users/register.php` | POST | Public | Create an account |
| `users/login.php` | POST | Public | Verify credentials and return a Bearer token plus profile |
| `users/me.php` | GET | Bearer token | Return the caller's profile |
| `users/update.php` | POST | Bearer token | Update caller's profile and optional photo |
| `users/delete.php` | POST | Bearer token | Delete caller's account |

Registration requires a valid name, email, WhatsApp number, and password of at least eight characters and no more than 72 bytes. Login also rejects passwords longer than 72 bytes using the same generic HTTP 401 response used for invalid credentials. Duplicate email returns HTTP 409. Passwords are stored using PHP `password_hash`; login checks new hashes with `password_verify`. For existing seed accounts that contain plaintext passwords, a successful login verifies the legacy value and replaces it with a hash using a byte-exact compare-and-set update. If another request changes the stored password before migration completes, login rereads the current value and authenticates only if the supplied password matches that current hash or exact legacy plaintext.

Profile fields that may be updated are `nama`, `email`, `no_wa`, `nim`, `kampus`, `fakultas`, `prodi`, `angkatan`, and `area_kos`. Email remains unique. Role, password changes, and account IDs are not writable through this profile endpoint.

Photo upload accepts JPG/JPEG, PNG, and WebP up to 3 MB, validates the actual MIME type, and generates a server-side filename. Omitting a photo keeps the current photo. Responses expose a relative photo filename consistent with `Api.urlGambar`.

Deleting the authenticated account deletes the matching user row. Existing database cascade behavior removes their barang, permintaan, and auth tokens. The endpoint returns success only when the caller's account row was deleted.

## Validation and Error Handling

- Use prepared PDO statements for every query.
- Validate required values, email format, password length, positive IDs where applicable, and duplicate email.
- Never include password hashes, raw tokens, or database exception details in API responses.
- Return JSON errors with suitable HTTP statuses: 400 for invalid input, 401 for invalid credentials or token, 409 for duplicate email, and 500 for unexpected server failures.
- Keep CORS preflight behavior and allow the `Authorization` header. Protected endpoints use POST/GET, consistent with the current shared CORS configuration.
- Validate image size and MIME before moving the uploaded file. If a database update fails after upload, remove the newly uploaded file.

## Database Changes

Add `auth_tokens` to `backend/sapa_db.sql` with a primary key, user foreign key (`ON DELETE CASCADE`), unique token hash, expiry timestamp, and creation timestamp. Include the table in safe import/reset order. Add the equivalent additive migration at `backend/migrations/001_create_auth_tokens.sql` for existing installs. Existing installs must run this migration; importing the full `backend/sapa_db.sql` resets application tables and is for fresh imports only. Existing `users` columns are sufficient.

## Flutter Contract

The API contract will specify JSON and form request examples for register and login, JSON/form profile updates, and multipart photo upload, alongside JSON responses for register, login, profile read/update, and account deletion. The login response includes the raw token once and a profile object without password data. Flutter stores the token for the active session and sends it in the authorization header on protected calls. Connecting widgets and adding token persistence are outside this backend implementation scope.

## Verification

Manually verify the endpoint contract using local HTTP requests and the imported schema: successful and duplicate registration; correct and incorrect login; profile read with valid, missing, and expired token; profile update with and without a photo; duplicate email update; invalid photo rejection; account deletion and cascade behavior. Check PHP syntax on all changed PHP files. Do not add a test suite as part of this scope.
