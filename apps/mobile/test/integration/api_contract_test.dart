@Tags(['integration'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:minegocio/core/ids.dart';
import 'package:minegocio/data/api/auth_api.dart';
import 'package:minegocio/data/api/models.dart';
import 'package:minegocio/data/auth/secret_store.dart';

/// Contrato real entre la app y la API: usa el `HttpAuthApi` de la app contra un servidor vivo.
/// Se ejecuta con `tools/e2e_api_contract.sh`, que levanta la API con una base temporal.
/// Sin `MINEGOCIO_E2E_API`, se omite.
void main() {
  final base = Platform.environment['MINEGOCIO_E2E_API'];
  final skip = base == null ? 'MINEGOCIO_E2E_API no definido (usar tools/e2e_api_contract.sh)' : null;

  String randomPhone() => '+519${Random().nextInt(90000000) + 10000000}';

  Future<String> devCode(String phone) async {
    final r = await http.get(Uri.parse('$base/v1/dev/otp?phone_e164=${Uri.encodeQueryComponent(phone)}'));
    expect(r.statusCode, 200, reason: r.body);
    return (jsonDecode(r.body) as Map<String, dynamic>)['code'] as String;
  }

  test('primer uso completo contra la API real', () async {
    final store = MemorySecretStore();
    final api = HttpAuthApi(baseUrl: base!, store: store);
    final device = DeviceInfo(installId: await installIdOf(store), appVersion: '0.1.0-e2e');
    final phone = randomPhone();

    expect(await api.requestOtp(phone), 300);

    // Código incorrecto: error tipado con el mensaje del servidor.
    await expectLater(
      api.verify(phone, '000000', device),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'auth.otp_invalid')),
    );

    final verified = await api.verify(phone, await devCode(phone), device);
    expect(verified.isNewUser, isTrue);
    expect(await api.hasSession(), isTrue);

    await api.updateName('Rosa E2E');
    final me = await api.me();
    expect(me.fullName, 'Rosa E2E');
    expect(me.memberships, isEmpty);

    final businessId = newId();
    final session = await api.createBusiness(
      id: businessId,
      name: 'Bodega E2E',
      businessType: 'bodega',
      device: device,
    );
    expect(session.businessId, businessId);
    expect(session.roleCode, 'owner');
    expect(session.deviceCode, 1);
    expect(await api.activeBusinessId(), businessId);

    // PIN trivial rechazado por el servidor; PIN válido aceptado.
    await expectLater(
      api.setServerPin('1234'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'validation.invalid')),
    );
    await api.setServerPin('2580');
    expect((await api.me()).memberships.single.hasPin, isTrue);

    // Token de acceso vencido o dañado: la app renueva con el refresh y repite la petición.
    await store.write(SecretKeys.accessToken, 'token.vencido.simulado');
    final again = await api.me();
    expect(again.memberships.single.businessId, businessId);
    expect(await store.read(SecretKeys.accessToken), isNot('token.vencido.simulado'));

    // Cerrar sesión invalida el refresh en el servidor.
    final oldRefresh = (await store.read(SecretKeys.refreshToken))!;
    await api.logout();
    expect(await api.hasSession(), isFalse);
    final r = await http.post(
      Uri.parse('$base/v1/auth/refresh'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'refresh_token': oldRefresh}),
    );
    expect(r.statusCode, 401);
  }, skip: skip);

  test('la vendedora se une con un código de invitación', () async {
    final ownerStore = MemorySecretStore();
    final owner = HttpAuthApi(baseUrl: base!, store: ownerStore);
    final ownerDevice = DeviceInfo(installId: await installIdOf(ownerStore));
    final ownerPhone = randomPhone();
    await owner.requestOtp(ownerPhone);
    await owner.verify(ownerPhone, await devCode(ownerPhone), ownerDevice);
    final biz = await owner.createBusiness(
      id: newId(),
      name: 'Bodega Familia',
      businessType: 'bodega',
      device: ownerDevice,
    );

    final invite = await http.post(
      Uri.parse('$base/v1/members/invitations'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await ownerStore.read(SecretKeys.accessToken)}',
      },
      body: jsonEncode({'role_code': 'cashier'}),
    );
    expect(invite.statusCode, 201, reason: invite.body);
    final code = (jsonDecode(invite.body) as Map<String, dynamic>)['code'] as String;

    final store = MemorySecretStore();
    final api = HttpAuthApi(baseUrl: base, store: store);
    final device = DeviceInfo(installId: await installIdOf(store));
    final phone = randomPhone();
    await api.requestOtp(phone);
    await api.verify(phone, await devCode(phone), device);
    final accept = await http.post(
      Uri.parse('$base/v1/invitations/accept'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await store.read(SecretKeys.accessToken)}',
      },
      body: jsonEncode({'code': code}),
    );
    expect(accept.statusCode, 200, reason: accept.body);

    final me = await api.me();
    expect(me.activeMemberships.single.roleCode, 'cashier');
    final session = await api.switchBusiness(biz.businessId, device);
    expect(session.roleCode, 'cashier');
    expect(session.deviceCode, 2);
  }, skip: skip);
}
