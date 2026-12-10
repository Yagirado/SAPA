import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:sapa/api.dart';
import 'package:sapa/services/permintaan_service.dart';
import 'package:sapa/theme/app_colors.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key, required this.onOpenRequests});

  final ValueChanged<int> onOpenRequests;

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  // VARIABEL STATE DATA DAN FILTER
  final TextEditingController _cariController = TextEditingController();

  List _daftarBarang = [];
  List<String> _daftarKategori = [
    'Perlengkapan',
    'Peralatan',
    'Elektronik',
    'Furniture',
    'Alat Tulis',
  ];

  String _kategoriDipilih = 'Semua Kategori';
  bool _filterTerdekat = false;
  bool _filterUnsika = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _ambilKategori();
    _ambilBarang();
  }

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  // AMBIL DAFTAR KATEGORI DARI DATABASE
  Future<void> _ambilKategori() async {
    try {
      final res = await http.get(Uri.parse('${Api.baseUrl}/kategori/list.php'));
      if (res.statusCode == 200) {
        final List data = jsonDecode(res.body);
        if (data.isNotEmpty && mounted) {
          setState(() {
            _daftarKategori = data
                .map((e) => e['nama_kategori'].toString())
                .toList();
          });
        }
      }
    } catch (_) {}
  }

  // AMBIL DATA BARANG DENGAN PENCARIAN DAN FILTER
  Future<void> _ambilBarang() async {
    setState(() => _loading = true);
    try {
      final uri = Uri.parse('${Api.baseUrl}/barang/list.php').replace(
        queryParameters: {
          'cari': _cariController.text.trim(),
          'kategori': _kategoriDipilih == 'Semua Kategori'
              ? ''
              : _kategoriDipilih,
          'terdekat': _filterTerdekat ? '1' : '',
          'kampus': _filterUnsika ? 'UNSIKA' : '',
        },
      );

      final res = await http.get(uri);
      if (res.statusCode == 200 && mounted) {
        setState(() {
          _daftarBarang = jsonDecode(res.body);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal terhubung ke Laragon. Pastikan Apache & MySQL aktif.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // DIALOG PILIH FILTER KATEGORI DAN LOKASI
  void _bukaMenuFilter() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Filter Barang',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _kategoriDipilih = 'Semua Kategori';
                            _filterTerdekat = false;
                            _filterUnsika = false;
                          });
                          Navigator.pop(ctx);
                          _ambilBarang();
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Kategori:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['Semua Kategori', ..._daftarKategori].map((kat) {
                      final aktif = _kategoriDipilih == kat;
                      return ChoiceChip(
                        label: Text(kat),
                        selected: aktif,
                        selectedColor: AppColors.hijau,
                        labelStyle: TextStyle(
                          color: aktif ? Colors.white : Colors.black87,
                          fontSize: 12,
                        ),
                        onSelected: (_) {
                          setModal(() => _kategoriDipilih = kat);
                          setState(() {});
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColors.hijau,
                    title: const Text('Terdekat (< 2 km)', style: TextStyle(fontSize: 13)),
                    value: _filterTerdekat,
                    onChanged: (v) {
                      setModal(() => _filterTerdekat = v ?? false);
                      setState(() {});
                    },
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColors.hijau,
                    title: const Text('Area Kampus UNSIKA', style: TextStyle(fontSize: 13)),
                    value: _filterUnsika,
                    onChanged: (v) {
                      setModal(() => _filterUnsika = v ?? false);
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.hijau,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _ambilBarang();
                      },
                      child: const Text('Terapkan Filter'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // FORM POP-UP MINTA BARANG (CREATE PERMINTAAN)
  void _tampilkanFormMinta(Map barang) {
    final alasanCtrl = TextEditingController();
    final waCtrl = TextEditingController(text: Api.waUser);

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: Text(
            'Minta ${barang['nama_barang']}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Alasan Membutuhkan:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: alasanCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: Butuh untuk masak di kosan...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Nomor WhatsApp:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: waCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: 08123456789',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.hijau,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                if (alasanCtrl.text.trim().isEmpty || waCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Alasan dan Nomor WA wajib diisi!')),
                  );
                  return;
                }

                // KIRIM DATA PERMINTAAN KE CREATE.PHP
                try {
                  final res = await http.post(
                    Uri.parse('${Api.baseUrl}/permintaan/create.php'),
                    body: {
                      'user_id': Api.userId,
                      'barang_id': barang['id'].toString(),
                      'nama_barang': barang['nama_barang'].toString(),
                      'alasan': alasanCtrl.text.trim(),
                      'no_wa': waCtrl.text.trim(),
                      'gambar': (barang['gambar'] ?? '').toString(),
                    },
                  );
                  final hasil = jsonDecode(res.body);

                  if (!mounted || !ctx.mounted) return;
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(hasil['pesan'] ?? 'Permintaan dikirim! Cek tab Permintaan.'),
                      backgroundColor: AppColors.hijau,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Gagal mengirim permintaan ke server'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Kirim Permintaan'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _cekPermintaanDanMinta(Map barang) async {
    final barangId = int.tryParse((barang['id'] ?? '').toString());
    if (barangId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data barang tidak valid. Coba muat ulang Jelajah.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    var loadingDialogTerbuka = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(color: AppColors.hijau),
            ),
            SizedBox(width: 16),
            Text('Memeriksa permintaan...'),
          ],
        ),
      ),
    );

    try {
      final sudahDiminta = await sudahAdaPermintaanBarang(barangId);
      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop();
      loadingDialogTerbuka = false;
      if (sudahDiminta) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Kamu sudah meminta barang ini. Permintaannya ditampilkan.',
            ),
          ),
        );
        widget.onOpenRequests(barangId);
        return;
      }

      _tampilkanFormMinta(barang);
    } catch (_) {
      if (!mounted) return;
      if (loadingDialogTerbuka) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memeriksa permintaan. Coba lagi.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // WIDGET CHIP FILTER CEPAT
  Widget _chipFilter({
    required String label,
    required bool aktif,
    required VoidCallback onTap,
    IconData? ikon,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: aktif ? AppColors.hijau : AppColors.latarInput,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (ikon != null) ...[
              Icon(ikon, size: 14, color: aktif ? Colors.white : AppColors.hijau),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: aktif ? FontWeight.bold : FontWeight.normal,
                color: aktif ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final semuaAktif =
        _kategoriDipilih == 'Semua Kategori' && !_filterTerdekat && !_filterUnsika;

    return Scaffold(
      backgroundColor: AppColors.latar,
      appBar: AppBar(
        backgroundColor: AppColors.latar,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Image.asset('assets/icons/logo1.png', fit: BoxFit.contain),
        ),
        title: const Text(
          'Jelajah Barang',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.hijau,
        onRefresh: _ambilBarang,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // KOLOM PENCARIAN DAN TOMBOL FILTER
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _cariController,
                      onChanged: (_) => _ambilBarang(),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.latarInput,
                        hintText: 'Cari rice cooker, buku, kursi, hanger...',
                        prefixIcon: const Icon(Icons.search, color: Colors.grey),
                        suffixIcon: _cariController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _cariController.clear();
                                  _ambilBarang();
                                },
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.hijau, width: 1),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: _bukaMenuFilter,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 48,
                      width: 48,
                      decoration: BoxDecoration(
                        color: semuaAktif ? AppColors.latarInput : AppColors.hijau,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.tune,
                        color: semuaAktif ? AppColors.hijau : Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // BARIS CHIP FILTER HORIZONTAL
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _chipFilter(
                      label: 'Semua Kategori',
                      aktif: semuaAktif,
                      onTap: () {
                        setState(() {
                          _kategoriDipilih = 'Semua Kategori';
                          _filterTerdekat = false;
                          _filterUnsika = false;
                        });
                        _ambilBarang();
                      },
                    ),
                    const SizedBox(width: 8),
                    _chipFilter(
                      label: 'Terdekat (< 2 km)',
                      ikon: Icons.near_me,
                      aktif: _filterTerdekat,
                      onTap: () {
                        setState(() => _filterTerdekat = !_filterTerdekat);
                        _ambilBarang();
                      },
                    ),
                    const SizedBox(width: 8),
                    _chipFilter(
                      label: 'UNSIKA',
                      ikon: Icons.school,
                      aktif: _filterUnsika,
                      onTap: () {
                        setState(() => _filterUnsika = !_filterUnsika);
                        _ambilBarang();
                      },
                    ),
                    for (final kat in _daftarKategori) ...[
                      const SizedBox(width: 8),
                      _chipFilter(
                        label: kat,
                        aktif: _kategoriDipilih == kat,
                        onTap: () {
                          setState(() {
                            _kategoriDipilih =
                                _kategoriDipilih == kat ? 'Semua Kategori' : kat;
                          });
                          _ambilBarang();
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // BANNER SOLIDARITAS KOS
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.handshake, color: AppColors.hijau, size: 24),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Gerakan Solidaritas Kos',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.hijau,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Semua barang 100% hibah gratis antar mahasiswa.',
                            style: TextStyle(fontSize: 11, color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              const Text(
                'Daftar Barang Tersedia',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              // DAFTAR KARTU BARANG DARI DATABASE
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.hijau),
                  ),
                )
              else if (_daftarBarang.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text(
                      'Tidak ada barang yang cocok dengan pencarian/filter.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _daftarBarang.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = _daftarBarang[index];
                    // CEK APAKAH BARANG INI MILIK USER SENDIRI
                    final bool barangMilikSendiri =
                        item['user_id'].toString() == Api.userId;
                    return Container(
                      width: double.infinity,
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
                                child: gambarServer(
                                  (item['gambar'] ?? '').toString(),
                                  lebar: 80,
                                  tinggi: 80,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (item['nama_barang'] ?? '').toString(),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.location_on,
                                          size: 14,
                                          color: Colors.grey,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            '${item['lokasi'] ?? '-'} (${item['jarak_km'] ?? '1.0'} km)',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.person,
                                          size: 14,
                                          color: Colors.grey,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          (item['donatur'] ?? '-').toString(),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 6,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.green.shade50,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            (item['kondisi'] ?? 'Layak Pakai')
                                                .toString(),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.hijau,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.latarInput,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            (item['kategori'] ?? '').toString(),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.black54,
                                            ),
                                          ),
                                        ),
                                      ],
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
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: barangMilikSendiri
                                    ? Colors.grey.shade300
                                    : AppColors.hijau,
                                foregroundColor: barangMilikSendiri
                                    ? Colors.black54
                                    : Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: barangMilikSendiri
                                  ? null
                                  : () => _cekPermintaanDanMinta(item),
                              icon: Icon(
                                barangMilikSendiri
                                    ? Icons.lock_outline
                                    : Icons.volunteer_activism_outlined,
                                size: 16,
                              ),
                              label: Text(
                                barangMilikSendiri
                                    ? 'Barang Milikmu (Tertutup)'
                                    : 'Minta Barang',
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
