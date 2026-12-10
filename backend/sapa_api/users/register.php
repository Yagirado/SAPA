<?php

require_once __DIR__ . '/auth.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    header('Allow: POST');
    header('Content-Type: application/json; charset=UTF-8');
    http_response_code(405);
    echo json_encode([
        'sukses' => false,
        'pesan' => 'Metode tidak diizinkan',
        'data' => null,
    ], JSON_UNESCAPED_UNICODE);
    exit;
}

$input = $_POST;
if (!$input) {
    $jsonInput = json_decode((string) file_get_contents('php://input'), true);
    if (is_array($jsonInput)) {
        $input = $jsonInput;
    }
}

$nama = is_string($input['nama'] ?? null) ? trim($input['nama']) : '';
$email = is_string($input['email'] ?? null) ? strtolower(trim($input['email'])) : '';
$noWa = is_string($input['no_wa'] ?? null) ? trim($input['no_wa']) : '';
$password = is_string($input['password'] ?? null) ? $input['password'] : '';
$length = static function (string $value): int {
    if (function_exists('mb_strlen')) {
        return mb_strlen($value, 'UTF-8');
    }

    $count = preg_match_all('/./us', $value, $matches);
    return $count === false ? strlen($value) : $count;
};

if ($nama === '' || $email === '' || $noWa === '' || $length($password) < 8 || strlen($password) > 72) {
    userJsonResponse(400, [
        'sukses' => false,
        'pesan' => 'Nama, email, nomor WhatsApp, dan password minimal 8 karakter wajib diisi; password maksimal 72 byte',
        'data' => null,
    ]);
}

if ($length($nama) > 100 || $length($email) > 100 || $length($noWa) > 25 || filter_var($email, FILTER_VALIDATE_EMAIL) === false) {
    userJsonResponse(400, [
        'sukses' => false,
        'pesan' => 'Data pendaftaran tidak valid',
        'data' => null,
    ]);
}

try {
    $check = $db->prepare('SELECT id FROM users WHERE email = ? LIMIT 1');
    $check->execute([$email]);
    if ($check->fetch(PDO::FETCH_ASSOC)) {
        userJsonResponse(409, [
            'sukses' => false,
            'pesan' => 'Email sudah terdaftar',
            'data' => null,
        ]);
    }

    $passwordHash = password_hash($password, PASSWORD_DEFAULT);
    if (!is_string($passwordHash)) {
        throw new RuntimeException('Password hashing failed');
    }

    $insert = $db->prepare('INSERT INTO users (nama, email, no_wa, password) VALUES (?, ?, ?, ?)');
    $insert->execute([$nama, $email, $noWa, $passwordHash]);

    userJsonResponse(201, [
        'sukses' => true,
        'pesan' => 'Pendaftaran berhasil',
        'data' => ['id' => (int) $db->lastInsertId()],
    ]);
} catch (PDOException $e) {
    if ($e->getCode() === '23000' || (($e->errorInfo[0] ?? null) === '23000')) {
        userJsonResponse(409, [
            'sukses' => false,
            'pesan' => 'Email sudah terdaftar',
            'data' => null,
        ]);
    }

    error_log('User registration database error: ' . $e->getMessage());
    userJsonResponse(500, [
        'sukses' => false,
        'pesan' => 'Terjadi kesalahan pada server',
        'data' => null,
    ]);
} catch (Throwable $e) {
    error_log('User registration error: ' . $e->getMessage());
    userJsonResponse(500, [
        'sukses' => false,
        'pesan' => 'Terjadi kesalahan pada server',
        'data' => null,
    ]);
}
