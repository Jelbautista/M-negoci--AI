import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// UUIDv7 (RFC 9562): ordenable por tiempo y generable sin conexión, igual que en el servidor.
String newId() => _uuid.v7();
