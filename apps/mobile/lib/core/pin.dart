import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Reglas del PIN (US-A-04). Deben coincidir con `PinIn` del servidor.
bool isValidPinFormat(String pin) => RegExp(r'^[0-9]{4,6}$').hasMatch(pin);

/// Rechaza PIN fáciles de adivinar: todos iguales (1111) o consecutivos (1234, 9876).
bool isTrivialPin(String pin) {
  final digits = pin.codeUnits.map((c) => c - 48).toList();
  if (digits.toSet().length == 1) return true;
  final steps = <int>{};
  for (var i = 1; i < digits.length; i++) {
    steps.add(digits[i] - digits[i - 1]);
  }
  return steps.length == 1 && (steps.first == 1 || steps.first == -1);
}

/// Mensaje para el usuario si el PIN no sirve; `null` si es aceptable.
String? pinProblem(String pin) {
  if (!isValidPinFormat(pin)) return 'El PIN debe tener de 4 a 6 números.';
  if (isTrivialPin(pin)) return 'Ese PIN es muy fácil de adivinar. Evita 1111 o 1234.';
  return null;
}

/// Hash local del PIN para desbloquear la app sin conexión (PBKDF2-HMAC-SHA256).
/// Se guarda en el almacenamiento seguro del sistema (Android Keystore), nunca en claro.
const int _iterations = 20000;

String hashPinLocal(String pin, {Uint8List? salt}) {
  final s = salt ?? _randomBytes(16);
  final digest = _pbkdf2(utf8.encode(pin), s, _iterations);
  return 'pbkdf2-sha256\$$_iterations\$${base64Encode(s)}\$${base64Encode(digest)}';
}

bool verifyPinLocal(String pin, String stored) {
  final parts = stored.split('\$');
  if (parts.length != 4 || parts[0] != 'pbkdf2-sha256') return false;
  final iterations = int.tryParse(parts[1]);
  if (iterations == null || iterations < 1) return false;
  final digest = _pbkdf2(utf8.encode(pin), base64Decode(parts[2]), iterations);
  return _constantTimeEquals(digest, base64Decode(parts[3]));
}

Uint8List _randomBytes(int n) {
  final r = Random.secure();
  return Uint8List.fromList(List<int>.generate(n, (_) => r.nextInt(256)));
}

List<int> _pbkdf2(List<int> password, List<int> salt, int iterations) {
  final hmac = Hmac(sha256, password);
  var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
  final out = List<int>.from(u);
  for (var i = 1; i < iterations; i++) {
    u = hmac.convert(u).bytes;
    for (var j = 0; j < out.length; j++) {
      out[j] ^= u[j];
    }
  }
  return out;
}

bool _constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}
