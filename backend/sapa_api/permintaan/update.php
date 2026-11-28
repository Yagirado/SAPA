<?php
// KONEKSI DATABASE
require_once "../db.php";

// AMBIL ID PERMINTAAN DAN JENIS AKSI
$id = (int) ($_POST['id'] ?? 0);
$aksi = trim($_POST['aksi'] ?? 'edit');

if ($id <= 0) {
    echo json_encode(["sukses" => false, "pesan" => "ID permintaan tidak valid"]);
    exit();
}

if ($aksi === 'status') {
    // AKSI PEMILIK BARANG: SETUJUI ATAU TOLAK PERMINTAAN
    $status = trim($_POST['status'] ?? 'Menunggu');
    if (!in_array($status, ['Menunggu', 'Disetujui', 'Ditolak'])) {
        echo json_encode(["sukses" => false, "pesan" => "Status tidak valid"]);
        exit();
    }

    $stmt = $db->prepare("UPDATE permintaan SET status = ? WHERE id = ?");
    $berhasil = $stmt->execute([$status, $id]);

    // JIKA DISETUJUI, TUTUP BARANG AGAR TIDAK BISA DIMINTA LAGI
    if ($berhasil && $status === 'Disetujui') {
        $cek = $db->prepare("SELECT barang_id FROM permintaan WHERE id = ?");
        $cek->execute([$id]);
        $row = $cek->fetch(PDO::FETCH_ASSOC);

        if ($row && !empty($row['barang_id'])) {
            $tutupBarang = $db->prepare("UPDATE barang SET status = 'Dihibahkan' WHERE id = ?");
            $tutupBarang->execute([$row['barang_id']]);

            // TOLAK PERMINTAAN LAIN YANG MASIH MENUNGGU UNTUK BARANG SAMA
            $tolakLain = $db->prepare("UPDATE permintaan SET status = 'Ditolak' WHERE barang_id = ? AND id != ? AND status = 'Menunggu'");
            $tolakLain->execute([$row['barang_id'], $id]);
        }
    }

    echo json_encode([
        "sukses" => $berhasil,
        "pesan" => $status === 'Disetujui'
            ? "Permintaan disetujui & barang otomatis ditutup!"
            : "Permintaan ditolak"
    ]);
    exit();
}

// AKSI PEMINTA: EDIT CATATAN ALASAN DAN NOMOR WA
$alasan = trim($_POST['alasan'] ?? '');
$noWa = trim($_POST['no_wa'] ?? '-');

$stmt = $db->prepare("UPDATE permintaan SET alasan = ?, no_wa = ? WHERE id = ?");
$berhasil = $stmt->execute([$alasan, $noWa, $id]);

echo json_encode([
    "sukses" => $berhasil,
    "pesan" => $berhasil ? "Permintaan berhasil diperbarui" : "Gagal memperbarui permintaan"
]);
