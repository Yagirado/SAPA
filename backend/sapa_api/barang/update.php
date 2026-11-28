<?php
// KONEKSI DATABASE
require_once "../db.php";

// AMBIL DATA UPDATE BARANG DARI KELOLA BARANG
$id = (int) ($_POST['id'] ?? 0);
$namaBarang = trim($_POST['nama_barang'] ?? '');
$kategori = trim($_POST['kategori'] ?? 'Perlengkapan');
$kondisi = trim($_POST['kondisi'] ?? 'Layak Pakai');
$lokasi = trim($_POST['lokasi'] ?? 'Area Kampus UNSIKA');
$cerita = trim($_POST['cerita'] ?? '');
$status = trim($_POST['status'] ?? 'Tersedia');

if ($id <= 0 || $namaBarang === '') {
    echo json_encode(["sukses" => false, "pesan" => "ID dan nama barang wajib diisi"]);
    exit();
}

// CEK APAKAH USER MENGUPLOAD FOTO BARU
$gambarBaru = uploadGambar('image');

if ($gambarBaru !== null) {
    $stmt = $db->prepare("UPDATE barang SET nama_barang = ?, kategori = ?, kondisi = ?, lokasi = ?, cerita = ?, status = ?, gambar = ? WHERE id = ?");
    $berhasil = $stmt->execute([$namaBarang, $kategori, $kondisi, $lokasi, $cerita, $status, $gambarBaru, $id]);
} else {
    $stmt = $db->prepare("UPDATE barang SET nama_barang = ?, kategori = ?, kondisi = ?, lokasi = ?, cerita = ?, status = ? WHERE id = ?");
    $berhasil = $stmt->execute([$namaBarang, $kategori, $kondisi, $lokasi, $cerita, $status, $id]);
}

echo json_encode([
    "sukses" => $berhasil,
    "pesan" => $berhasil ? "Data barang berhasil diperbarui" : "Gagal memperbarui barang"
]);
