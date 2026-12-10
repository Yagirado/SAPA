# Users Auth and Profile API Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use `superpowers:subagent-driven-development` (recommended) or `superpowers:executing-plans` to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add PHP/PDO endpoints for registration, login, authenticated profile read/update/photo upload, and account deletion.

**Architecture:** Keep the current PHP endpoint style and JSON envelope. Add opaque Bearer-token authentication backed by hashed tokens in MySQL, centralize token/profile/photo helpers under `backend/sapa_api/users/`, and keep each endpoint responsible for one operation. Document the contract for Flutter without connecting Flutter widgets in this backend scope.

**Tech Stack:** PHP, PDO, MySQL/MariaDB, Flutter HTTP contract.

---

## Files and Responsibilities

- Modify `backend/sapa_db.sql`: add/drop the `auth_tokens` table for repeatable fresh database imports.
- Create `backend/migrations/001_create_auth_tokens.sql`: add `auth_tokens` safely to existing installs without dropping application tables or data.
- Create `backend/sapa_api/users/auth.php`: JSON response, Bearer token extraction, token lookup/creation, profile serialization, and avatar upload helpers.
- Create `backend/sapa_api/users/register.php`: validate and insert a new user with a password hash.
- Create `backend/sapa_api/users/login.php`: verify modern hashes and migrate matching legacy seed passwords, then create a token.
- Create `backend/sapa_api/users/me.php`: return the profile for the validated token holder.
- Create `backend/sapa_api/users/update.php`: update only allowed profile fields and optional avatar.
- Create `backend/sapa_api/users/delete.php`: delete the authenticated user and dependent rows through existing cascades.
- Create `backend/sapa_api/README.md`: describe fields, headers, status codes, and JSON examples for Flutter.

The implementation will not modify the existing Flutter screens, `Api.userAktif`, item/request endpoints, or unrelated generated Flutter files.

### Task 1: Add token storage to the schema

**Files:**
- Modify: `backend/sapa_db.sql`
- Create: `backend/migrations/001_create_auth_tokens.sql`

- [ ] Add `DROP TABLE IF EXISTS auth_tokens` before dropping `users` in the import reset section.
- [ ] Add this table after `users` and before tables that reference users:

```sql
CREATE TABLE `auth_tokens` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` INT(11) NOT NULL,
  `token_hash` CHAR(64) NOT NULL,
  `expires_at` DATETIME NOT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unik_auth_token_hash` (`token_hash`),
  KEY `idx_auth_tokens_user_expiry` (`user_id`, `expires_at`),
  CONSTRAINT `fk_auth_tokens_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

- [ ] Keep the table empty in the SQL seed data; token values must only be issued at runtime.
- [ ] Add the same table definition to `backend/migrations/001_create_auth_tokens.sql` using `CREATE TABLE IF NOT EXISTS` and `USE sapa_db;`; do not drop or modify existing application tables or data in this migration.
- [ ] For existing installs, run the additive migration. The full `backend/sapa_db.sql` import drops and recreates application tables and is for fresh imports only.

### Task 2: Create shared auth and photo helpers

**Files:**
- Create: `backend/sapa_api/users/auth.php`

- [ ] Require `../db.php` once, then define these functions guarded with `function_exists` if needed to prevent duplicate inclusion:
  - `userJsonResponse(int $status, array $body): void`: set HTTP status, JSON content type is already set by `db.php`, encode with `JSON_UNESCAPED_UNICODE`, then exit. Use `void` for PHP-version compatibility; the function must terminate via `exit`.
  - `userProfileData(array $user): array`: return `id`, `nama`, `email`, `no_wa`, `nim`, `kampus`, `fakultas`, `prodi`, `angkatan`, `area_kos`, `foto`, `role`, `created_at`; never include `password`.
  - `createUserToken(PDO $db, int $userId): string`: generate `bin2hex(random_bytes(32))`, store `hash('sha256', $rawToken)` and `DATE_ADD(NOW(), INTERVAL 30 DAY)`, return the raw token.
  - `requireAuthenticatedUser(PDO $db): array`: read the Bearer value from `getallheaders()` and `$_SERVER['HTTP_AUTHORIZATION']` fallback, hash it, join `auth_tokens` to `users`, require `expires_at > NOW()`, return the user row or JSON 401.
  - `uploadUserPhoto(string $field = 'foto'): ?string`: accept only successful uploads <= 3 * 1024 * 1024 bytes whose detected MIME is `image/jpeg`, `image/png`, or `image/webp`; map MIME to extension, create `images/` if absent, save with a random server filename, and return the basename. Return JSON 400 for invalid supplied files.
  - `deleteUserPhoto(string $filename): void`: unlink only a basename in the API images directory and skip the default `fahri.png`.
- [ ] Responses use the existing envelope: `{"sukses": bool, "pesan": string, "data": ...}`. Do not return exception messages, password hashes, or stored token hashes.
- [ ] On database errors, log details with `error_log()` and return a generic HTTP 500 JSON response.

### Task 3: Implement registration and login

**Files:**
- Create: `backend/sapa_api/users/register.php`
- Create: `backend/sapa_api/users/login.php`
- Use: `backend/sapa_api/users/auth.php`

- [ ] `register.php` accepts POST `nama`, `email`, `no_wa`, and `password` as either JSON or form fields; trim text fields, lowercase email, validate a nonempty name, `FILTER_VALIDATE_EMAIL`, a nonempty WhatsApp number, and password length >= 8 characters and <= 72 bytes.
- [ ] Check email uniqueness before insertion and catch MySQL duplicate key error `23000` as HTTP 409. Insert with `password_hash($password, PASSWORD_DEFAULT)`, leaving schema defaults for other columns; respond HTTP 201 with `sukses`, `pesan`, and the inserted `id`.
- [ ] Reject non-POST requests with HTTP 405 and `Allow: POST`.
- [ ] `login.php` accepts POST `email` and `password` as either JSON or form fields, lowercases/trims email, selects one user by email, and responds HTTP 401 with the same generic message when email or password is wrong.
- [ ] Reject passwords over 72 bytes with the same generic HTTP 401 response used for invalid credentials. Verify hashes with `password_verify`. If verification fails and `password_get_info($storedPassword)['algo']` is null, compare the legacy seed plaintext using `hash_equals`; on match, replace it with `password_hash` using a byte-exact `UPDATE ... WHERE id = ? AND BINARY password = BINARY ?` compare-and-set so a concurrently changed password is not overwritten. If that compare-and-set affects zero rows, re-read the user and authenticate only if the supplied password matches the current hash or exact legacy plaintext; otherwise return the generic HTTP 401 response.
- [ ] On success, call `createUserToken`; respond HTTP 200 with `data.token` and `data.user` from `userProfileData`.
- [ ] Reject non-POST requests with HTTP 405.

### Task 4: Implement profile read and update

**Files:**
- Create: `backend/sapa_api/users/me.php`
- Create: `backend/sapa_api/users/update.php`
- Use: `backend/sapa_api/users/auth.php`

- [ ] `me.php` accepts GET only, validates the Bearer token with `requireAuthenticatedUser`, and returns `data.user` from `userProfileData`.
- [ ] `update.php` accepts POST only, validates the Bearer token, and accepts JSON or form fields when no photo is uploaded; when uploading a photo, use `multipart/form-data` with file field `foto` (profile fields may accompany it). Use an explicit map for allowed fields: `nama`, `email`, `no_wa`, `nim`, `kampus`, `fakultas`, `prodi`, `angkatan`, `area_kos`. Ignore fields outside that map, including `id`, `role`, and `password`.
- [ ] Allow partial profile updates; trim string fields and reject an empty `nama` or invalid `email` when those fields are provided. If there are no allowed fields and no photo, return HTTP 400.
- [ ] Check an updated email against other users and return HTTP 409 for a duplicate. Also map a duplicate-key PDO exception to HTTP 409 to cover races.
- [ ] Call `uploadUserPhoto('foto')` only when a photo was sent. Update all accepted fields and `foto` in one prepared statement. If the database update fails, remove the newly uploaded file before returning the error.
- [ ] After a successful update, remove the previous custom photo if it was replaced; never delete the default photo. Select and return the fresh profile row as `data.user`.

### Task 5: Implement account deletion

**Files:**
- Create: `backend/sapa_api/users/delete.php`
- Use: `backend/sapa_api/users/auth.php`

- [ ] Accept POST only, validate the Bearer token, and retain the authenticated user's current `foto` filename.
- [ ] Delete exactly `users.id` for the authenticated user with a prepared statement. The database cascades to `auth_tokens`, `barang`, and `permintaan`.
- [ ] If no row is deleted, return HTTP 404. On success, remove the user's custom photo, then return HTTP 200 with `sukses: true` and a message that the account was deleted.
- [ ] Never accept a user ID from request data for this operation.

### Task 6: Document the API contract

**Files:**
- Create: `backend/sapa_api/README.md`

- [ ] Document the direct Laragon URLs for this checkout (`http://10.0.2.2/sapa/backend/sapa_api` and `http://localhost/sapa/backend/sapa_api`) and explain that the existing Flutter `/sapa_api` paths require a web-server alias or configuration change.
- [ ] Document that registration and login accept JSON or form fields, and profile update accepts JSON or form fields without a photo; photo uploads use `multipart/form-data` with file field `foto`. Also document registration fields, login fields, the `Authorization: Bearer <token>` header, allowed profile fields, 3 MB photo limit, and 30-day token lifetime.
- [ ] Include representative request and response JSON for registration, login, profile GET, profile update, and account delete. Show that login returns the raw token once and that profile data never contains a password.
- [ ] Document HTTP 400, 401, 405, 409, and 500 behavior and note that account deletion cascades through the existing foreign keys.
- [ ] State that Flutter widget wiring/token persistence is not included in this backend scope.

## Plan Self-Review

- **Spec coverage:** registration and unique email are Task 3; Bearer tokens and expiry are Tasks 1–3; profile read/update and photo constraints are Task 4; account deletion and cascades are Task 5; response vocabulary and Flutter request/response examples are Tasks 2 and 6; error handling appears in Tasks 2–5; endpoint methods and allowed profile fields are Tasks 3–5.
- **Placeholder scan:** no TBD/TODO steps or unspecified validation tasks remain.
- **Consistency:** helper names and paths are reused consistently. Profile update and delete always derive the user ID from the token. Token creation and validation both use SHA-256 hashes.
- **Scope note:** no tests are added or run by this plan; implementation follows the user's request for backend work and the developer instruction not to add/run tests unless requested.
