<?php
// KONEKSI DATABASE
require_once "../db.php";

// AMBIL PARAMETER USER DAN TIPE TAB (KELUAR ATAU MASUK)
$userId = isset($_GET['user_id']) ? (int) $_GET['user_id'] : 1;
$tipe = trim($_GET['tipe'] ?? 'keluar');

if ($tipe === 'masuk') {
    // PERMINTAAN MASUK UNTUK BARANG YANG DIHIBAHKAN USER INI
    $sql = "SELECT p.id, p.barang_id, p.user_id, p.nama_barang, p.alasan, p.no_wa, p.status, p.created_at,
            COALESCE(u.nama, 'Mahasiswa SAPA') AS nama_peminta
            FROM permintaan p
            INNER JOIN barang b ON p.barang_id = b.id
            LEFT JOIN users u ON p.user_id = u.id
            WHERE b.user_id = ?
            ORDER BY p.id DESC";
    $stmt = $db->prepare($sql);
    $stmt->execute([$userId]);
} else {
    // PERMINTAAN SAYA (YANG DIAJUKAN USER INI)
    $sql = "SELECT p.id, p.barang_id, p.user_id, p.nama_barang, p.alasan, p.no_wa, p.status, p.created_at,
            COALESCE(b.donatur, 'Pemilik Barang') AS nama_donatur,
            CASE WHEN p.status = 'Disetujui' THEN pemilik.no_wa ELSE NULL END AS no_wa_pemilik
            FROM permintaan p
            LEFT JOIN barang b ON p.barang_id = b.id
            LEFT JOIN users pemilik ON b.user_id = pemilik.id
            WHERE p.user_id = ?
            ORDER BY p.id DESC";
    $stmt = $db->prepare($sql);
    $stmt->execute([$userId]);
}

echo json_encode($stmt->fetchAll(PDO::FETCH_ASSOC));
