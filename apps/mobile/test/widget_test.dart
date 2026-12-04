import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:minegocio/app.dart';
import 'package:minegocio/core/pin.dart';
import 'package:minegocio/data/api/models.dart';
import 'package:minegocio/data/auth/secret_store.dart';
import 'package:minegocio/data/db/database.dart';
import 'package:minegocio/features/auth/application/session_controller.dart';
import 'package:minegocio/features/home/home_screen.dart';

import 'fakes.dart';

/// Flujo de primer uso (FIRST_SALE_FLOW §2–§3; US-A-01, US-B-01, US-C-01, US-A-04).
void main() {
  late MemorySecretStore store;
  late AppDatabase db;

  setUp(() {
    store = MemorySecretStore();
    db = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  Future<void> pumpApp(WidgetTester tester, FakeAuthApi api) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secretStoreProvider.overrideWithValue(store),
          databaseProvider.overrideWithValue(db),
          authApiProvider.overrideWithValue(api),
          // Los streams de Drift no avanzan bajo el reloj simulado de testWidgets (la prueba se
          // cuelga); el contador real se prueba con la base en outbox_test.dart.
          unsyncedCountProvider.overrideWith((ref) => Stream.value(0)),
        ],
        child: const MiNegocioApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(Key(key)), text);
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('usuario nuevo: celular -> código -> nombre -> negocio -> PIN -> inicio', (tester) async {
    final api = FakeAuthApi(store);
    await pumpApp(tester, api);
    expect(find.text('Dime qué vendes y te ayudo a organizarlo'), findsOneWidget);

    // Número inválido: mensaje claro, no avanza.
    await enter(tester, 'phone_field', '12345');
    await tap(tester, 'phone_submit');
    expect(find.byKey(const Key('error_text')), findsOneWidget);

    await enter(tester, 'phone_field', '987 654 321');
    await tap(tester, 'phone_submit');
    expect(api.calls, contains('otp:+51987654321'));

    // Código incorrecto: muestra el mensaje del servidor.
    await enter(tester, 'code_field', '000000');
    await tap(tester, 'code_submit');
    expect(find.text('El código no es correcto. Revisa el mensaje e inténtalo de nuevo.'), findsOneWidget);

    await enter(tester, 'code_field', api.validCode);
    await tap(tester, 'code_submit');
    expect(find.text('¿Cómo te llamas?'), findsOneWidget);

    await enter(tester, 'name_field', 'Rosa');
    await tap(tester, 'name_submit');
    expect(find.text('¿Qué vendes?'), findsOneWidget);

    await tap(tester, 'type_ferreteria');
    await enter(tester, 'business_name_field', 'Ferretería Don Lucho');
    await tap(tester, 'business_submit');
    expect(api.calls, contains('business:ferreteria:Ferretería Don Lucho'));
    expect(find.text('Crea tu PIN'), findsOneWidget);

    // PIN trivial rechazado; confirmación distinta rechazada.
    await enter(tester, 'pin_field', '1234');
    await enter(tester, 'pin_confirm_field', '1234');
    await tap(tester, 'pin_submit');
    expect(find.textContaining('muy fácil de adivinar'), findsOneWidget);
    await enter(tester, 'pin_field', '2580');
    await enter(tester, 'pin_confirm_field', '2581');
    await tap(tester, 'pin_submit');
    expect(find.textContaining('no coinciden'), findsOneWidget);

    await enter(tester, 'pin_confirm_field', '2580');
    await tap(tester, 'pin_submit');
    expect(find.byKey(const Key('home_greeting')), findsOneWidget);
    expect(find.text('¡Hola, Rosa!'), findsOneWidget);
    expect(find.text('Ferretería Don Lucho'), findsOneWidget);
    expect(api.serverPin, '2580');
    expect(verifyPinLocal('2580', (await store.read(SecretKeys.pinHash))!), isTrue);
    expect(await db.getState('business_name'), 'Ferretería Don Lucho');
  });

  testWidgets('arranque sin conexión: pide el PIN local y entra', (tester) async {
    // Sesión y negocio ya guardados de un uso anterior.
    await store.write(SecretKeys.refreshToken, 'refresh');
    await store.write('active_business_id', 'b1');
    await store.write(SecretKeys.pinHash, hashPinLocal('2580'));
    await db.setState('business_name', 'Bodega Rosita');
    await db.setState('role_code', 'owner');
    await db.setState('user_name', 'Rosa');
    final api = FakeAuthApi(store)..offline = true;

    await pumpApp(tester, api);
    expect(find.text('Bodega Rosita'), findsOneWidget);
    await enter(tester, 'unlock_field', '9999');
    await tap(tester, 'unlock_submit');
    expect(find.textContaining('PIN incorrecto'), findsOneWidget);
    await enter(tester, 'unlock_field', '2580');
    await tap(tester, 'unlock_submit');
    expect(find.text('¡Hola, Rosa!'), findsOneWidget);
    expect(api.calls, isEmpty, reason: 'no debe intentar usar la red para entrar');
  });

  testWidgets('cinco PIN incorrectos activan la espera', (tester) async {
    await store.write(SecretKeys.refreshToken, 'refresh');
    await store.write('active_business_id', 'b1');
    await store.write(SecretKeys.pinHash, hashPinLocal('2580'));
    await db.setState('business_name', 'Bodega Rosita');
    await pumpApp(tester, FakeAuthApi(store));
    for (var i = 0; i < maxPinFailures; i++) {
      await enter(tester, 'unlock_field', '9999');
      await tap(tester, 'unlock_submit');
    }
    expect(find.textContaining('Espera 30 segundos'), findsOneWidget);
    // Incluso con el PIN correcto, durante la espera no entra.
    await enter(tester, 'unlock_field', '2580');
    await tap(tester, 'unlock_submit');
    expect(find.byKey(const Key('home_greeting')), findsNothing);
  });

  testWidgets('usuario con un negocio entra directo a él tras el código', (tester) async {
    final api = FakeAuthApi(
      store,
      existingName: 'Lucía',
      memberships: const [
        MembershipInfo(
          businessId: 'b9',
          businessName: 'Bodega Rosita',
          roleCode: 'cashier',
          status: 'active',
          hasPin: false,
        ),
      ],
    );
    await pumpApp(tester, api);
    await enter(tester, 'phone_field', '912345678');
    await tap(tester, 'phone_submit');
    await enter(tester, 'code_field', api.validCode);
    await tap(tester, 'code_submit');
    expect(api.calls, contains('switch:b9'));
    expect(find.text('Crea tu PIN'), findsOneWidget);
  });

  testWidgets('sin internet al pedir el código: mensaje claro', (tester) async {
    final api = FakeAuthApi(store)..offline = true;
    await pumpApp(tester, api);
    await enter(tester, 'phone_field', '987654321');
    await tap(tester, 'phone_submit');
    expect(find.text('No hay conexión. Revisa tu internet e inténtalo de nuevo.'), findsOneWidget);
  });

  testWidgets('cerrar sesión borra el PIN y vuelve al inicio', (tester) async {
    await store.write(SecretKeys.refreshToken, 'refresh');
    await store.write('active_business_id', 'b1');
    await store.write(SecretKeys.pinHash, hashPinLocal('2580'));
    await db.setState('business_name', 'Bodega Rosita');
    final api = FakeAuthApi(store);
    await pumpApp(tester, api);
    await enter(tester, 'unlock_field', '2580');
    await tap(tester, 'unlock_submit');
    await tap(tester, 'sign_out');
    expect(find.text('Dime qué vendes y te ayudo a organizarlo'), findsOneWidget);
    expect(await store.read(SecretKeys.pinHash), isNull);
    expect(await db.getState('business_name'), isNull);
  });
}
