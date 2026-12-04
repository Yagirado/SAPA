# Kontak WhatsApp untuk Permintaan Disetujui

## Tujuan

Peminta dapat menghubungi pemilik barang melalui WhatsApp setelah permintaannya berstatus `Disetujui`.

## Desain

- Pada tab **Permintaan Saya**, kartu berstatus `Disetujui` menampilkan tombol **Chat via WhatsApp**.
- Kontak yang dituju adalah nomor WhatsApp pemilik barang, diambil dari akun pemilik (`barang.user_id`), bukan nomor peminta (`permintaan.no_wa`).
- Endpoint daftar permintaan keluar hanya menyertakan nomor WhatsApp pemilik saat status permintaan `Disetujui`.
- Tombol membuka `https://wa.me/<nomor>` dengan nomor dinormalisasi ke format internasional dan pesan awal yang menyebut nama barang.
- Untuk nomor kosong/tidak valid atau kegagalan membuka aplikasi, tampilkan pesan yang jelas. Status lain tidak menampilkan tombol.

## File dan dependensi

- `backend/sapa_api/permintaan/list.php`: gabungkan akun pemilik dan batasi pengiriman nomor pemilik ke status disetujui.
- `lib/request/request.dart`: tombol dan penanganan nomor/status di kartu Permintaan Saya.
- `pubspec.yaml` dan `pubspec.lock`: tambahkan `url_launcher` untuk membuka tautan WhatsApp.

## Batasan

Perubahan tidak mengubah alur persetujuan, permintaan masuk, atau skema database.
