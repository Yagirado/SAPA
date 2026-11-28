<?php
// KONEKSI DATABASE
require_once "../db.php";

// VALIDASI NAMA BARANG
$namaBarang = trim($_POST['nama_barang'] ?? '');
if ($namaBarang === '') {
    echo json_encode(["sukses" => false, "pesan" => "Nama barang wajib diisi"]);
    exit();
}

// AMBIL INPUT FORM DONASI DAN UPLOAD GAMBAR BARANG
$userId = (int) ($_POST['user_id'] ?? 1);
$kategori = trim($_POST['kategori'] ?? 'Perlengkapan');
$kondisi = trim($_POST['kondisi'] ?? 'Layak Pakai');
$cerita = trim($_POST['cerita'] ?? '');
$donatur = trim($_POST['donatur'] ?? 'Mahasiswa SAPA');
$lokasi = trim($_POST['lokasi'] ?? 'Area Kampus UNSIKA');
$kampus = trim($_POST['kampus'] ?? 'UNSIKA');
$jarakKm = (float) ($_POST['jarak_km'] ?? 1.0);
$waktuCod = trim($_POST['waktu_cod'] ?? '');
$catatanCod = trim($_POST['catatan_cod'] ?? '');

// CARI ID KATEGORI JIKA ADA DI TABEL KATEGORI
$katStmt = $db->prepare("SELECT id FROM kategori WHERE nama_kategori = ? LIMIT 1");
$katStmt->execute([$kategori]);
$katRow = $katStmt->fetch(PDO::FETCH_ASSOC);
$kategoriId = $katRow ? (int) $katRow['id'] : 1;

$gambarUpload = uploadGambar('image');
$gambar = $gambarUpload ?? ($_POST['gambar'] ?? 'magicom.jpeg');

// SIMPAN BARANG BARU KE TABEL BARANG
$sql = "INSERT INTO barang (user_id, kategori_id, nama_barang, kategori, kondisi, cerita, donatur, lokasi, kampus, jarak_km, waktu_cod, catatan_cod, gambar, status)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Tersedia')";
$stmt = $db->prepare($sql);
$berhasil = $stmt->execute([
    $userId, $kategoriId, $namaBarang, $kategori, $kondisi,
    $cerita, $donatur, $lokasi, $kampus, $jarakKm, $waktuCod, $catatanCod, $gambar
]);

echo json_encode([
    "sukses" => $berhasil,
    "gambar" => $gambar,
    "pesan" => $berhasil ? "Donasi barang berhasil dibagikan!" : "Gagal menyimpan donasi barang"
]);
