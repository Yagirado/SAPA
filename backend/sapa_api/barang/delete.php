<?php
// KONEKSI DATABASE
require_once "../db.php";

// HAPUS BARANG HIBAH BERDASARKAN ID
$id = (int) ($_POST['id'] ?? 0);
if ($id <= 0) {
    echo json_encode(["sukses" => false, "pesan" => "ID barang tidak valid"]);
    exit();
}

$stmt = $db->prepare("DELETE FROM barang WHERE id = ?");
$berhasil = $stmt->execute([$id]);

echo json_encode([
    "sukses" => $berhasil,
    "pesan" => $berhasil ? "Barang berhasil dihapus" : "Gagal menghapus barang"
]);
