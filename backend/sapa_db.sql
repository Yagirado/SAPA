-- ============================================================
-- DATABASE LENGKAP APLIKASI SAPA (SAling PAkai)
-- Nama Database : sapa_db
-- Ketentuan UAS : Minimal 4 Tabel + Mendukung CRUD di Semua Modul
-- Target        : MySQL / MariaDB (Laragon + phpMyAdmin)
-- ============================================================

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
SET time_zone = "+07:00";
SET NAMES utf8mb4;

-- 1. Buat & pilih database sapa_db
CREATE DATABASE IF NOT EXISTS `sapa_db`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `sapa_db`;

-- Bersihkan tabel lama jika import ulang (urutan aman untuk Foreign Key)
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS `permintaan`;
DROP TABLE IF EXISTS `barang`;
DROP TABLE IF EXISTS `kategori`;
DROP TABLE IF EXISTS `auth_tokens`;
DROP TABLE IF EXISTS `users`;
SET FOREIGN_KEY_CHECKS = 1;

-- ============================================================
-- TABEL 1: `users`
-- Modul : Login, Register, Lupa Password, Identity, & Profile
-- CRUD  :
--   - Create : Registrasi akun baru (regist.dart)
--   - Read   : Login & tampil profil mahasiswa (login.dart, profilesaya.dart)
--   - Update : Lengkapi identitas, edit profil, & upload foto (identity.dart, profilesaya.dart)
--   - Delete : Hapus akun mahasiswa
-- ============================================================
CREATE TABLE `users` (
  `id` INT(11) NOT NULL AUTO_INCREMENT,
  `nama` VARCHAR(100) NOT NULL,
  `email` VARCHAR(100) NOT NULL,
  `password` VARCHAR(255) NOT NULL,
  `no_wa` VARCHAR(25) DEFAULT NULL,
  `nim` VARCHAR(30) DEFAULT NULL,
  `kampus` VARCHAR(120) DEFAULT 'UNSIKA',
  `fakultas` VARCHAR(100) DEFAULT NULL,
  `prodi` VARCHAR(100) DEFAULT NULL,
  `angkatan` VARCHAR(10) DEFAULT NULL,
  `area_kos` VARCHAR(150) DEFAULT NULL,
  `foto` VARCHAR(255) NOT NULL DEFAULT 'fahri.png',
  `role` ENUM('mahasiswa', 'admin') NOT NULL DEFAULT 'mahasiswa',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unik_email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- TABEL AUTENTIKASI: `auth_tokens`
-- Token Bearer disimpan sebagai hash dan kedaluwarsa otomatis
-- ============================================================
CREATE TABLE `auth_tokens` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` INT(11) NOT NULL,
  `token_hash` CHAR(64) NOT NULL,
  `expires_at` DATETIME NOT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unik_auth_token_hash` (`token_hash`),
  KEY `idx_auth_tokens_user_expiry` (`user_id`, `expires_at`),
  CONSTRAINT `fk_auth_tokens_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- TABEL 2: `kategori`
-- Modul : Home (Kategori Perlengkapan), Explore (Filter), & Donasi
-- CRUD  :
--   - Create : Tambah kategori barang baru
--   - Read   : Tampil daftar kategori di Home, Filter Explore, & Form Donasi
--   - Update : Ubah nama/deskripsi kategori
--   - Delete : Hapus kategori
-- ============================================================
CREATE TABLE `kategori` (
  `id` INT(11) NOT NULL AUTO_INCREMENT,
  `nama_kategori` VARCHAR(50) NOT NULL,
  `ikon` VARCHAR(50) DEFAULT 'category',
  `deskripsi` VARCHAR(150) DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unik_nama_kategori` (`nama_kategori`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- TABEL 3: `barang`
-- Modul : Home, Explore, Search, Filter, Detail Barang, Donasi, & Profile (Kelola Barang)
-- CRUD  :
--   - Create : Tambah/hibahkan barang donasi + upload foto (donasi.dart)
--   - Read   : Katalog barang di Home, Explore, Search, Filter, Detail, & Profile
--   - Update : Edit info/kondisi/status barang di Kelola Barang (profilesaya.dart / donasi.dart)
--   - Delete : Hapus barang hibah (profilesaya.dart)
-- ============================================================
CREATE TABLE `barang` (
  `id` INT(11) NOT NULL AUTO_INCREMENT,
  `user_id` INT(11) NOT NULL DEFAULT 1,
  `kategori_id` INT(11) DEFAULT 1,
  `nama_barang` VARCHAR(150) NOT NULL,
  `kategori` VARCHAR(50) NOT NULL DEFAULT 'Perlengkapan',
  `kondisi` VARCHAR(80) NOT NULL DEFAULT 'Layak Pakai',
  `cerita` TEXT DEFAULT NULL,
  `donatur` VARCHAR(100) NOT NULL DEFAULT 'Mahasiswa SAPA',
  `lokasi` VARCHAR(150) NOT NULL DEFAULT 'Area Kampus UNSIKA',
  `kampus` VARCHAR(100) NOT NULL DEFAULT 'UNSIKA',
  `jarak_km` DECIMAL(4,1) NOT NULL DEFAULT 1.0,
  `waktu_cod` VARCHAR(150) DEFAULT NULL,
  `catatan_cod` TEXT DEFAULT NULL,
  `gambar` VARCHAR(255) NOT NULL DEFAULT 'magicom.jpeg',
  `status` ENUM('Tersedia', 'Dihibahkan') NOT NULL DEFAULT 'Tersedia',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_barang_user` (`user_id`),
  KEY `idx_barang_kategori_id` (`kategori_id`),
  KEY `idx_barang_kategori` (`kategori`),
  KEY `idx_barang_status` (`status`),
  CONSTRAINT `fk_barang_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_barang_kategori`
    FOREIGN KEY (`kategori_id`) REFERENCES `kategori` (`id`)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- TABEL 4: `permintaan`
-- Modul : Explore/Detail (Pop-up Minta Barang) & Tab Permintaan (request.dart)
-- CRUD  :
--   - Create : Ajukan permintaan barang dari Explore / Detail Barang
--   - Read   : Tampil riwayat Permintaan Saya di request.dart
--   - Update : Ubah nama barang / alasan / nomor WA / status di request.dart
--   - Delete : Batalkan/hapus permintaan di request.dart
-- ============================================================
CREATE TABLE `permintaan` (
  `id` INT(11) NOT NULL AUTO_INCREMENT,
  `barang_id` INT(11) DEFAULT NULL,
  `user_id` INT(11) NOT NULL DEFAULT 1,
  `nama_barang` VARCHAR(150) NOT NULL,
  `alasan` TEXT DEFAULT NULL,
  `no_wa` VARCHAR(25) NOT NULL DEFAULT '-',
  `gambar` VARCHAR(255) DEFAULT NULL,
  `status` ENUM('Menunggu', 'Disetujui', 'Ditolak') NOT NULL DEFAULT 'Menunggu',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_permintaan_barang` (`barang_id`),
  KEY `idx_permintaan_user` (`user_id`),
  CONSTRAINT `fk_permintaan_barang`
    FOREIGN KEY (`barang_id`) REFERENCES `barang` (`id`)
    ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_permintaan_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `auth_tokens` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` INT(11) NOT NULL,
  `token_hash` CHAR(64) NOT NULL,
  `expires_at` DATETIME NOT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unik_auth_token_hash` (`token_hash`),
  KEY `idx_auth_tokens_user_expiry` (`user_id`, `expires_at`),
  CONSTRAINT `fk_auth_tokens_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- DATA AWAL (SEEDER) — Lengkap untuk seluruh halaman aplikasi SAPA
-- ============================================================

-- 1. Seed Tabel `users` (id=1 adalah akun utama Albert/Fahri di Profile & Home)
INSERT INTO `users` (`id`, `nama`, `email`, `password`, `no_wa`, `nim`, `kampus`, `fakultas`, `prodi`, `angkatan`, `area_kos`, `foto`, `role`) VALUES
(1, 'Albert Von Fahri Vernandez', 'nando@unsika.ac.id', '12345678', '081234567890', '2410631170007', 'UNSIKA', 'Fakultas Ilmu Komputer', 'Filsafat', '2024', 'Adiarsa Barat', 'fahri.png', 'mahasiswa'),
(2, 'Syawal', 'syawal@unsika.ac.id', '12345678', '081298765432', '2410631170012', 'UNSIKA', 'Fakultas Ilmu Komputer', 'Informatika', '2024', 'Adiarsa', 'fahri.png', 'mahasiswa'),
(3, 'Nugi', 'nugi@unsika.ac.id', '12345678', '081345678901', '2410631170015', 'UNSIKA', 'Fakultas Ilmu Komputer', 'Informatika', '2024', 'Mahkota', 'fahri.png', 'mahasiswa'),
(4, 'Nando', 'nando.kos@unsika.ac.id', '12345678', '089876543210', '2410631170020', 'UNSIKA', 'Fakultas Ilmu Komputer', 'Sistem Informasi', '2024', 'Mahkota', 'fahri.png', 'mahasiswa'),
(5, 'PLi', 'pli@unsika.ac.id', '12345678', '085612345678', '2410631170025', 'UNSIKA', 'Fakultas Teknik', 'Teknik Industri', '2023', 'Puri Telukjambe', 'fahri.png', 'mahasiswa'),
(6, 'Bagja', 'bagja@unsika.ac.id', '12345678', '087712345678', '2410631170030', 'UNSIKA', 'Fakultas Ekonomi', 'Manajemen', '2023', 'Ronggowaluyo Dalam, Karawang', 'fahri.png', 'mahasiswa'),
(7, 'Admin SAPA', 'admin@unsika.ac.id', 'admin123', '081100001111', '0000000000000', 'UNSIKA', 'Pengelola', 'Admin', '2024', 'Kampus UNSIKA', 'fahri.png', 'admin');

-- 2. Seed Tabel `kategori` (Sesuai 5 kategori di Home & Donasi)
INSERT INTO `kategori` (`id`, `nama_kategori`, `ikon`, `deskripsi`) VALUES
(1, 'Perlengkapan', 'chair_outlined', 'Perlengkapan kamar kos sehari-hari'),
(2, 'Peralatan', 'soup_kitchen_outlined', 'Peralatan makan, masak, dan kebersihan kos'),
(3, 'Elektronik', 'devices_other_outlined', 'Perangkat elektronik anak kos'),
(4, 'Furniture', 'bed_outlined', 'Kasur, rak, meja, kursi, dan lemari kos'),
(5, 'Alat Tulis', 'edit_note_outlined', 'Buku kuliah, alat tulis, dan perlengkapan kampus');

-- 3. Seed Tabel `barang` (6 barang sesuai Explore & Home, gambar cocok dengan assets/images/)
INSERT INTO `barang` (`id`, `user_id`, `kategori_id`, `nama_barang`, `kategori`, `kondisi`, `cerita`, `donatur`, `lokasi`, `kampus`, `jarak_km`, `waktu_cod`, `catatan_cod`, `gambar`, `status`) VALUES
(1, 2, 3, 'Rice Cooker Mini', 'Elektronik', 'Layak Pakai', 'Rice cooker masih berfungsi sangat baik untuk masak nasi dan mengukus. Dipakai sekitar 1 tahun. Mau dihibahkan ke adik tingkat yang membutuhkan.', 'Syawal', 'Adiarsa', 'UNSIKA', 0.5, 'Sore Hari, Akhir Pekan', 'Barang dibungkus dengan kardus', 'magicom.jpeg', 'Tersedia'),
(2, 3, 4, 'Rak Sepatu Besi Susun 4', 'Furniture', 'Masih Kokoh', 'Rak sepatu besi 4 susun, cat masih bagus dan tidak goyang. Cocok untuk depan kamar kos.', 'Nugi', 'Mahkota', 'UNSIKA', 1.2, 'Sore Hari', 'Bisa dibongkar pasang saat diambil', 'rakSepatu.jpeg', 'Tersedia'),
(3, 4, 4, 'Kasur Busa Single', 'Furniture', 'Bersih & Empuk', 'Kasur busa ukuran single. Masih bersih dan tidak kempes. Sudah termasuk sprei jika mau.', 'Nando', 'Mahkota', 'UNSIKA', 2.0, 'Akhir Pekan', 'Ambil langsung ke kosan', 'kasur.jpg', 'Tersedia'),
(4, 1, 3, 'Lampu Belajar Meja LED', 'Elektronik', 'Terang & Normal', 'Lampu belajar LED warna putih terang, leher fleksibel, colokan aman. Tidak terpakai karena sudah lulus mata kuliah gambar teknik.', 'Arya', 'Adiarsa', 'UNSIKA', 0.8, 'Sore Hari, Bisa Ambil Hari Ini', 'Titip di pos satpam kos juga bisa', 'lampu.png', 'Tersedia'),
(5, 5, 1, 'Lemari Baju Lipat Portable', 'Perlengkapan', 'Praktis', 'Lemari kain portable ringan dan mudah dirakit ulang. Resleting masih normal.', 'PLi', 'Puri Telukjambe (Dekat UNSIKA)', 'UNSIKA', 1.5, 'Akhir Pekan', 'Sudah dilipat rapi', 'lemari.jpeg', 'Tersedia'),
(6, 6, 2, 'Gelas & Cangkir', 'Peralatan', 'Bersih', 'Set gelas dan cangkir keramik bersih tanpa retak, cocok untuk anak kos baru.', 'Bagja', 'Ronggowaluyo Dalam, Karawang', 'UNSIKA', 3.2, 'Sore Hari', 'Bawa kantong belanja sendiri ya', 'gelas.jpeg', 'Tersedia');

-- 4. Seed Tabel `permintaan` (2 permintaan keluar user 1 + 1 permintaan masuk ke barang user 1)
INSERT INTO `permintaan` (`id`, `barang_id`, `user_id`, `nama_barang`, `alasan`, `no_wa`, `status`) VALUES
(1, 1, 1, 'Rice Cooker Mini', 'Butuh untuk masak nasi harian di kosan', '081234567890', 'Menunggu'),
(2, 3, 1, 'Kasur Busa Single', 'Kasur lama di kosan sudah kempes', '089876543210', 'Disetujui'),
(3, 4, 2, 'Lampu Belajar Meja LED', 'Butuh lampu belajar buat ngerjain tugas UAS malam', '081298765432', 'Menunggu');
