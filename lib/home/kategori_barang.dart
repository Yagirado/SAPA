import 'package:flutter/material.dart';
import 'package:sapa/api.dart';
import 'package:sapa/item/item.dart';
import 'package:sapa/services/sapa_api_service.dart';
import 'package:sapa/theme/app_colors.dart';

class KategoriBarangPage extends StatefulWidget {
  const KategoriBarangPage({
    super.key,
    required this.namaKategori,
    required this.onOpenRequests,
  });

  final String namaKategori;
  final ValueChanged<int> onOpenRequests;

  @override
  State<KategoriBarangPage> createState() => _KategoriBarangPageState();
}

class _KategoriBarangPageState extends State<KategoriBarangPage> {
  List<Map<String, dynamic>> _barang = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _muatBarang();
  }

  Future<void> _muatBarang() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final barang = await sapaApi.listBarang(kategori: widget.namaKategori);
      if (!mounted) return;
      setState(() => _barang = barang);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Gagal memuat barang. Periksa koneksi server.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _isi() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.hijau),
      );
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            TextButton(onPressed: _muatBarang, child: const Text('Coba lagi')),
          ],
        ),
      );
    }
    if (_barang.isEmpty) {
      return const Center(child: Text('Belum ada barang di kategori ini'));
    }
    return Column(
      children: _barang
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
        title: Text(widget.namaKategori),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => RefreshIndicator(
          onRefresh: _muatBarang,
          color: AppColors.hijau,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _isi(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class KartuBarang extends StatelessWidget {
  const KartuBarang({
    super.key,
    required this.barang,
    required this.onOpenRequests,
  });

  final Map<String, dynamic> barang;
  final ValueChanged<int> onOpenRequests;

  @override
  Widget build(BuildContext context) {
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
                    Text(nama, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Row(children: [
                      const Icon(Icons.location_on, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text('$lokasi ($jarak km)',
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ]),
                    const SizedBox(height: 2),
                    Row(children: [
                      const Icon(Icons.person, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(donatur,
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ]),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(kondisi,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.hijau,
                            fontWeight: FontWeight.bold,
                          )),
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
                            onOpenRequests: onOpenRequests,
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
}
