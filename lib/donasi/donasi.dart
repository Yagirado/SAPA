import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sapa/api.dart';
import 'package:sapa/services/sapa_api_service.dart';
import 'package:sapa/theme/app_colors.dart';

class DonasiPage extends StatefulWidget {
  final VoidCallback onBack;
  const DonasiPage({super.key, required this.onBack});

  @override
  State<DonasiPage> createState() => _DonasiPageState();
}

class _DonasiPageState extends State<DonasiPage> {
  // CONTROLLER FORM DONASI TANPA DATA PALSU DEFAULT
  final TextEditingController namaController = TextEditingController();
  final TextEditingController ceritaController = TextEditingController();
  final TextEditingController catatanController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  int kategoriDipilih = 0;
  int kondisiDipilih = 0;

  bool sore = true;
  bool akhirPekan = true;
  bool hariIni = false;
  bool titipPos = false;
  bool _loading = false;
  bool _loadingKategori = true;
  String? _errorKategori;

  // FOTO BARANG KOSONG SAAT PERTAMA DIBUKA
  XFile? _fileFoto;
  Uint8List? _bytesFoto;

  late String _lokasiKos;
  late String _areaKampus;

  List<Map<String, dynamic>> kategori = [];

  final List<String> daftarKondisi = [
    'Sangat Baik',
    'Layak Pakai',
    'Cukup Baik',
  ];

  @override
  void initState() {
    super.initState();
    _lokasiKos = Api.lokasiUser;
    _areaKampus = 'Area Kampus ${Api.kampusUser}';
    _ambilKategori();
  }

  Future<void> _ambilKategori() async {
    setState(() {
      _loadingKategori = true;
      _errorKategori = null;
    });
    try {
      final hasil = await sapaApi.listKategori();
      if (!mounted) return;
      setState(() {
        kategori = hasil;
        if (kategoriDipilih >= kategori.length) kategoriDipilih = 0;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorKategori = 'Gagal memuat kategori.');
    } finally {
      if (mounted) setState(() => _loadingKategori = false);
    }
  }

  @override
  void dispose() {
    namaController.dispose();
    ceritaController.dispose();
    catatanController.dispose();
    super.dispose();
  }

  void tampilNotif(String pesan, {Color warna = AppColors.hijau}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan), backgroundColor: warna),
    );
  }

  // PILIH FOTO BARANG DARI FILE MANAGER / GALERI ATAU KAMERA
  Future<void> _pilihFotoDonasi() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Wrap(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'Pilih Sumber Foto Barang',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.folder_open_outlined, color: AppColors.hijau),
                title: const Text('Pilih dari Galeri / File Manager'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final img = await _picker.pickImage(
                    source: ImageSource.gallery,
                    maxWidth: 1200,
                    imageQuality: 75,
                  );
                  if (img != null) {
                    final bytes = await img.readAsBytes();
                    if (mounted) {
                      setState(() {
                        _fileFoto = img;
                        _bytesFoto = bytes;
                      });
                    }
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: AppColors.hijau),
                title: const Text('Ambil Foto dari Kamera'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final img = await _picker.pickImage(
                    source: ImageSource.camera,
                    maxWidth: 1200,
                    imageQuality: 75,
                  );
                  if (img != null) {
                    final bytes = await img.readAsBytes();
                    if (mounted) {
                      setState(() {
                        _fileFoto = img;
                        _bytesFoto = bytes;
                      });
                    }
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // KONFIRMASI HAPUS FOTO YANG SUDAH DIPILIH
  void konfirmasiHapus() {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Hapus foto?'),
          content: const Text('Foto ini akan dihapus dari form donasi kamu.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _fileFoto = null;
                  _bytesFoto = null;
                });
                Navigator.pop(ctx);
              },
              child: const Text('Hapus', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  // DIALOG UBAH LOKASI SERAH TERIMA
  void _ubahLokasiDialog() {
    final lokCtrl = TextEditingController(text: _lokasiKos);
    final kmpCtrl = TextEditingController(text: _areaKampus);

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Ubah Lokasi COD', style: TextStyle(fontSize: 16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: lokCtrl,
                decoration: const InputDecoration(
                  labelText: 'Lokasi Kos / Patokan',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: kmpCtrl,
                decoration: const InputDecoration(
                  labelText: 'Area Kampus Terdekat',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.hijau,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                setState(() {
                  if (lokCtrl.text.trim().isNotEmpty) {
                    _lokasiKos = lokCtrl.text.trim();
                  }
                  if (kmpCtrl.text.trim().isNotEmpty) {
                    _areaKampus = kmpCtrl.text.trim();
                  }
                });
                Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  // KIRIM DATA DONASI DAN FOTO KE BARANG/CREATE.PHP LALU KEMBALI KE BERANDA
  Future<void> _kirimDonasi() async {
    if (_bytesFoto == null || _fileFoto == null) {
      tampilNotif('Silakan tambah minimal 1 foto barang terlebih dahulu!', warna: Colors.red);
      return;
    }
    if (namaController.text.trim().isEmpty) {
      tampilNotif('Nama barang wajib diisi!', warna: Colors.red);
      return;
    }
    if (kategori.isEmpty) {
      tampilNotif('Kategori belum tersedia. Coba muat ulang halaman.', warna: Colors.red);
      return;
    }

    final List<String> waktuList = [];
    if (sore) waktuList.add('Sore Hari');
    if (akhirPekan) waktuList.add('Akhir Pekan');
    if (hariIni) waktuList.add('Bisa Ambil Hari Ini');
    if (titipPos) waktuList.add('Titip di Pos Satpam');

    setState(() => _loading = true);
    try {
      final hasil = await sapaApi.createBarang(
        fields: {
          'user_id': Api.userId,
          'donatur': Api.namaUser,
          'nama_barang': namaController.text.trim(),
          'kategori': kategori[kategoriDipilih]['nama_kategori'].toString(),
          'kondisi': daftarKondisi[kondisiDipilih],
          'cerita': ceritaController.text.trim().isEmpty
              ? 'Barang masih layak pakai dan siap dihibahkan gratis.'
              : ceritaController.text.trim(),
          'lokasi': _lokasiKos,
          'kampus': Api.kampusUser,
          'jarak_km': '1.0',
          'waktu_cod': waktuList.join(', '),
          'catatan_cod': catatanController.text.trim(),
        },
        foto: _fileFoto!,
      );

      if (!mounted) return;
      tampilNotif(hasil['pesan'] ?? 'Donasi barang berhasil dibagikan!');
      // HomePage dibuat ulang saat kembali sehingga daftar barang dimuat lagi.
      widget.onBack();
    } catch (e) {
      if (!mounted) return;
      final pesan = e is ApiException ? e.message : 'Gagal terhubung ke server Laragon';
      tampilNotif(pesan, warna: Colors.red);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.latar,
      appBar: AppBar(
        backgroundColor: AppColors.latar,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: widget.onBack,
        ),
        title: const Text(
          'Hibahkan Barang',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // BAGIAN UPLOAD FOTO BARANG
            Row(
              children: [
                const Icon(Icons.camera_alt_outlined),
                const SizedBox(width: 8),
                const Text(
                  'Foto Barang Donasi',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.hijauTerang,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Min. 1 Foto Jelas',
                    style: TextStyle(color: AppColors.hijau, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            OutlinedButton.icon(
              onPressed: _pilihFotoDonasi,
              icon: const Icon(Icons.add, color: AppColors.hijau),
              label: Text(
                _bytesFoto == null ? 'Tambah Foto' : 'Ganti Foto',
                style: const TextStyle(color: AppColors.hijau),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.hijau),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // PREVIEW FOTO ATAU KOTAK KOSONG JIKA BELUM ADA FOTO
            if (_bytesFoto != null)
              SizedBox(
                height: 170,
                width: double.infinity,
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        _bytesFoto!,
                        width: double.infinity,
                        height: 170,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: GestureDetector(
                        onTap: konfirmasiHapus,
                        child: const CircleAvatar(
                          radius: 14,
                          backgroundColor: Colors.white,
                          child: Icon(Icons.close, size: 18, color: Colors.red),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              GestureDetector(
                onTap: _pilihFotoDonasi,
                child: Container(
                  height: 130,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.latarInput,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_photo_alternate_outlined, size: 36, color: Colors.grey),
                      SizedBox(height: 6),
                      Text(
                        'Belum ada foto dipilih\nKetuk untuk pilih dari Galeri / File Manager / Kamera',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),

            // TIPS SERAH TERIMA
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.light,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lightbulb_outline, color: Colors.orange),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tips Serah-Terima: Sertakan foto sudut menyeluruh, colokan kabel, serta bagian lecet jika ada agar teman yang mengambil merasa yakin & transparan.',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // INPUT NAMA BARANG
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Nama Barang',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text('Wajib', style: TextStyle(color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: namaController,
              decoration: InputDecoration(
                hintText: 'Contoh: Rice Cooker Mini 0.8L',
                filled: true,
                fillColor: AppColors.latarInput,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // INPUT CERITA / DESKRIPSI BARANG
            const Text(
              'Cerita / Deskripsi Barang',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: ceritaController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Contoh: Masih berfungsi normal, dipakai 1 semester...',
                filled: true,
                fillColor: AppColors.latarInput,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // PILIHAN KATEGORI
            const Text(
              'Kategori Kebutuhan',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (_loadingKategori)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else if (_errorKategori != null)
                    TextButton(
                      onPressed: _ambilKategori,
                      child: Text('Gagal memuat kategori. Coba lagi.'),
                    )
                  else
                  for (int i = 0; i < kategori.length; i++)
                    GestureDetector(
                      onTap: () => setState(() => kategoriDipilih = i),
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        decoration: BoxDecoration(
                          color: kategoriDipilih == i ? AppColors.hijau : AppColors.latarInput,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          kategori[i]['nama_kategori'].toString(),
                          style: TextStyle(
                            color: kategoriDipilih == i ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // PILIHAN KONDISI FISIK
            const Text(
              'Kondisi Fisik & Fungsi',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            kondisiItem(
              0,
              'Sangat Baik / Seperti Baru',
              'Fungsi 100%, sangat mulus tanpa cacat visual maupun mekanik.',
            ),
            kondisiItem(
              1,
              'Baik / Pemakaian Normal',
              'Kosmetik wajar pemakaian sehari-hari, mesin & fungsi kelistrikan 100% aman.',
            ),
            kondisiItem(
              2,
              'Cukup / Ada Sedikit Minus',
              'Fungsi pokok bekerja normal, kekurangan dirincikan di deskripsi.',
            ),
            const SizedBox(height: 20),

            // PREFERENSI COD
            const Row(
              children: [
                Icon(Icons.location_on_outlined, color: AppColors.hijau),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Preferensi Serah-Terima (COD)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Lokasi Kos / Area Kampus Terdekat',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.latarInput,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on_outlined),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _lokasiKos,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          _areaKampus,
                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: _ubahLokasiDialog,
                    child: const Text('Ubah'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            const Text(
              'Waktu Luang untuk Janji Temu',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Row(
              children: [
                Expanded(
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: AppColors.hijau,
                    title: const Text(
                      'Sore Hari (16:30 - 19:00)',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: sore,
                    onChanged: (v) => setState(() => sore = v!),
                  ),
                ),
                Expanded(
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: AppColors.hijau,
                    title: const Text(
                      'Akhir Pekan (Fleksibel)',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: akhirPekan,
                    onChanged: (v) => setState(() => akhirPekan = v!),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: AppColors.hijau,
                    title: const Text(
                      'Bisa Ambil Hari Ini',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: hariIni,
                    onChanged: (v) => setState(() => hariIni = v!),
                  ),
                ),
                Expanded(
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: AppColors.hijau,
                    title: const Text(
                      'Titip di Pos Satpam Kos',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: titipPos,
                    onChanged: (v) => setState(() => titipPos = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            const Text(
              'Catatan Pengambilan (Opsional)',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: catatanController,
              decoration: InputDecoration(
                hintText: 'Contoh: Barang sudah dibungkus kardus rapi',
                filled: true,
                fillColor: AppColors.latarInput,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // TOMBOL BAGIKAN DONASI BARANG
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.hijau,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                onPressed: _loading ? null : _kirimDonasi,
                icon: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.rocket_launch, color: Colors.white),
                label: Text(
                  _loading ? 'Mengupload Donasi...' : 'Bagikan Donasi Barang',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget kondisiItem(int index, String judul, String isi) {
    final dipilih = kondisiDipilih == index;
    return GestureDetector(
      onTap: () => setState(() => kondisiDipilih = index),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: dipilih ? AppColors.hijauTerang : AppColors.latarInput,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              dipilih ? Icons.radio_button_checked : Icons.radio_button_off,
              color: dipilih ? AppColors.hijau : Colors.grey,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: dipilih ? AppColors.hijau : Colors.black87,
                    ),
                  ),
                  Text(isi, style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
