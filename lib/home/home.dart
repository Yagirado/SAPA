import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:sapa/api.dart';
import 'package:sapa/home/kategori_barang.dart';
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
  List<Map<String, dynamic>> _daftarKategori = [];
  bool _loading = true;
  String? _error;
  bool _loadingKategori = true;
  String? _errorKategori;

  @override
  void initState() {
    super.initState();
    _muatBeranda();
  }

  Future<void> _muatBeranda() async {
    await Future.wait([_ambilBarangTerbaru(), _ambilKategori()]);
  }

  Future<void> _ambilKategori() async {
    setState(() {
      _loadingKategori = true;
      _errorKategori = null;
    });
    try {
      final response = await http.get(
        Uri.parse('${Api.baseUrl}/kategori/list.php'),
      );
      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }
      final data = jsonDecode(response.body);
      if (data is! List) throw const FormatException('Format kategori tidak valid');
      final kategori = data
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      if (!mounted) return;
      setState(() => _daftarKategori = kategori);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorKategori = 'Gagal memuat kategori. Periksa koneksi server.');
    } finally {
      if (mounted) setState(() => _loadingKategori = false);
    }
  }

  Future<void> _ambilBarangTerbaru() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await http.get(Uri.parse('${Api.baseUrl}/barang/list.php'));
      if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');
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

  IconData _ikonKategori(String nama) {
    const ikon = <String, IconData>{
      'chair_outlined': Icons.chair_outlined,
      'soup_kitchen_outlined': Icons.soup_kitchen_outlined,
      'devices_other_outlined': Icons.devices_other_outlined,
      'bed_outlined': Icons.bed_outlined,
      'edit_note_outlined': Icons.edit_note_outlined,
      'category': Icons.category_outlined,
    };
    return ikon[nama] ?? Icons.category_outlined;
  }

  Widget _daftarKategoriWidget() {
    if (_loadingKategori) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator(color: AppColors.hijau)),
      );
    }
    if (_errorKategori != null) {
      return Row(children: [
        Expanded(child: Text(_errorKategori!, style: const TextStyle(color: Colors.grey))),
        TextButton(onPressed: _ambilKategori, child: const Text('Coba lagi')),
      ]);
    }
    return Row(
      children: _daftarKategori.map((item) {
        final nama = (item['nama_kategori'] ?? '').toString();
        return _buatKategori(
          _ikonKategori((item['ikon'] ?? 'category').toString()),
          nama,
          () => _bukaKategori(nama),
        );
      }).toList(),
    );
  }

  void _bukaKategori(String nama) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => KategoriBarangPage(
          namaKategori: nama,
          onOpenRequests: widget.onOpenRequests,
        ),
      ),
    );
  }

  Widget _buatKategori(IconData ikon, String nama, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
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
    return Column(
      children: _daftarBarang
          .map((barang) => KartuBarang(
                barang: barang,
                onOpenRequests: widget.onOpenRequests,
              ))
          .toList(),
    );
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
        onRefresh: _muatBeranda,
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
                child: _daftarKategoriWidget(),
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
