import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:sapa/api.dart';
import 'package:sapa/services/permintaan_service.dart';
import 'package:sapa/theme/app_colors.dart';

class DetailPage extends StatelessWidget {
  final int barangId;
  final ValueChanged<int> onOpenRequests;
  final String gambar;
  final String judul;
  final String lokasi;
  final String jarak;
  final String kondisi;
  final String cerita;
  final String donatur;

  const DetailPage({
    super.key,
    required this.barangId,
    required this.onOpenRequests,
    required this.gambar,
    required this.judul,
    required this.lokasi,
    required this.jarak,
    required this.kondisi,
    required this.cerita,
    required this.donatur,
  });

  Future<void> _tampilkanFormMinta(BuildContext context) async {
    final alasanCtrl = TextEditingController();
    final waCtrl = TextEditingController(text: Api.waUser);
    var sedangMengirim = false;

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (dialogContext, setDialogState) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: Text(
                'Minta $judul',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Alasan Membutuhkan:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    SizedBox(height: 6),
                    TextField(
                      controller: alasanCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'Contoh: Butuh untuk masak di kosan...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Nomor WhatsApp:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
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
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.hijau,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: sedangMengirim
                      ? null
                      : () async {
                          final alasan = alasanCtrl.text.trim();
                          final noWa = waCtrl.text.trim();
                          if (alasan.isEmpty || noWa.isEmpty) {
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Alasan dan Nomor WA wajib diisi!',
                                ),
                              ),
                            );
                            return;
                          }

                          setDialogState(() => sedangMengirim = true);
                          try {
                            final response = await http.post(
                              Uri.parse('${Api.baseUrl}/permintaan/create.php'),
                              body: {
                                'user_id': Api.userId,
                                'barang_id': barangId.toString(),
                                'nama_barang': judul,
                                'alasan': alasan,
                                'no_wa': noWa,
                              },
                            );
                            final hasil = jsonDecode(response.body);
                            if (!context.mounted || !dialogContext.mounted) {
                              return;
                            }

                            if (response.statusCode >= 200 &&
                                response.statusCode < 300 &&
                                hasil is Map &&
                                hasil['sukses'] == true) {
                              Navigator.pop(dialogContext);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    hasil['pesan']?.toString() ?? 'Permintaan berhasil dikirim. Cek tab Permintaan.',
                                  ),
                                  backgroundColor: AppColors.hijau,
                                ),
                              );
                            } else {
                              setDialogState(() => sedangMengirim = false);
                              ScaffoldMessenger.of(dialogContext).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    hasil is Map && hasil['pesan'] is String
                                        ? hasil['pesan'] as String
                                        : 'Gagal mengirim permintaan ke server',
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          } catch (_) {
                            if (!dialogContext.mounted) return;
                            setDialogState(() => sedangMengirim = false);
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Gagal mengirim permintaan ke server',
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                  child: Text(
                    sedangMengirim ? 'Mengirim...' : 'Kirim Permintaan',
                  ),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      alasanCtrl.dispose();
      waCtrl.dispose();
    }
  }

  Future<void> _cekPermintaanDanMinta(BuildContext context) async {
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
      if (!context.mounted) return;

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
        Navigator.of(context).pop();
        onOpenRequests(barangId);
        return;
      }

      await _tampilkanFormMinta(context);
    } catch (_) {
      if (!context.mounted) return;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.latar,
      appBar: AppBar(
        backgroundColor: AppColors.latar,
        elevation: 0,
        title: const Text(
          'Detail Barang',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: gambarServer(gambar, lebar: double.infinity, tinggi: 250),
            ),
            const SizedBox(height: 16),

            Text(
              judul,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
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
            const SizedBox(height: 16),

            Row(
              children: [
                const Icon(Icons.location_on, size: 18, color: AppColors.hijau),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '$lokasi • $jarak',
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            const Text(
              'Cerita Barang',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(cerita, style: const TextStyle(fontSize: 13, height: 1.5)),
            const SizedBox(height: 16),

            const Text(
              'Donatur',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.person, size: 18, color: Colors.grey),
                const SizedBox(width: 6),
                Text(donatur, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ],
        ),
      ),

      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.hijau,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => _cekPermintaanDanMinta(context),
            child: const Text('Saya Membutuhkan Ini'),
          ),
        ),
      ),
    );
  }
}
