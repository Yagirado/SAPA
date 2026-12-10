# Permintaan dari Detail Barang

## Tujuan

Tombol **Saya Membutuhkan Ini** pada halaman detail barang harus membuat permintaan yang tersimpan di server dan tampil di tab **Permintaan Saya**, mengikuti alur di Jelajah.

## Desain

- Form pada detail barang meminta alasan dan nomor WhatsApp; nomor memakai nomor profil sebagai nilai awal, seperti di Jelajah.
- Form memvalidasi kedua nilai sebelum mengirim.
- Halaman detail mengirim `user_id`, `barang_id`, `nama_barang`, `alasan`, dan `no_wa` ke `permintaan/create.php`.
- Detail Rice Cooker Mini di Beranda membawa ID barang 1; Kasur Busa Single membawa ID barang 3, sesuai data seed saat ini.
- Respons sukses atau gagal dari server ditampilkan lewat snackbar. Tab permintaan memuat data tersimpan ketika dibuka.

## Batasan

Perubahan tidak mengubah formulir Jelajah, tampilan kartu Beranda, atau endpoint permintaan.
