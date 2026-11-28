<?php
// KONEKSI DATABASE
require_once "../db.php";

// AMBIL SEMUA KATEGORI BARANG
$stmt = $db->prepare("SELECT id, nama_kategori, ikon, deskripsi FROM kategori ORDER BY id ASC");
$stmt->execute();
echo json_encode($stmt->fetchAll(PDO::FETCH_ASSOC));
