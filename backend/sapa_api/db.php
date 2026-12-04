<?php
// IZINKAN AKSES DARI EMULATOR DAN BROWSER (CORS)
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET, POST, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type, Authorization, X-Requested-With");
header("Content-Type: application/json; charset=UTF-8");

// TANGANI PREFLIGHT OPTIONS DARI BROWSER
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

// KONEKSI PDO KE DATABASE SAPA_DB DI LARAGON
$host = "127.0.0.1";
$dbname = "sapa_db";
$user = "root";
$pass = "";

try {
    $db = new PDO("mysql:host=$host;dbname=$dbname;charset=utf8mb4", $user, $pass);
    $db->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
} catch (PDOException $e) {
    error_log('Database connection failed: ' . $e->getMessage());
    http_response_code(500);
    echo json_encode(["sukses" => false, "pesan" => "Terjadi kesalahan pada server", "data" => null]);
    exit();
}

// PASTIKAN KOLOM GAMBAR TERSEDIA DI TABEL PERMINTAAN
function cekTabelPermintaan($db) {
    $cek = $db->query("SHOW COLUMNS FROM permintaan LIKE 'gambar'")->fetch();
    if (!$cek) {
        $db->exec("ALTER TABLE permintaan ADD COLUMN gambar VARCHAR(255) DEFAULT NULL AFTER no_wa");
    }
}

// FUNGSI UPLOAD GAMBAR KE FOLDER IMAGES
function uploadGambar($namaField = 'image') {
    if (!isset($_FILES[$namaField]) || $_FILES[$namaField]['error'] !== UPLOAD_ERR_OK) {
        return null;
    }

    $folderTujuan = __DIR__ . "/images/";
    if (!is_dir($folderTujuan)) {
        mkdir($folderTujuan, 0777, true);
    }

    $ekstensi = strtolower(pathinfo($_FILES[$namaField]['name'], PATHINFO_EXTENSION));
    if ($ekstensi === '') {
        $ekstensi = 'jpg';
    }

    $izinkan = ['jpg', 'jpeg', 'jfif', 'png', 'webp', 'gif', 'bmp', 'heic', 'avif'];
    if (!in_array($ekstensi, $izinkan)) {
        return null;
    }

    $namaBaru = "img_" . time() . "_" . mt_rand(1000, 9999) . "." . $ekstensi;
    if (move_uploaded_file($_FILES[$namaField]['tmp_name'], $folderTujuan . $namaBaru)) {
        return $namaBaru;
    }
    return null;
}
