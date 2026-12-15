import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../auth/secret_store.dart';
import 'models.dart';

/// Operaciones de identidad y negocio que usa la app. Abstracta para poder simularla en pruebas.
abstract class AuthApi {
  Future<int> requestOtp(String phoneE164);
  Future<VerifyResult> verify(String phoneE164, String code, DeviceInfo device);
  Future<MeInfo> me();
  Future<void> updateName(String fullName);
  Future<BusinessSession> createBusiness({
    required String id,
    required String name,
    required String businessType,
    required DeviceInfo device,
  });
  Future<BusinessSession> switchBusiness(String businessId, DeviceInfo device);
  Future<void> setServerPin(String pin);
  Future<void> logout();
  Future<bool> hasSession();
  Future<String?> activeBusinessId();
}

/// Implementación HTTP contra la API de MiNegocio.
///
/// Guarda los tokens en el [SecretStore]. Si el token de acceso venció, lo renueva una vez con el
/// de refresco y repite la petición; si no se puede, borra la sesión y avisa con
/// `auth.session_expired`.
class HttpAuthApi implements AuthApi {
  HttpAuthApi({
    required this.baseUrl,
    required this.store,
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final SecretStore store;
  final http.Client _client;
  final Duration timeout;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  /// Petición autenticada genérica (la usa el cliente de sincronización). Renueva el token si venció.
  Future<Map<String, dynamic>?> request(String method, String path, {Object? body}) =>
      _send(method, path, body: body);

  Future<Map<String, dynamic>?> _send(
    String method,
    String path, {
    Object? body,
    bool auth = true,
    bool retried = false,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json', 'Accept': 'application/json'};
    if (auth) {
      final token = await store.read(SecretKeys.accessToken);
      if (token == null) throw ApiException(status: 401, code: 'auth.required');
      headers['Authorization'] = 'Bearer $token';
    }
    final request = http.Request(method, _uri(path))..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);

    http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request).timeout(timeout));
    } on SocketException {
      throw ApiException.network();
    } on TimeoutException {
      throw ApiException.network();
    } on http.ClientException {
      throw ApiException.network();
    }

    if (response.statusCode == 401 && auth && !retried) {
      final problem = _problem(response);
      if (problem.code == 'auth.token_invalid' && await _refresh()) {
        return _send(method, path, body: body, auth: auth, retried: true);
      }
      throw problem;
    }
    if (response.statusCode >= 400) throw _problem(response);
    if (response.body.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  ApiException _problem(http.Response r) {
    try {
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      return ApiException(
        status: r.statusCode,
        code: (j['code'] as String?) ?? 'http.${r.statusCode}',
        title: j['title'] as String?,
        userMessage: j['user_message'] as String?,
        extra: j,
      );
    } on FormatException {
      return ApiException(status: r.statusCode, code: 'http.${r.statusCode}');
    }
  }

  Future<bool> _refresh() async {
    final refresh = await store.read(SecretKeys.refreshToken);
    if (refresh == null) return false;
    try {
      final j = await _send('POST', '/v1/auth/refresh', body: {'refresh_token': refresh}, auth: false);
      await _saveTokens(Tokens.fromJson(j!));
      return true;
    } on ApiException catch (e) {
      if (e.code != 'network.unavailable') await _clearTokens();
      return false;
    }
  }

  Future<void> _saveTokens(Tokens t) async {
    await store.write(SecretKeys.accessToken, t.accessToken);
    await store.write(SecretKeys.refreshToken, t.refreshToken);
    if (t.businessId != null) {
      await store.write(_activeBusinessKey, t.businessId!);
    } else {
      await store.delete(_activeBusinessKey);
    }
  }

  static const _activeBusinessKey = 'active_business_id';

  Future<void> _clearTokens() async {
    await store.delete(SecretKeys.accessToken);
    await store.delete(SecretKeys.refreshToken);
    await store.delete(_activeBusinessKey);
  }

  @override
  Future<bool> hasSession() async => await store.read(SecretKeys.refreshToken) != null;

  @override
  Future<String?> activeBusinessId() => store.read(_activeBusinessKey);

  @override
  Future<int> requestOtp(String phoneE164) async {
    final j = await _send(
      'POST',
      '/v1/auth/otp',
      body: {'phone_e164': phoneE164, 'channel': 'whatsapp'},
      auth: false,
    );
    return j!['expires_in_seconds'] as int;
  }

  @override
  Future<VerifyResult> verify(String phoneE164, String code, DeviceInfo device) async {
    final j = await _send(
      'POST',
      '/v1/auth/verify',
      body: {'phone_e164': phoneE164, 'code': code, 'device': device.toJson()},
      auth: false,
    );
    await _saveTokens(Tokens.fromJson(j!['tokens'] as Map<String, dynamic>));
    final user = j['user'] as Map<String, dynamic>;
    return VerifyResult(
      userId: user['id'] as String,
      fullName: user['full_name'] as String,
      isNewUser: j['is_new_user'] as bool,
    );
  }

  @override
  Future<MeInfo> me() async => MeInfo.fromJson((await _send('GET', '/v1/me'))!);

  @override
  Future<void> updateName(String fullName) async {
    await _send('PATCH', '/v1/me', body: {'full_name': fullName});
  }

  @override
  Future<BusinessSession> createBusiness({
    required String id,
    required String name,
    required String businessType,
    required DeviceInfo device,
  }) async {
    final j = await _send(
      'POST',
      '/v1/businesses',
      body: {'id': id, 'name': name, 'business_type': businessType, 'device': device.toJson()},
    );
    await _saveTokens(Tokens.fromJson(j!['tokens'] as Map<String, dynamic>));
    return BusinessSession.fromJson(j);
  }

  @override
  Future<BusinessSession> switchBusiness(String businessId, DeviceInfo device) async {
    final j = await _send(
      'POST',
      '/v1/auth/switch-business',
      body: {'business_id': businessId, 'device': device.toJson()},
    );
    await _saveTokens(Tokens.fromJson(j!['tokens'] as Map<String, dynamic>));
    return BusinessSession.fromJson(j);
  }

  @override
  Future<void> setServerPin(String pin) async {
    await _send('PUT', '/v1/membership/pin', body: {'pin': pin});
  }

  @override
  Future<void> logout() async {
    try {
      await _send('POST', '/v1/auth/logout');
    } on ApiException {
      // Sin conexión o sesión ya vencida: igual se borra la sesión local.
    } finally {
      await _clearTokens();
    }
  }
}
