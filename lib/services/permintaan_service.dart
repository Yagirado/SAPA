import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sapa/api.dart';

Future<bool> sudahAdaPermintaanBarang(int barangId) async {
  final uri = Uri.parse('${Api.baseUrl}/permintaan/list.php')
      .replace(queryParameters: {'user_id': Api.userId, 'tipe': 'keluar'});
  final response = await http.get(uri);
  if (response.statusCode != 200) {
    throw const FormatException('Permintaan gagal dimuat');
  }

  final dynamic data = jsonDecode(response.body);
  if (data is! List) {
    throw const FormatException('Format permintaan tidak valid');
  }

  return data.any(
    (item) =>
        item is Map && item['barang_id']?.toString() == barangId.toString(),
  );
}
