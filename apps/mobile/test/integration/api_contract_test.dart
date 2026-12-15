@Tags(['integration'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:minegocio/core/ids.dart';
import 'package:minegocio/data/api/auth_api.dart';
import 'package:minegocio/data/api/models.dart';
import 'package:minegocio/data/auth/secret_store.dart';
import 'package:minegocio/data/catalog_repository.dart';
import 'package:minegocio/data/db/database.dart';
import 'package:minegocio/data/operations_repository.dart';
import 'package:minegocio/data/sales_repository.dart';
import 'package:minegocio/data/sync/sync_engine.dart';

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

  test('dos celulares venden y sincronizan con la API real (SyncEngine de la app)', () async {
    // --- Celular de la dueña ---
    final ownerStore = MemorySecretStore();
    final ownerApi = HttpAuthApi(baseUrl: base!, store: ownerStore);
    final ownerDevice = DeviceInfo(installId: await installIdOf(ownerStore));
    final ownerPhone = randomPhone();
    await ownerApi.requestOtp(ownerPhone);
    await ownerApi.verify(ownerPhone, await devCode(ownerPhone), ownerDevice);
    final biz = await ownerApi.createBusiness(
      id: newId(),
      name: 'Bodega Sync',
      businessType: 'bodega',
      device: ownerDevice,
    );
    final ownerDb = AppDatabase(NativeDatabase.memory());
    await ownerDb.setState('device_code', '${biz.deviceCode}');
    await ownerDb.setState('device_id', biz.deviceId!);
    final ownerEngine = SyncEngine(db: ownerDb, gateway: HttpSyncGateway(ownerApi));

    final gaseosa = await CatalogRepository(ownerDb)
        .createProduct(name: 'Gaseosa', price: '2.50', initialStock: '10');
    final cash = await SalesRepository(ownerDb).completeSale(
      [
        CartLine(
          variantId: gaseosa.variantId,
          description: 'Gaseosa',
          quantity: Decimal.parse('4'),
          unitPrice: gaseosa.price,
          tracksStock: true,
        ),
      ],
      [PaymentInput(method: 'cash', amount: Decimal.parse('10.00'), tendered: Decimal.parse('20.00'))],
    );
    expect(cash.localNumber, 'D001-000001');

    final first = await ownerEngine.syncNow();
    expect(first.ok, isTrue, reason: '$first');
    expect(
      first.accepted,
      2,
      reason: 'el servidor aceptó el producto y la venta tal como los calculó la app',
    );
    expect(await ownerDb.unsyncedCount(), 0);
    expect((await CatalogRepository(ownerDb).products()).single.stock, Decimal.parse('6'));

    // --- Celular de la vendedora (invitada) ---
    final invite = await http.post(
      Uri.parse('$base/v1/members/invitations'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await ownerStore.read(SecretKeys.accessToken)}',
      },
      body: jsonEncode({'role_code': 'cashier'}),
    );
    final code = (jsonDecode(invite.body) as Map<String, dynamic>)['code'] as String;
    final cashierStore = MemorySecretStore();
    final cashierApi = HttpAuthApi(baseUrl: base, store: cashierStore);
    final cashierDevice = DeviceInfo(installId: await installIdOf(cashierStore));
    final cashierPhone = randomPhone();
    await cashierApi.requestOtp(cashierPhone);
    await cashierApi.verify(cashierPhone, await devCode(cashierPhone), cashierDevice);
    await http.post(
      Uri.parse('$base/v1/invitations/accept'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await cashierStore.read(SecretKeys.accessToken)}',
      },
      body: jsonEncode({'code': code}),
    );
    final cashierSession = await cashierApi.switchBusiness(biz.businessId, cashierDevice);
    final cashierDb = AppDatabase(NativeDatabase.memory());
    await cashierDb.setState('device_code', '${cashierSession.deviceCode}');
    await cashierDb.setState('device_id', cashierSession.deviceId!);
    final cashierEngine = SyncEngine(db: cashierDb, gateway: HttpSyncGateway(cashierApi));

    // Recibe el catálogo y el stock consolidado (incluye la venta de la dueña).
    final pulled = await cashierEngine.syncNow();
    expect(pulled.ok, isTrue, reason: '$pulled');
    final seen = (await CatalogRepository(cashierDb).products()).single;
    expect(seen.name, 'Gaseosa');
    expect(seen.stock, Decimal.parse('6'));

    // Vende 7 (más de lo que hay): se acepta y el stock queda negativo (ADR-008).
    final sale = await SalesRepository(cashierDb).completeSale(
      [
        CartLine(
          variantId: seen.variantId,
          description: 'Gaseosa',
          quantity: Decimal.parse('7'),
          unitPrice: seen.price,
          tracksStock: true,
        ),
      ],
      [PaymentInput(method: 'yape', amount: Decimal.parse('17.50'), reference: '778899')],
    );
    expect(sale.localNumber, 'D002-000001');
    final cashierSync = await cashierEngine.syncNow();
    expect(cashierSync.accepted, 1, reason: '$cashierSync');
    expect((await CatalogRepository(cashierDb).products()).single.stock, Decimal.parse('-1'));

    // La dueña recibe el stock consolidado y la venta de la vendedora; sin duplicados.
    final again = await ownerEngine.syncNow();
    expect(again.ok, isTrue);
    expect((await CatalogRepository(ownerDb).products()).single.stock, Decimal.parse('-1'));
    final ownerSales = await ownerDb.select(ownerDb.localSales).get();
    expect(ownerSales.map((s) => s.localNumber).toSet(), {'D001-000001', 'D002-000001'});
    expect(ownerSales.where((s) => !s.fromThisDevice).single.total, '17.50');
    expect((await ownerEngine.syncNow()).pulled, 0, reason: 'el cursor evita reaplicar');

    await ownerDb.close();
    await cashierDb.close();
  }, skip: skip);

  test('2.3 con la API real: compra, caja, fiado, abono, gasto, conteo y anulación con PIN', () async {
    Decimal d(String v) => Decimal.parse(v);
    Future<String> access(MemorySecretStore s) async => (await s.read(SecretKeys.accessToken))!;

    // --- Dueña ---
    final ownerStore = MemorySecretStore();
    final ownerApi = HttpAuthApi(baseUrl: base!, store: ownerStore);
    final ownerDevice = DeviceInfo(installId: await installIdOf(ownerStore));
    final ownerPhone = randomPhone();
    await ownerApi.requestOtp(ownerPhone);
    await ownerApi.verify(ownerPhone, await devCode(ownerPhone), ownerDevice);
    final biz = await ownerApi.createBusiness(
      id: newId(),
      name: 'Bodega 2.3',
      businessType: 'bodega',
      device: ownerDevice,
    );
    await ownerApi.setServerPin('2580');
    final db = AppDatabase(NativeDatabase.memory());
    await db.setState('device_code', '${biz.deviceCode}');
    await db.setState('device_id', biz.deviceId!);
    final engine = SyncEngine(db: db, gateway: HttpSyncGateway(ownerApi));
    final catalog = CatalogRepository(db);
    final customers = CustomerRepository(db);
    final cashRepo = CashRepository(db);
    final stockRepo = StockRepository(db);

    final arroz = await catalog.createProduct(name: 'Arroz', price: '15.00', initialStock: '10');
    await stockRepo.receivePurchase([
      PurchaseLine(variantId: arroz.variantId, quantity: '12', lineTotal: '120.00'),
    ]); // antes de abrir caja: no cuenta en el cuadre
    await cashRepo.openCash('50');
    final rosa = await customers.createCustomer(name: 'Sra. Rosa', docNumber: '12345678');
    final fiado = await SalesRepository(db).completeSale(
      [
        CartLine(
          variantId: arroz.variantId,
          description: 'Arroz',
          quantity: d('3'),
          unitPrice: arroz.price,
          tracksStock: true,
        ),
      ],
      [PaymentInput(method: 'cash', amount: d('5.00'))],
      customerId: rosa.id,
    );
    expect(fiado.owed, d('40.00'));
    var report = await engine.syncNow();
    expect(report.ok, isTrue, reason: '$report');
    expect(report.rejected, 0, reason: '${await db.rejectedOps()}');
    expect(report.accepted, 5);
    expect((await catalog.products()).single.stock, d('19'), reason: '10 + 12 − 3, consolidado');
    expect((await customers.debtors()).single.balance, '40.00', reason: 'saldo del servidor');

    await customers.recordPayment(customerId: rosa.id, amount: '15');
    await cashRepo.recordExpense(category: 'transport', amount: '3.50');
    final local = await cashRepo.closeCash('66.00');
    expect(local.expected, d('66.50'), reason: '50 + 5 + 15 − 3.50');
    report = await engine.syncNow();
    expect(report.rejected, 0, reason: '${await db.rejectedOps()}');
    expect((await customers.debtors()).single.balance, '25.00');
    final closed = (await cashRepo.lastClosed())!;
    expect(closed.expectedCash, '66.50', reason: 'el servidor calcula lo mismo que el celular');
    expect(closed.countedCash, '66.00');

    await stockRepo.count(arroz.variantId, '18');
    report = await engine.syncNow();
    expect(report.rejected, 0, reason: '${await db.rejectedOps()}');
    expect((await catalog.products()).single.stock, d('18'));

    // --- Vendedora: vende y anula con el PIN de la dueña ---
    final invite = await http.post(
      Uri.parse('$base/v1/members/invitations'),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer ${await access(ownerStore)}'},
      body: jsonEncode({'role_code': 'cashier'}),
    );
    final code = (jsonDecode(invite.body) as Map<String, dynamic>)['code'] as String;
    final cStore = MemorySecretStore();
    final cApi = HttpAuthApi(baseUrl: base, store: cStore);
    final cDevice = DeviceInfo(installId: await installIdOf(cStore));
    final cPhone = randomPhone();
    await cApi.requestOtp(cPhone);
    await cApi.verify(cPhone, await devCode(cPhone), cDevice);
    await http.post(
      Uri.parse('$base/v1/invitations/accept'),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer ${await access(cStore)}'},
      body: jsonEncode({'code': code}),
    );
    final cSession = await cApi.switchBusiness(biz.businessId, cDevice);
    final cdb = AppDatabase(NativeDatabase.memory());
    await cdb.setState('device_code', '${cSession.deviceCode}');
    await cdb.setState('device_id', cSession.deviceId!);
    final cEngine = SyncEngine(db: cdb, gateway: HttpSyncGateway(cApi));
    expect((await cEngine.syncNow()).ok, isTrue);
    expect((await CustomerRepository(cdb).debtors()).single.balance, '25.00', reason: 've la deuda');

    final cSales = SalesRepository(cdb);
    final seen = (await CatalogRepository(cdb).products()).single;
    final sale = await cSales.completeSale(
      [
        CartLine(
          variantId: seen.variantId,
          description: 'Arroz',
          quantity: d('2'),
          unitPrice: seen.price,
          tracksStock: true,
        ),
      ],
      [PaymentInput(method: 'cash', amount: d('30.00'))],
    );
    expect((await cEngine.syncNow()).accepted, 1);
    expect((await CatalogRepository(cdb).products()).single.stock, d('16'));

    await cSales.voidSale(sale.saleId, reason: 'se equivocó de producto', authorizerPin: '1357');
    report = await cEngine.syncNow();
    expect(report.rejected, 1);
    final rejected = (await cdb.rejectedOps()).single;
    expect(rejected.lastError, contains('sale.void_pin_invalid'));
    expect((await cSales.todaySales()).single.status, SaleStatus.completed, reason: 'se revierte');

    await cSales.voidSale(sale.saleId, reason: 'se equivocó de producto', authorizerPin: '2580');
    report = await cEngine.syncNow();
    expect(report.accepted, 1, reason: '$report');
    expect(
      (await cSales.todaySales()).single.status,
      SaleStatus.voided,
      reason: 'confirmado por el servidor',
    );
    expect((await CatalogRepository(cdb).products()).single.stock, d('18'), reason: 'stock devuelto');

    await db.close();
    await cdb.close();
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
