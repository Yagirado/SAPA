<?php

require_once __DIR__ . '/auth.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    header('Allow: POST');
    userJsonResponse(405, [
        'sukses' => false,
        'pesan' => 'Metode tidak diizinkan',
        'data' => null,
    ]);
}

$user = requireAuthenticatedUser($db);
$userId = (int) $user['id'];

$input = $_POST;
if (!$input) {
    $jsonInput = json_decode((string) file_get_contents('php://input'), true);
    if (is_array($jsonInput)) {
        $input = $jsonInput;
    }
}

$allowedLengths = [
    'nama' => 100,
    'email' => 100,
    'no_wa' => 25,
    'nim' => 30,
    'kampus' => 120,
    'fakultas' => 100,
    'prodi' => 100,
    'angkatan' => 10,
    'area_kos' => 150,
];

$characterLength = static function (string $value): int {
    if (function_exists('mb_strlen')) {
        return mb_strlen($value, 'UTF-8');
    }

    $count = preg_match_all('/./us', $value, $matches);
    return $count === false ? strlen($value) : $count;
};

$updates = [];
foreach ($allowedLengths as $field => $maxLength) {
    if (!array_key_exists($field, $input)) {
        continue;
    }

    if (!is_string($input[$field])) {
        userJsonResponse(400, [
            'sukses' => false,
            'pesan' => 'Data profil tidak valid',
            'data' => null,
        ]);
    }

    $value = trim($input[$field]);
    if ($field === 'email') {
        $value = strtolower($value);
    }
    if ($field === 'nama' || $field === 'email') {
        if ($value === '') {
            userJsonResponse(400, [
                'sukses' => false,
                'pesan' => $field === 'nama' ? 'Nama tidak boleh kosong' : 'Email tidak boleh kosong',
                'data' => null,
            ]);
        }
    } elseif ($value === '') {
        $value = null;
    }

    if ($value !== null && $characterLength($value) > $maxLength) {
        userJsonResponse(400, [
            'sukses' => false,
            'pesan' => 'Data profil tidak valid',
            'data' => null,
        ]);
    }

    if ($field === 'email' && filter_var($value, FILTER_VALIDATE_EMAIL) === false) {
        userJsonResponse(400, [
            'sukses' => false,
            'pesan' => 'Email tidak valid',
            'data' => null,
        ]);
    }

    $updates[$field] = $value;
}

$photoWasSent = false;
if (array_key_exists('foto', $_FILES)) {
    $photoUpload = $_FILES['foto'];
    $photoError = is_array($photoUpload) ? ($photoUpload['error'] ?? UPLOAD_ERR_OK) : UPLOAD_ERR_OK;
    $photoWasSent = (int) $photoError !== UPLOAD_ERR_NO_FILE;
}

if ($updates === [] && !$photoWasSent) {
    userJsonResponse(400, [
        'sukses' => false,
        'pesan' => 'Tidak ada data profil untuk diperbarui',
        'data' => null,
    ]);
}

try {
    if (array_key_exists('email', $updates)) {
        $check = $db->prepare('SELECT id FROM users WHERE email = ? AND id <> ? LIMIT 1');
        $check->execute([$updates['email'], $userId]);
        if ($check->fetch(PDO::FETCH_ASSOC)) {
            userJsonResponse(409, [
                'sukses' => false,
                'pesan' => 'Email sudah digunakan oleh pengguna lain',
                'data' => null,
            ]);
        }
    }
} catch (PDOException $e) {
    error_log('User profile email check database error: ' . $e->getMessage());
    userJsonResponse(500, [
        'sukses' => false,
        'pesan' => 'Terjadi kesalahan pada server',
        'data' => null,
    ]);
}

$newPhoto = $photoWasSent ? uploadUserPhoto('foto') : null;
if ($newPhoto !== null) {
    $updates['foto'] = $newPhoto;
}

$columns = array_keys($updates);
$setClause = implode(', ', array_map(static function (string $column): string {
    return '`' . $column . '` = ?';
}, $columns));
$values = array_values($updates);
$oldPhoto = (string) ($user['foto'] ?? '');

try {
    $db->beginTransaction();

    $update = $db->prepare('UPDATE users SET ' . $setClause . ' WHERE id = ?');
    $update->execute(array_merge($values, [$userId]));

    $select = $db->prepare('SELECT * FROM users WHERE id = ? LIMIT 1');
    $select->execute([$userId]);
    $freshUser = $select->fetch(PDO::FETCH_ASSOC);
    if (!$freshUser) {
        throw new RuntimeException('Updated profile could not be reloaded');
    }

    $db->commit();
} catch (PDOException $e) {
    if ($db->inTransaction()) {
        $db->rollBack();
    }
    if ($newPhoto !== null) {
        deleteUserPhoto($newPhoto);
    }

    if ((int) ($e->errorInfo[1] ?? 0) === 1062) {
        userJsonResponse(409, [
            'sukses' => false,
            'pesan' => 'Email sudah digunakan oleh pengguna lain',
            'data' => null,
        ]);
    }

    error_log('User profile update database error: ' . $e->getMessage());
    userJsonResponse(500, [
        'sukses' => false,
        'pesan' => 'Terjadi kesalahan pada server',
        'data' => null,
    ]);
} catch (Throwable $e) {
    if ($db->inTransaction()) {
        $db->rollBack();
    }
    if ($newPhoto !== null) {
        deleteUserPhoto($newPhoto);
    }

    error_log('User profile update error: ' . $e->getMessage());
    userJsonResponse(500, [
        'sukses' => false,
        'pesan' => 'Terjadi kesalahan pada server',
        'data' => null,
    ]);
}

if ($newPhoto !== null && $oldPhoto !== $newPhoto) {
    deleteUserPhoto($oldPhoto);
}

userJsonResponse(200, [
    'sukses' => true,
    'pesan' => 'Profil berhasil diperbarui',
    'data' => ['user' => userProfileData($freshUser)],
]);
