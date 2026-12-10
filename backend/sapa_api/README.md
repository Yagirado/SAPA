# SAPA Users API

The users endpoints live under `/users/`. In this checkout, the API directory is `backend/sapa_api` inside the Laragon project `sapa`. When serving from Laragon's `www` root, use these direct URLs:

| Client | Direct base URL |
| --- | --- |
| Android emulator | `http://10.0.2.2/sapa/backend/sapa_api` |
| Local browser or desktop | `http://localhost/sapa/backend/sapa_api` |

Append an endpoint path such as `/users/login.php` to the base URL. Flutter uses these direct URLs by default; a custom `SAPA_API_BASE_URL` can override them.

Flutter now defaults to the direct URLs above. Override the API root for a physical device, custom Laragon alias, or another environment with:

```sh
flutter run --dart-define=SAPA_API_BASE_URL=http://192.168.1.10/sapa/backend/sapa_api
```

The Android debug manifest permits cleartext HTTP for local development. Use HTTPS for non-local deployments.

Endpoint responses use this JSON envelope:

```json
{
  "sukses": true,
  "pesan": "...",
  "data": {}
}
```

Registration and login accept `application/json` or form fields. Profile updates accept JSON or form fields; use `multipart/form-data` when uploading a photo. The JSON fallback is used when PHP has no parsed form fields.

## Database setup

- For a fresh or intentionally reset installation, import `backend/sapa_db.sql`. This script drops and recreates the application tables and loads seed data, so it will replace existing application data.
- For an existing database whose data must be preserved, do not reimport `backend/sapa_db.sql`. Run `backend/migrations/001_create_auth_tokens.sql` through phpMyAdmin's Import tab or an equivalent SQL client. This migration is additive and uses `CREATE TABLE IF NOT EXISTS` to add the token table without resetting application tables or seed data.

## Endpoints

### Register - `POST /users/register.php`

Required fields:

| Field | Rules |
| --- | --- |
| `nama` | Required, trimmed, up to 100 characters |
| `email` | Required, valid email, trimmed/lowercased, up to 100 characters, unique |
| `no_wa` | Required, trimmed, up to 25 characters |
| `password` | Required, at least 8 characters and at most 72 bytes |

Registration creates the account but does not issue a token. Log in to receive one.

Request:

```http
POST /users/register.php
Content-Type: application/json
```

```json
{
  "nama": "Ayu Putri",
  "email": "ayu@example.com",
  "no_wa": "081234567890",
  "password": "contoh-password"
}
```

Response (`201 Created`):

```json
{
  "sukses": true,
  "pesan": "Pendaftaran berhasil",
  "data": { "id": 42 }
}
```

### Login - `POST /users/login.php`

Required fields are `email` and `password`. Email is trimmed and lowercased. Passwords over 72 bytes are rejected with the same generic response as invalid credentials.

Request:

```http
POST /users/login.php
Content-Type: application/json
```

```json
{
  "email": "ayu@example.com",
  "password": "contoh-password"
}
```

Response (`200 OK`):

```json
{
  "sukses": true,
  "pesan": "Login berhasil",
  "data": {
    "token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
    "user": {
      "id": 42,
      "nama": "Ayu Putri",
      "email": "ayu@example.com",
      "no_wa": "081234567890",
      "nim": null,
      "kampus": "UNSIKA",
      "fakultas": null,
      "prodi": null,
      "angkatan": null,
      "area_kos": null,
      "foto": "fahri.png",
      "role": "mahasiswa",
      "created_at": "2026-12-04 12:00:00"
    }
  }
}
```

The token above is an illustrative 64-character hexadecimal value, not a usable credential. The raw token is returned only by login; the server stores its SHA-256 hash. Tokens expire 30 days after issuance. Do not expect the raw token in profile responses.

### Get current profile - `GET /users/me.php`

Send the bearer token in the `Authorization` header. There is no request body.

```http
GET /users/me.php
Authorization: Bearer <token>
```

Response (`200 OK`):

```json
{
  "sukses": true,
  "pesan": "Profil berhasil diambil",
  "data": {
    "user": {
      "id": 42,
      "nama": "Ayu Putri",
      "email": "ayu@example.com",
      "no_wa": "081234567890",
      "nim": null,
      "kampus": "UNSIKA",
      "fakultas": null,
      "prodi": null,
      "angkatan": null,
      "area_kos": null,
      "foto": "fahri.png",
      "role": "mahasiswa",
      "created_at": "2026-12-04 12:00:00"
    }
  }
}
```

The sanitized profile contains `id`, `nama`, `email`, `no_wa`, `nim`, `kampus`, `fakultas`, `prodi`, `angkatan`, `area_kos`, `foto`, `role`, and `created_at`. It never contains the password or password hash.

### Update current profile - `POST /users/update.php`

Send a bearer token. Updates are partial. The only accepted profile fields are `nama`, `email`, `no_wa`, `nim`, `kampus`, `fakultas`, `prodi`, `angkatan`, and `area_kos`. Other fields (including `id`, `role`, and `password`) are ignored. A provided name must not be empty; a provided email must be valid and unique. Empty values for other profile fields are saved as `null`.

| Field | Maximum length |
| --- | ---: |
| `nama` | 100 characters |
| `email` | 100 characters |
| `no_wa` | 25 characters |
| `nim` | 30 characters |
| `kampus` | 120 characters |
| `fakultas` | 100 characters |
| `prodi` | 100 characters |
| `angkatan` | 10 characters |
| `area_kos` | 150 characters |

JSON request (text fields only):

```http
POST /users/update.php
Authorization: Bearer <token>
Content-Type: application/json
```

```json
{
  "nama": "Ayu Putri",
  "kampus": "UNSIKA",
  "area_kos": "Adiarsa Barat"
}
```

Photo requests must use `multipart/form-data` with the file field named `foto`; it can be sent with profile fields in the same request. The maximum photo size is 3 MiB (3,145,728 bytes). Only detected JPG/JPEG (`image/jpeg`), PNG (`image/png`), and WebP (`image/webp`) images are accepted. The server chooses the stored filename; the response contains it in `user.foto`.

Response (`200 OK`, abbreviated):

```json
{
  "sukses": true,
  "pesan": "Profil berhasil diperbarui",
  "data": {
    "user": {
      "id": 42,
      "nama": "Ayu Putri",
      "email": "ayu@example.com",
      "no_wa": "081234567890",
      "nim": null,
      "kampus": "UNSIKA",
      "fakultas": null,
      "prodi": null,
      "angkatan": null,
      "area_kos": "Adiarsa Barat",
      "foto": "fahri.png",
      "role": "mahasiswa",
      "created_at": "2026-12-04 12:00:00"
    }
  }
}
```

### Delete current account - `POST /users/delete.php`

Send a bearer token; the request has no body and never takes a user ID.

```http
POST /users/delete.php
Authorization: Bearer <token>
```

Response (`200 OK`):

```json
{
  "sukses": true,
  "pesan": "Akun berhasil dihapus",
  "data": null
}
```

Deleting a user cascades through the existing foreign keys to their `auth_tokens`, `barang`, and `permintaan` rows. A custom profile photo is also removed; the shared default photo is retained.

### Logout - `POST /users/logout.php`

Send the current bearer token. The server revokes only that token; other sessions for the same account remain active.

```http
POST /users/logout.php
Authorization: Bearer <token>
```

Response (`200 OK`):

```json
{
  "sukses": true,
  "pesan": "Logout berhasil",
  "data": null
}
```

## Authentication and errors

For `me`, `update`, `delete`, and `logout`, send:

```http
Authorization: Bearer <token>
```

The token is an opaque 64-character hexadecimal value. A missing, malformed, unknown, or expired token returns `401 Unauthorized`. A token is valid for 30 days from login. Keep it on the client as needed for authenticated calls; token persistence and Flutter widget wiring are outside this backend scope.

Errors use the same envelope with `sukses: false` and `data: null`.

| Status | Behavior |
| --- | --- |
| `400 Bad Request` | Invalid or missing registration data, invalid photo, invalid provided profile field, or update with no supported fields/photo. |
| `401 Unauthorized` | Incorrect login credentials or missing/invalid/expired bearer token. |
| `405 Method Not Allowed` | Wrong HTTP method for the endpoint; the response includes the allowed method in the `Allow` header. |
| `409 Conflict` | Registration email already exists or the requested profile email is already used. |
| `500 Internal Server Error` | Unexpected server/database failure; details are logged server-side and not returned to the client. |

Account deletion can additionally return `404 Not Found` if the authenticated user row no longer exists.


