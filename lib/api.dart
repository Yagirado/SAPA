import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// KONFIGURASI SERVER LARAGON DAN SESI USER AKTIF
class Api {
  static Map<String, dynamic>? userAktif;
  static const _configuredBaseUrl = String.fromEnvironment('SAPA_API_BASE_URL');

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      return _configuredBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      // ALAMAT OTOMATIS ANDROID EMULATOR KE LOCALHOST LAPTOP
      return 'http://10.0.2.2/sapa/backend/sapa_api';
    }
    // ALAMAT UNTUK CHROME ATAU WINDOWS DESKTOP
    return 'http://localhost/sapa/backend/sapa_api';
  }

  static String get urlGambar => '$baseUrl/images';

  static String urlGambarFile(String namaFile) =>
      '$baseUrl/image.php?file=${Uri.encodeQueryComponent(namaFile)}';

  static String urlFotoProfil(String namaFile) =>
      '$baseUrl/profile_photo.php?file=${Uri.encodeQueryComponent(namaFile)}';

  // DATA USER LOGIN SAAT INI
  static String get userId => (userAktif?['id'] ?? 1).toString();
  static String get namaUser =>
      (userAktif?['nama'] ?? 'Albert Von Fahri Vernandez').toString();
  static String get namaPanggilan => namaUser.trim().split(' ').first;
  static String get emailUser =>
      (userAktif?['email'] ?? 'nando@unsika.ac.id').toString();
  static String get waUser => (userAktif?['no_wa'] ?? '').toString();
  static String get lokasiUser {
    final area = (userAktif?['area_kos'] ?? '').toString().trim();
    return area.isNotEmpty ? area : 'Adiarsa, Dekat Kampus UNSIKA';
  }

  static String get kampusUser {
    final kmp = (userAktif?['kampus'] ?? '').toString().trim();
    return kmp.isNotEmpty ? kmp : 'UNSIKA';
  }

  static String get fotoUser {
    final ft = (userAktif?['foto'] ?? '').toString().trim();
    return ft.isNotEmpty ? ft : 'fahri.png';
  }
}

// WIDGET TAMPIL GAMBAR DARI SERVER LARAGON DENGAN CADANGAN LOKAL
Widget gambarServer(String namaFile, {double lebar = 80, double tinggi = 80}) {
  final bersih = namaFile.replaceFirst('assets/images/', '').trim();
  if (bersih.isEmpty) {
    return Container(
      width: lebar,
      height: tinggi,
      color: Colors.grey.shade200,
      child: const Icon(Icons.image_outlined, color: Colors.grey),
    );
  }

  return Image.network(
    Api.urlGambarFile(bersih),
    width: lebar,
    height: tinggi,
    fit: BoxFit.cover,
    errorBuilder: (context, error, stackTrace) {
      return Image.asset(
        'assets/images/$bersih',
        width: lebar,
        height: tinggi,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: lebar,
            height: tinggi,
            color: Colors.grey.shade200,
            child: const Icon(Icons.broken_image_outlined, color: Colors.grey),
          );
        },
      );
    },
  );
}
