<?php
// KONEKSI DATABASE
require_once "../db.php";

// HAPUS PERMINTAAN BERDASARKAN ID
$id = (int) ($_POST['id'] ?? 0);
if ($id <= 0) {
    echo json_encode(["sukses" => false, "pesan" => "ID tidak valid"]);
    exit();
}

$stmt = $db->prepare("DELETE FROM permintaan WHERE id = ?");
$berhasil = $stmt->execute([$id]);

echo json_encode([
    "sukses" => $berhasil,
    "pesan" => $berhasil ? "Permintaan berhasil dibatalkan" : "Gagal membatalkan permintaan"
]);
