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

$email = is_string($input['email'] ?? null) ? strtolower(trim($input['email'])) : '';
$password = is_string($input['password'] ?? null) ? $input['password'] : '';
$invalidCredentials = static function (): void {
    userJsonResponse(401, [
        'sukses' => false,
        'pesan' => 'Email atau password salah',
        'data' => null,
    ]);
};

if ($email === '' || $password === '' || strlen($password) > 72) {
    $invalidCredentials();
}

try {
    $stmt = $db->prepare('SELECT * FROM users WHERE email = ? LIMIT 1');
    $stmt->execute([$email]);
    $user = $stmt->fetch(PDO::FETCH_ASSOC);

    if (!$user || !isset($user['password']) || !is_string($user['password'])) {
        $invalidCredentials();
    }

    $storedPassword = $user['password'];
    $verified = password_verify($password, $storedPassword);

    if (!$verified) {
        $passwordInfo = password_get_info($storedPassword);
        $algorithm = $passwordInfo['algo'] ?? null;
        if (($algorithm === null || $algorithm === 0) && hash_equals($storedPassword, $password)) {
            $passwordHash = password_hash($password, PASSWORD_DEFAULT);
            if (!is_string($passwordHash)) {
                throw new RuntimeException('Password hashing failed');
            }

            $update = $db->prepare('UPDATE users SET password = ? WHERE id = ? AND BINARY password = BINARY ?');
            $update->execute([$passwordHash, (int) $user['id'], $storedPassword]);

            if ($update->rowCount() === 1) {
                $user['password'] = $passwordHash;
                $verified = true;
            } else {
                $refresh = $db->prepare('SELECT * FROM users WHERE id = ? LIMIT 1');
                $refresh->execute([(int) $user['id']]);
                $currentUser = $refresh->fetch(PDO::FETCH_ASSOC);
                $currentPassword = is_array($currentUser) && is_string($currentUser['password'] ?? null)
                    ? $currentUser['password']
                    : null;

                if ($currentPassword !== null) {
                    $currentInfo = password_get_info($currentPassword);
                    $currentAlgorithm = $currentInfo['algo'] ?? null;
                    $verified = password_verify($password, $currentPassword)
                        || (($currentAlgorithm === null || $currentAlgorithm === 0)
                            && hash_equals($currentPassword, $password));
                    if ($verified) {
                        $user = $currentUser;
                    }
                }
            }
        }
    }

    if (!$verified) {
        $invalidCredentials();
    }

    $token = createUserToken($db, (int) $user['id']);
    userJsonResponse(200, [
        'sukses' => true,
        'pesan' => 'Login berhasil',
        'data' => [
            'token' => $token,
            'user' => userProfileData($user),
        ],
    ]);
} catch (PDOException $e) {
    error_log('User login database error: ' . $e->getMessage());
    userJsonResponse(500, [
        'sukses' => false,
        'pesan' => 'Terjadi kesalahan pada server',
        'data' => null,
    ]);
} catch (Throwable $e) {
    error_log('User login error: ' . $e->getMessage());
    userJsonResponse(500, [
        'sukses' => false,
        'pesan' => 'Terjadi kesalahan pada server',
        'data' => null,
    ]);
}
