<?php
// KONEKSI DATABASE
require_once "../db.php";

// AMBIL INPUT PERMINTAAN BARU
$barangId = !empty($_POST['barang_id']) ? (int) $_POST['barang_id'] : null;
$userId = !empty($_POST['user_id']) ? (int) $_POST['user_id'] : 1;
$namaBarang = trim($_POST['nama_barang'] ?? '');
$alasan = trim($_POST['alasan'] ?? '');
$noWa = trim($_POST['no_wa'] ?? '-');

if ($namaBarang === '' || $alasan === '') {
    echo json_encode(["sukses" => false, "pesan" => "Alasan dan barang wajib diisi"]);
    exit();
}

// CEGAH USER MEMINTA BARANG MILIK SENDIRI
if ($barangId !== null) {
    $cekBarang = $db->prepare("SELECT user_id, status FROM barang WHERE id = ? LIMIT 1");
    $cekBarang->execute([$barangId]);
    $info = $cekBarang->fetch(PDO::FETCH_ASSOC);

    if ($info && (int) $info['user_id'] === $userId) {
        echo json_encode(["sukses" => false, "pesan" => "Tidak bisa meminta barang milik sendiri"]);
        exit();
    }
    if ($info && $info['status'] !== 'Tersedia') {
        echo json_encode(["sukses" => false, "pesan" => "Barang ini sudah tidak tersedia"]);
        exit();
    }
}

// SIMPAN PERMINTAAN KE DATABASE
$stmt = $db->prepare("INSERT INTO permintaan (barang_id, user_id, nama_barang, alasan, no_wa, status) VALUES (?, ?, ?, ?, ?, 'Menunggu')");
$berhasil = $stmt->execute([$barangId, $userId, $namaBarang, $alasan, $noWa]);

echo json_encode([
    "sukses" => $berhasil,
    "pesan" => $berhasil ? "Permintaan berhasil dikirim" : "Gagal mengirim permintaan"
]);
