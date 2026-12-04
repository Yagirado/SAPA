import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:sapa/api.dart';
import 'package:sapa/item/item.dart';
import 'package:sapa/theme/app_colors.dart';
import 'package:sapa/widgets/profile_avatar.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.onOpenRequests});

  final ValueChanged<int> onOpenRequests;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> _daftarBarang = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ambilBarangTerbaru();
  }

  Future<void> _ambilBarangTerbaru() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await http.get(
        Uri.parse('${Api.baseUrl}/barang/list.php'),
      );
      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }

      final data = jsonDecode(response.body);
      if (data is! List) throw const FormatException('Format daftar barang tidak valid');

      final barang = data
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList()
        ..sort((a, b) {
          final idA = int.tryParse((a['id'] ?? '').toString()) ?? 0;
          final idB = int.tryParse((b['id'] ?? '').toString()) ?? 0;
          return idB.compareTo(idA);
        });

      if (!mounted) return;
      setState(() => _daftarBarang = barang);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Gagal memuat barang terbaru. Periksa koneksi server.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _buatKategori(IconData ikon, String nama) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.latarInput,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(ikon, color: AppColors.hijau, size: 26),
          ),
          const SizedBox(height: 6),
          Text(nama, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }

  Widget _kartuBarang(Map<String, dynamic> barang) {
    final id = int.tryParse((barang['id'] ?? '').toString());
    final nama = (barang['nama_barang'] ?? 'Barang').toString();
    final gambar = (barang['gambar'] ?? '').toString();
    final lokasi = (barang['lokasi'] ?? '-').toString();
    final jarak = (barang['jarak_km'] ?? '1.0').toString();
    final kondisi = (barang['kondisi'] ?? 'Layak Pakai').toString();
    final donatur = (barang['donatur'] ?? 'Mahasiswa SAPA').toString();
    final cerita = (barang['cerita'] ?? 'Tidak ada deskripsi barang.').toString();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: gambarServer(gambar, lebar: 80, tinggi: 80),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nama,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '$lokasi ($jarak km)',
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.person, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            donatur,
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        kondisi,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.hijau,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.hijau,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: id == null
                  ? null
                  : () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DetailPage(
                            onOpenRequests: widget.onOpenRequests,
                            barangId: id,
                            gambar: gambar,
                            judul: nama,
                            lokasi: lokasi,
                            jarak: '$jarak km dari Kampus UNSIKA',
                            kondisi: kondisi,
                            cerita: cerita,
                            donatur: donatur,
                          ),
                        ),
                      ),
              child: const Text('Lihat Detail'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _daftarBarangTerbaru() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator(color: AppColors.hijau)),
      );
    }
    if (_error != null) {
      return Center(
        child: Column(
          children: [
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
            TextButton(onPressed: _ambilBarangTerbaru, child: const Text('Coba lagi')),
          ],
        ),
      );
    }
    if (_daftarBarang.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Text('Belum ada barang tersedia.', style: TextStyle(color: Colors.grey))),
      );
    }
    return Column(children: _daftarBarang.map(_kartuBarang).toList());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.latar,
      appBar: AppBar(
        backgroundColor: AppColors.latar,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Image.asset('assets/icons/logo1.png', fit: BoxFit.contain),
        ),
        title: const Text('Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: ProfileAvatar(foto: Api.userAktif?['foto']?.toString(), size: 36),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _ambilBarangTerbaru,
        color: AppColors.hijau,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hi, ${Api.namaPanggilan}!',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24.0),
              ),
              const Text(
                'Siap berbagi? Cek barang di sekitar kosanmu hari ini.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              const Text(
                'Kategori Perlengkapan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buatKategori(Icons.chair_outlined, 'Perlengkapan'),
                    _buatKategori(Icons.soup_kitchen_outlined, 'Peralatan'),
                    _buatKategori(Icons.devices_other_outlined, 'Elektronik'),
                    _buatKategori(Icons.bed_outlined, 'Furniture'),
                    _buatKategori(Icons.edit_note_outlined, 'Alat Tulis'),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Barang Terbaru',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _daftarBarangTerbaru(),
            ],
          ),
        ),
      ),
    );
  }
}
