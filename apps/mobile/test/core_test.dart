import 'package:flutter_test/flutter_test.dart';
import 'package:minegocio/core/ids.dart';
import 'package:minegocio/core/pin.dart';
import 'package:minegocio/features/auth/application/session_controller.dart';

void main() {
  group('PIN (mismas reglas que el servidor)', () {
    for (final pin in ['1111', '1234', '987654', '0000', '6789']) {
      test('$pin es trivial', () => expect(isTrivialPin(pin), isTrue));
    }
    for (final pin in ['2580', '1357', '904512']) {
      test('$pin es aceptable', () => expect(pinProblem(pin), isNull));
    }
    test('formato', () {
      expect(pinProblem('12'), isNotNull);
      expect(pinProblem('1234567'), isNotNull);
      expect(pinProblem('12a4'), isNotNull);
    });
    test('hash local verifica y no contiene el PIN', () {
      final hash = hashPinLocal('2580');
      expect(hash, isNot(contains('2580')));
      expect(verifyPinLocal('2580', hash), isTrue);
      expect(verifyPinLocal('2581', hash), isFalse);
      expect(hashPinLocal('2580'), isNot(hash), reason: 'sal aleatoria');
      expect(verifyPinLocal('2580', 'basura'), isFalse);
    });
  });

  group('celular', () {
    test('normaliza formatos peruanos', () {
      expect(normalizePhone('987654321'), '+51987654321');
      expect(normalizePhone('987 654 321'), '+51987654321');
      expect(normalizePhone('51987654321'), '+51987654321');
      expect(normalizePhone('+51987654321'), '+51987654321');
    });
    test('rechaza números inválidos', () {
      expect(normalizePhone('12345'), isNull);
      expect(normalizePhone('887654321'), isNull);
      expect(normalizePhone(''), isNull);
    });
  });

  test('ids UUIDv7 ordenables', () {
    final a = newId();
    expect(a[14], '7');
    expect(RegExp(r'^[0-9a-f-]{36}$').hasMatch(a), isTrue);
  });
}
