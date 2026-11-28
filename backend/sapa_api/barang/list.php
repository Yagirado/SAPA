<?php
// KONEKSI DATABASE
require_once "../db.php";

// AMBIL PARAMETER SEARCH DAN FILTER
$cari = trim($_GET['cari'] ?? '');
$kategori = trim($_GET['kategori'] ?? '');
$terdekat = trim($_GET['terdekat'] ?? '');
$kampus = trim($_GET['kampus'] ?? '');

// QUERY DASAR BARANG TERSEDIA
$sql = "SELECT * FROM barang WHERE status = 'Tersedia'";
$params = [];

// FILTER PENCARIAN KATA KUNCI
if ($cari !== '') {
    $sql .= " AND (nama_barang LIKE ? OR lokasi LIKE ? OR donatur LIKE ? OR kategori LIKE ?)";
    $kata = "%$cari%";
    array_push($params, $kata, $kata, $kata, $kata);
}

// FILTER BERDASARKAN KATEGORI
if ($kategori !== '' && $kategori !== 'Semua Kategori') {
    $sql .= " AND kategori = ?";
    $params[] = $kategori;
}

// FILTER JARAK KURANG DARI 2 KM
if ($terdekat === '1') {
    $sql .= " AND jarak_km < 2.0";
}

// FILTER KAMPUS
if ($kampus !== '') {
    $sql .= " AND kampus LIKE ?";
    $params[] = "%$kampus%";
}

$sql .= " ORDER BY id DESC";

$stmt = $db->prepare($sql);
$stmt->execute($params);
echo json_encode($stmt->fetchAll(PDO::FETCH_ASSOC));
