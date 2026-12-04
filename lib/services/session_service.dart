import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sapa/api.dart';
import 'package:sapa/services/sapa_api_service.dart';

class SessionService {
  SessionService({FlutterSecureStorage? storage, SapaApiService? api})
    : _storage = storage ?? const FlutterSecureStorage(),
      _api = api ?? sapaApi;

  static const _tokenKey = 'sapa_bearer_token';

  final FlutterSecureStorage _storage;
  final SapaApiService _api;

  Future<bool> restoreSession() async {
    String? token;
    try {
      token = await _storage.read(key: _tokenKey);
    } catch (_) {
      Api.userAktif = null;
      return false;
    }
    if (token == null || token.isEmpty) {
      Api.userAktif = null;
      return false;
    }

    try {
      Api.userAktif = await _api.me(token);
      return true;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        try {
          await clearSession();
        } catch (_) {
          Api.userAktif = null;
        }
      } else {
        Api.userAktif = null;
      }
      return false;
    } catch (_) {
      Api.userAktif = null;
      return false;
    }
  }

  Future<void> saveSession(UserLoginResult result) async {
    await _storage.write(key: _tokenKey, value: result.token);
    Api.userAktif = result.user;
  }

  Future<String?> readToken() => _storage.read(key: _tokenKey);

  Future<void> clearSession() async {
    try {
      await _storage.delete(key: _tokenKey);
    } finally {
      Api.userAktif = null;
    }
  }

  bool get needsIdentityCompletion {
    final user = Api.userAktif;
    if (user == null) return true;
    const requiredFields = ['fakultas', 'prodi', 'nim', 'angkatan', 'area_kos'];
    return requiredFields.any(
      (field) => (user[field] ?? '').toString().trim().isEmpty,
    );
  }

  Future<void> logout() async {
    final token = await readToken();
    try {
      if (token != null && token.isNotEmpty) {
        await _api.logout(token);
      }
    } finally {
      await clearSession();
    }
  }
}

final sessionService = SessionService();
