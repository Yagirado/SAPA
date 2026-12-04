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
$photo = (string) ($user['foto'] ?? '');

try {
    $stmt = $db->prepare('DELETE FROM users WHERE id = ?');
    $stmt->execute([$userId]);

    if ($stmt->rowCount() !== 1) {
        userJsonResponse(404, [
            'sukses' => false,
            'pesan' => 'Pengguna tidak ditemukan',
            'data' => null,
        ]);
    }
} catch (Throwable $e) {
    error_log('User account deletion failed: ' . $e->getMessage());
    userJsonResponse(500, [
        'sukses' => false,
        'pesan' => 'Terjadi kesalahan pada server',
        'data' => null,
    ]);
}

deleteUserPhoto($photo);

userJsonResponse(200, [
    'sukses' => true,
    'pesan' => 'Akun berhasil dihapus',
    'data' => null,
]);
