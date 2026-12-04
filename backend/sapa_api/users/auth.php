<?php

require_once __DIR__ . '/../db.php';

if (!function_exists('userJsonResponse')) {
    function userJsonResponse(int $status, array $body): void
    {
        http_response_code($status);
        echo json_encode($body, JSON_UNESCAPED_UNICODE);
        exit;
    }
}

if (!function_exists('userProfileData')) {
    function userProfileData(array $user): array
    {
        $fields = [
            'id',
            'nama',
            'email',
            'no_wa',
            'nim',
            'kampus',
            'fakultas',
            'prodi',
            'angkatan',
            'area_kos',
            'foto',
            'role',
            'created_at',
        ];

        $profile = [];
        foreach ($fields as $field) {
            $profile[$field] = $user[$field] ?? null;
        }

        return $profile;
    }
}

if (!function_exists('createUserToken')) {
    function createUserToken(PDO $db, int $userId): string
    {
        try {
            $rawToken = bin2hex(random_bytes(32));
        } catch (Throwable $e) {
            error_log('Failed to generate user token: ' . $e->getMessage());
            userJsonResponse(500, [
                'sukses' => false,
                'pesan' => 'Terjadi kesalahan pada server',
                'data' => null,
            ]);
        }

        try {
            $stmt = $db->prepare(
                'INSERT INTO auth_tokens (user_id, token_hash, expires_at) '
                . 'VALUES (?, ?, DATE_ADD(NOW(), INTERVAL 30 DAY))'
            );
            $stmt->execute([$userId, hash('sha256', $rawToken)]);
        } catch (PDOException $e) {
            error_log('Failed to create user token: ' . $e->getMessage());
            userJsonResponse(500, [
                'sukses' => false,
                'pesan' => 'Terjadi kesalahan pada server',
                'data' => null,
            ]);
        }

        return $rawToken;
    }
}

if (!function_exists('currentUserBearerToken')) {
    function currentUserBearerToken(): string
    {
        $authorization = '';
        if (function_exists('getallheaders')) {
            $headers = getallheaders();
            if (is_array($headers)) {
                foreach ($headers as $name => $value) {
                    if (strtolower((string) $name) === 'authorization') {
                        $authorization = is_string($value) ? $value : '';
                        break;
                    }
                }
            }
        }

        if ($authorization === '') {
            $authorization = (string) ($_SERVER['HTTP_AUTHORIZATION'] ?? '');
        }

        if (!preg_match('/^Bearer\s+([a-f0-9]{64})$/', trim($authorization), $matches)) {
            userJsonResponse(401, [
                'sukses' => false,
                'pesan' => 'Token tidak valid atau telah kedaluwarsa',
                'data' => null,
            ]);
        }

        return $matches[1];
    }
}

if (!function_exists('requireAuthenticatedUser')) {
    function requireAuthenticatedUser(PDO $db): array
    {
        $tokenHash = hash('sha256', currentUserBearerToken());
        try {
            $stmt = $db->prepare(
                'SELECT users.* FROM auth_tokens '
                . 'INNER JOIN users ON users.id = auth_tokens.user_id '
                . 'WHERE auth_tokens.token_hash = ? AND auth_tokens.expires_at > NOW() '
                . 'LIMIT 1'
            );
            $stmt->execute([$tokenHash]);
            $user = $stmt->fetch(PDO::FETCH_ASSOC);
        } catch (PDOException $e) {
            error_log('Failed to authenticate user token: ' . $e->getMessage());
            userJsonResponse(500, [
                'sukses' => false,
                'pesan' => 'Terjadi kesalahan pada server',
                'data' => null,
            ]);
        }

        if (!$user) {
            userJsonResponse(401, [
                'sukses' => false,
                'pesan' => 'Token tidak valid atau telah kedaluwarsa',
                'data' => null,
            ]);
        }

        return $user;
    }
}

if (!function_exists('uploadUserPhoto')) {
    function uploadUserPhoto(string $field = 'foto'): ?string
    {
        if (!isset($_FILES[$field])) {
            return null;
        }

        $invalidUpload = static function (): void {
            userJsonResponse(400, [
                'sukses' => false,
                'pesan' => 'File foto tidak valid',
                'data' => null,
            ]);
        };

        $file = $_FILES[$field];
        if (!is_array($file)) {
            $invalidUpload();
        }

        $uploadError = $file['error'] ?? null;
        if (!is_int($uploadError) && !(is_string($uploadError) && ctype_digit($uploadError))) {
            $invalidUpload();
        }
        $uploadError = (int) $uploadError;
        if ($uploadError === UPLOAD_ERR_NO_FILE) {
            return null;
        }
        if ($uploadError !== UPLOAD_ERR_OK) {
            $invalidUpload();
        }

        $maxBytes = 3 * 1024 * 1024;
        $tmpName = $file['tmp_name'] ?? null;
        if (!is_string($tmpName)) {
            $invalidUpload();
        }

        if (!is_array($file) || $tmpName === '' || !is_file($tmpName)) {
            $invalidUpload();
        }

        $fileSize = filesize($tmpName);
        if ($fileSize === false || $fileSize > $maxBytes) {
            $invalidUpload();
        }

        if (!function_exists('finfo_open')) {
            error_log('Fileinfo extension is unavailable while validating user photo');
            userJsonResponse(500, [
                'sukses' => false,
                'pesan' => 'Terjadi kesalahan pada server',
                'data' => null,
            ]);
        }

        $finfo = finfo_open(FILEINFO_MIME_TYPE);
        $mime = $finfo ? finfo_file($finfo, $tmpName) : false;
        if ($finfo) {
            finfo_close($finfo);
        }

        $extensions = [
            'image/jpeg' => 'jpg',
            'image/png' => 'png',
            'image/webp' => 'webp',
        ];
        if (!is_string($mime) || !isset($extensions[$mime])) {
            $invalidUpload();
        }

        $imageInfo = @getimagesize($tmpName);
        if (!is_array($imageInfo) || !isset($imageInfo['mime']) || $imageInfo['mime'] !== $mime) {
            $invalidUpload();
        }

        $imagesDirectory = __DIR__ . '/../images/';
        if (!is_dir($imagesDirectory) && !mkdir($imagesDirectory, 0755, true) && !is_dir($imagesDirectory)) {
            error_log('Failed to create user photo directory: ' . $imagesDirectory);
            userJsonResponse(500, [
                'sukses' => false,
                'pesan' => 'Terjadi kesalahan pada server',
                'data' => null,
            ]);
        }

        try {
            $filename = bin2hex(random_bytes(16)) . '.' . $extensions[$mime];
        } catch (Throwable $e) {
            error_log('Failed to generate user photo filename: ' . $e->getMessage());
            userJsonResponse(500, [
                'sukses' => false,
                'pesan' => 'Terjadi kesalahan pada server',
                'data' => null,
            ]);
        }

        if (!move_uploaded_file($tmpName, $imagesDirectory . $filename)) {
            error_log('Failed to move uploaded user photo into the images directory');
            userJsonResponse(500, [
                'sukses' => false,
                'pesan' => 'Terjadi kesalahan pada server',
                'data' => null,
            ]);
        }

        return $filename;
    }
}

if (!function_exists('deleteUserPhoto')) {
    function deleteUserPhoto(string $filename): void
    {
        if ($filename === '' || $filename === 'fahri.png' || basename($filename) !== $filename) {
            return;
        }

        $path = __DIR__ . '/../images/' . $filename;
        if (is_file($path) && !unlink($path)) {
            error_log('Failed to delete user photo: ' . $path);
        }
    }
}
