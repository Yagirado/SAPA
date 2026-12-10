import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:sapa/api.dart';
import 'package:sapa/theme/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

class RequestPage extends StatefulWidget {
  const RequestPage({super.key, this.barangIdFokus});

  final int? barangIdFokus;

  @override
  State<RequestPage> createState() => _RequestPageState();
}

class _RequestPageState extends State<RequestPage> {
  // STATE PERMINTAAN KELUAR (SAYA) DAN MASUK (PEMILIK BARANG)
  List _permintaanSaya = [];
  List _permintaanMasuk = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _ambilSemuaPermintaan();
  }

  // READ: AMBIL DATA PERMINTAAN SAYA DAN PERMINTAAN MASUK
  Future<void> _ambilSemuaPermintaan() async {
    setState(() => _loading = true);
    try {
      final resSaya = await http.get(
        Uri.parse(
          '${Api.baseUrl}/permintaan/list.php?user_id=${Api.userId}&tipe=keluar',
        ),
      );
      final resMasuk = await http.get(
        Uri.parse(
          '${Api.baseUrl}/permintaan/list.php?user_id=${Api.userId}&tipe=masuk',
        ),
      );

      if (mounted) {
        setState(() {
          if (resSaya.statusCode == 200) {
            _permintaanSaya = jsonDecode(resSaya.body);
          }
          if (resMasuk.statusCode == 200) {
            _permintaanMasuk = jsonDecode(resMasuk.body);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal memuat data permintaan dari Laragon'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // UPDATE PEMINTA: UBAH ALASAN DAN NOMOR WA
  void _editPermintaan(Map item) {
    final alasanCtrl = TextEditingController(
      text: (item['alasan'] ?? '').toString(),
    );
    final waCtrl = TextEditingController(
      text: (item['no_wa'] ?? '').toString(),
    );

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: Text(
            'Ubah Permintaan\n${item['nama_barang']}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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
                try {
                  final res = await http.post(
                    Uri.parse('${Api.baseUrl}/permintaan/update.php'),
                    body: {
                      'aksi': 'edit',
                      'id': item['id'].toString(),
                      'alasan': alasanCtrl.text.trim(),
                      'no_wa': waCtrl.text.trim(),
                    },
                  );
                  final hasil = jsonDecode(res.body);

                  if (!mounted || !ctx.mounted) return;
                  Navigator.pop(ctx);
                  _ambilSemuaPermintaan();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(hasil['pesan'] ?? 'Permintaan diperbarui!'),
                      backgroundColor: AppColors.hijau,
                    ),
                  );
                } catch (_) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Gagal memperbarui permintaan'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  // UPDATE PEMILIK BARANG: SETUJUI ATAU TOLAK PERMINTAAN MASUK
  Future<void> _ubahStatusMasuk(Map item, String statusBaru) async {
    try {
      final res = await http.post(
        Uri.parse('${Api.baseUrl}/permintaan/update.php'),
        body: {
          'aksi': 'status',
          'id': item['id'].toString(),
          'status': statusBaru,
        },
      );
      final hasil = jsonDecode(res.body);

      if (!mounted) return;
      _ambilSemuaPermintaan();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(hasil['pesan'] ?? 'Status diperbarui'),
          backgroundColor: statusBaru == 'Disetujui'
              ? AppColors.hijau
              : Colors.red,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memperbarui status'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // DELETE: BATALKAN PERMINTAAN SAYA
  void _hapusPermintaan(Map item) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: const Text('Batalkan Permintaan?'),
          content: Text(
            'Apakah kamu yakin ingin membatalkan permintaan "${item['nama_barang']}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tidak', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                try {
                  final res = await http.post(
                    Uri.parse('${Api.baseUrl}/permintaan/delete.php'),
                    body: {'id': item['id'].toString()},
                  );
                  final hasil = jsonDecode(res.body);

                  if (!mounted || !ctx.mounted) return;
                  Navigator.pop(ctx);
                  _ambilSemuaPermintaan();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(hasil['pesan'] ?? 'Permintaan dibatalkan!'),
                      backgroundColor: Colors.red,
                    ),
                  );
                } catch (_) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Gagal menghapus permintaan'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Ya, Batalkan'),
            ),
          ],
        );
      },
    );
  }

  // BADGE STATUS PERMINTAAN
  Widget _badgeStatus(String status) {
    final disetujui = status == 'Disetujui';
    final ditolak = status == 'Ditolak';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: disetujui
            ? Colors.green.shade50
            : ditolak
            ? Colors.red.shade50
            : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: disetujui
              ? AppColors.hijau
              : ditolak
              ? Colors.red.shade700
              : Colors.orange.shade800,
        ),
      ),
    );
  }

  String? _nomorWhatsAppInternasional(String? nomorMentah) {
    var nomor = (nomorMentah ?? '').replaceAll(RegExp(r'\D'), '');
    if (nomor.startsWith('00')) {
      nomor = nomor.substring(2);
    } else if (nomor.startsWith('0')) {
      nomor = '62${nomor.substring(1)}';
    } else if (nomor.startsWith('8')) {
      nomor = '62$nomor';
    }

    if (nomor.length < 10 || nomor.length > 15) return null;
    return nomor;
  }

  Future<void> _bukaWhatsAppPemilik(Map item) async {
    final nomor = _nomorWhatsAppInternasional(
      item['no_wa_pemilik']?.toString(),
    );
    if (nomor == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nomor WhatsApp pemilik belum tersedia.')),
      );
      return;
    }

    final namaBarang = (item['nama_barang'] ?? 'barang').toString();
    final uri = Uri.https('wa.me', '/$nomor', {
      'text':
          'Halo, saya mengajukan permintaan untuk $namaBarang. Apakah bisa kita koordinasi?',
    });

    try {
      final berhasil = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!berhasil && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka WhatsApp.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka WhatsApp.')),
      );
    }
  }

  // TAMPILAN TAB 1: PERMINTAAN SAYA (PEMINTA)
  Widget _tabPermintaanSaya() {
    if (_permintaanSaya.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 150),
          Center(
            child: Column(
              children: [
                Icon(Icons.inbox_outlined, size: 64, color: Colors.grey),
                SizedBox(height: 12),
                Text(
                  'Belum ada permintaan yang kamu ajukan',
                  style: TextStyle(fontSize: 15, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final permintaan = List.of(_permintaanSaya);
    final barangIdFokus = widget.barangIdFokus;
    if (barangIdFokus != null) {
      permintaan.sort((a, b) {
        final aFokus = a['barang_id']?.toString() == barangIdFokus.toString();
        final bFokus = b['barang_id']?.toString() == barangIdFokus.toString();
        if (aFokus == bFokus) return 0;
        return aFokus ? -1 : 1;
      });
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: permintaan.length,
      itemBuilder: (context, index) {
        final item = permintaan[index];
        final isFokus =
            barangIdFokus != null &&
            item['barang_id']?.toString() == barangIdFokus.toString();
        final status = (item['status'] ?? 'Menunggu').toString();

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isFokus ? Colors.green.shade50 : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: isFokus
                ? Border.all(color: AppColors.hijau, width: 1.5)
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      (item['nama_barang'] ?? '').toString(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _badgeStatus(status),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 15,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Pemilik: ${item['nama_donatur'] ?? '-'}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.help_outline, size: 15, color: Colors.grey),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      (item['alasan'] ?? '').toString(),
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.phone, size: 15, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text(
                    'WA Kamu: ${item['no_wa'] ?? '-'}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
              if (status == 'Disetujui') ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25D366),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _bukaWhatsAppPemilik(item),
                    icon: const Icon(Icons.chat),
                    label: const Text('Chat via WhatsApp'),
                  ),
                ),
              ],
              if (status == 'Menunggu') ...[
                const Divider(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _editPermintaan(item),
                      icon: const Icon(
                        Icons.edit,
                        size: 16,
                        color: AppColors.hijau,
                      ),
                      label: const Text(
                        'Ubah',
                        style: TextStyle(fontSize: 12, color: AppColors.hijau),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () => _hapusPermintaan(item),
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 16,
                        color: Colors.red,
                      ),
                      label: const Text(
                        'Batalkan',
                        style: TextStyle(fontSize: 12, color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  // TAMPILAN TAB 2: PERMINTAAN MASUK (PEMILIK BARANG)
  Widget _tabPermintaanMasuk() {
    if (_permintaanMasuk.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 150),
          Center(
            child: Column(
              children: [
                Icon(
                  Icons.mark_email_read_outlined,
                  size: 64,
                  color: Colors.grey,
                ),
                SizedBox(height: 12),
                Text(
                  'Belum ada permintaan masuk untuk barangmu',
                  style: TextStyle(fontSize: 15, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _permintaanMasuk.length,
      itemBuilder: (context, index) {
        final item = _permintaanMasuk[index];
        final status = (item['status'] ?? 'Menunggu').toString();

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      (item['nama_barang'] ?? '').toString(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _badgeStatus(status),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.person, size: 15, color: AppColors.hijau),
                  const SizedBox(width: 6),
                  Text(
                    'Peminta: ${item['nama_peminta'] ?? '-'}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.hijau,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.help_outline, size: 15, color: Colors.grey),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      (item['alasan'] ?? '').toString(),
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.phone, size: 15, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text(
                    'WA Peminta: ${item['no_wa'] ?? '-'}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
              if (status == 'Menunggu') ...[
                const Divider(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                        ),
                        onPressed: () => _ubahStatusMasuk(item, 'Ditolak'),
                        icon: const Icon(Icons.close, size: 16),
                        label: const Text('Tolak'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.hijau,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => _ubahStatusMasuk(item, 'Disetujui'),
                        icon: const Icon(Icons.check, size: 16),
                        label: const Text('Setujui'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.latar,
        appBar: AppBar(
          backgroundColor: AppColors.latar,
          elevation: 0,
          leading: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Image.asset('assets/icons/logo1.png', fit: BoxFit.contain),
          ),
          title: const Text(
            'Permintaan',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: 'Muat Ulang',
              onPressed: _ambilSemuaPermintaan,
              icon: const Icon(Icons.refresh, color: AppColors.hijau),
            ),
          ],
          bottom: const TabBar(
            labelColor: AppColors.hijau,
            unselectedLabelColor: Colors.grey,
            indicatorColor: AppColors.hijau,
            tabs: [
              Tab(text: 'Permintaan Saya'),
              Tab(text: 'Permintaan Masuk'),
            ],
          ),
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.hijau),
              )
            : TabBarView(
                children: [
                  RefreshIndicator(
                    color: AppColors.hijau,
                    onRefresh: _ambilSemuaPermintaan,
                    child: _tabPermintaanSaya(),
                  ),
                  RefreshIndicator(
                    color: AppColors.hijau,
                    onRefresh: _ambilSemuaPermintaan,
                    child: _tabPermintaanMasuk(),
                  ),
                ],
              ),
      ),
    );
  }
}
