import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../auth/secret_store.dart';

/// Clave aleatoria de 256 bits para la base local, guardada en el Keystore (RNF-10).
Future<String> databaseKeyOf(SecretStore store) async {
  final existing = await store.read(SecretKeys.databaseKey);
  if (existing != null) return existing;
  final r = Random.secure();
  final key = base64Url.encode(List<int>.generate(32, (_) => r.nextInt(256))).replaceAll('=', '');
  await store.write(SecretKeys.databaseKey, key);
  return key;
}

/// Abre (o crea) la base cifrada con SQLite3MultipleCiphers.
///
/// La clave se aplica con `PRAGMA key` antes de cualquier otra sentencia; luego se lee
/// `sqlite_master` para confirmar que la clave es correcta (si no, SQLite responde
/// "file is not a database").
QueryExecutor openEncryptedDatabase(File file, String key) {
  if (!RegExp(r'^[A-Za-z0-9_\-]{20,}$').hasMatch(key)) {
    throw ArgumentError('clave de base de datos con formato inválido');
  }
  return NativeDatabase.createInBackground(
    file,
    setup: (db) {
      db.execute("PRAGMA key = '$key';");
      db.select('SELECT count(*) FROM sqlite_master;');
    },
  );
}

Future<File> defaultDatabaseFile() async {
  final dir = await getApplicationDocumentsDirectory();
  return File(p.join(dir.path, 'minegocio.sqlite'));
}
