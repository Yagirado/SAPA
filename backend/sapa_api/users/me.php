<?php

require_once __DIR__ . '/auth.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'GET') {
    header('Allow: GET');
    userJsonResponse(405, [
        'sukses' => false,
        'pesan' => 'Metode tidak diizinkan',
        'data' => null,
    ]);
}

$user = requireAuthenticatedUser($db);

userJsonResponse(200, [
    'sukses' => true,
    'pesan' => 'Profil berhasil diambil',
    'data' => ['user' => userProfileData($user)],
]);
