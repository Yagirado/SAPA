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

requireAuthenticatedUser($db);
$tokenHash = hash('sha256', currentUserBearerToken());

try {
    $stmt = $db->prepare('DELETE FROM auth_tokens WHERE token_hash = ?');
    $stmt->execute([$tokenHash]);
} catch (PDOException $e) {
    error_log('User logout database error: ' . $e->getMessage());
    userJsonResponse(500, [
        'sukses' => false,
        'pesan' => 'Terjadi kesalahan pada server',
        'data' => null,
    ]);
}

userJsonResponse(200, [
    'sukses' => true,
    'pesan' => 'Logout berhasil',
    'data' => null,
]);
