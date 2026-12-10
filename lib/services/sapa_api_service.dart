import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:sapa/api.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int? statusCode;
  final String message;

  @override
  String toString() => message;
}

class UserLoginResult {
  const UserLoginResult({required this.token, required this.user});

  final String token;
  final Map<String, dynamic> user;
}

class SapaApiService {
  SapaApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _timeout = Duration(seconds: 20);

  Uri _endpoint(String path) => Uri.parse('${Api.baseUrl}/$path');

  Future<List<Map<String, dynamic>>> listBarang({String? kategori}) async {
    try {
      final endpoint = _endpoint('barang/list.php');
      final uri = kategori == null
          ? endpoint
          : endpoint.replace(queryParameters: {'kategori': kategori});
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(response.statusCode, 'Gagal memuat barang');
      }
      final data = jsonDecode(response.body);
      if (data is! List) {
        throw ApiException(response.statusCode, 'Format daftar barang tidak valid');
      }
      return data
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(null, 'Koneksi ke server timeout');
    } catch (_) {
      throw const ApiException(null, 'Tidak dapat memuat barang');
    }
  }

  Future<List<Map<String, dynamic>>> listKategori() async {
    try {
      final response = await _client.get(_endpoint('kategori/list.php'));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(response.statusCode, 'Gagal memuat kategori');
      }
      final data = jsonDecode(response.body);
      if (data is! List) {
        throw ApiException(response.statusCode, 'Format kategori tidak valid');
      }
      return data
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(null, 'Tidak dapat memuat kategori');
    }
  }

  Future<Map<String, dynamic>> createBarang({
    required Map<String, String> fields,
    required XFile foto,
  }) async {
    try {
      final request = http.MultipartRequest('POST', _endpoint('barang/create.php'))
        ..fields.addAll(fields);
      request.files.add(http.MultipartFile.fromBytes(
        'image',
        await foto.readAsBytes(),
        filename: foto.name.isNotEmpty ? foto.name : 'donasi.jpg',
      ));
      final streamed = await _client.send(request).timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic>) {
        throw ApiException(response.statusCode, 'Format respons server tidak valid');
      }
      if (response.statusCode < 200 || response.statusCode >= 300 ||
          data['sukses'] != true) {
        final pesan = data['pesan'];
        throw ApiException(
          response.statusCode,
          pesan is String ? pesan : 'Gagal membagikan donasi',
        );
      }
      return data;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(null, 'Koneksi ke server timeout');
    } catch (_) {
      throw const ApiException(null, 'Tidak dapat mengirim donasi ke server');
    }
  }

  Future<void> register({
    required String nama,
    required String email,
    required String noWa,
    required String password,
  }) async {
    await _postJson('users/register.php', {
      'nama': nama,
      'email': email,
      'no_wa': noWa,
      'password': password,
    });
  }

  Future<UserLoginResult> login({
    required String email,
    required String password,
  }) async {
    final payload = await _postJson('users/login.php', {
      'email': email,
      'password': password,
    });
    final data = payload['data'];
    if (data is! Map<String, dynamic> ||
        data['token'] is! String ||
        data['user'] is! Map<String, dynamic>) {
      throw const ApiException(null, 'Format respons server tidak valid');
    }

    return UserLoginResult(
      token: data['token'] as String,
      user: Map<String, dynamic>.from(data['user'] as Map<String, dynamic>),
    );
  }

  Future<Map<String, dynamic>> me(String token) async {
    final payload = await _get('users/me.php', token: token);
    final user = (payload['data'] as Map<String, dynamic>?)?['user'];
    if (user is! Map<String, dynamic>) {
      throw const ApiException(null, 'Format respons profil tidak valid');
    }
    return Map<String, dynamic>.from(user);
  }

  Future<Map<String, dynamic>> updateProfile(
    String token,
    Map<String, String> fields, {
    XFile? foto,
  }) async {
    final payload = foto == null
        ? await _postJson('users/update.php', fields, token: token)
        : await _postMultipart('users/update.php', fields, token, foto);
    final user = (payload['data'] as Map<String, dynamic>?)?['user'];
    if (user is! Map<String, dynamic>) {
      throw const ApiException(null, 'Format respons profil tidak valid');
    }
    return Map<String, dynamic>.from(user);
  }

  Future<void> logout(String token) async {
    await _postJson('users/logout.php', const {}, token: token);
  }

  Future<void> deleteAccount(String token) async {
    await _postJson('users/delete.php', const {}, token: token);
  }

  Future<Map<String, dynamic>> _get(
    String path, {
    required String token,
  }) async {
    try {
      final response = await _client
          .get(_endpoint(path), headers: {'Authorization': 'Bearer $token'})
          .timeout(_timeout);
      return _decodeResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(null, 'Koneksi ke server timeout');
    } catch (_) {
      throw const ApiException(null, 'Tidak dapat terhubung ke server SAPA');
    }
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, String> body, {
    String? token,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) headers['Authorization'] = 'Bearer $token';

    try {
      final response = await _client
          .post(_endpoint(path), headers: headers, body: jsonEncode(body))
          .timeout(_timeout);
      return _decodeResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(null, 'Koneksi ke server timeout');
    } catch (_) {
      throw const ApiException(null, 'Tidak dapat terhubung ke server SAPA');
    }
  }

  Future<Map<String, dynamic>> _postMultipart(
    String path,
    Map<String, String> fields,
    String token,
    XFile foto,
  ) async {
    try {
      final request = http.MultipartRequest('POST', _endpoint(path))
        ..headers['Authorization'] = 'Bearer $token'
        ..fields.addAll(fields);
      request.files.add(
        http.MultipartFile.fromBytes(
          'foto',
          await foto.readAsBytes(),
          filename: foto.name,
        ),
      );
      final streamedResponse = await _client.send(request).timeout(_timeout);
      final response = await http.Response.fromStream(streamedResponse);
      return _decodeResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(null, 'Koneksi ke server timeout');
    } catch (_) {
      throw const ApiException(null, 'Tidak dapat mengirim foto ke server');
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw ApiException(
        response.statusCode,
        'Format respons server tidak valid',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw ApiException(
        response.statusCode,
        'Format respons server tidak valid',
      );
    }

    final isSuccessful =
        response.statusCode >= 200 &&
        response.statusCode < 300 &&
        decoded['sukses'] == true;
    if (!isSuccessful) {
      final message = decoded['pesan'];
      throw ApiException(
        response.statusCode,
        message is String && message.isNotEmpty
            ? message
            : 'Permintaan ke server gagal',
      );
    }
    return decoded;
  }
}

final sapaApi = SapaApiService();
