import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:minegocio/data/auth/secret_store.dart';
import 'package:minegocio/data/db/database.dart';
import 'package:minegocio/data/db/open.dart';
import 'package:sqlite3/sqlite3.dart';

/// RNF-10: la base local está cifrada. Usa la misma biblioteca nativa que la app
/// (SQLite3MultipleCiphers, configurada en pubspec.yaml).
void main() {
  late Directory dir;
  late File file;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('minegocio_enc_');
    file = File('${dir.path}/db.sqlite');
  });
  tearDown(() => dir.delete(recursive: true));

  test('la biblioteca nativa soporta cifrado', () {
    final db = sqlite3.openInMemory();
    final cipher = db.select('PRAGMA cipher;');
    db.close();
    expect(cipher, isNotEmpty, reason: 'PRAGMA cipher solo existe en SQLite3MultipleCiphers');
  });

  test('sin la clave el archivo no se puede leer; con la clave sí', () async {
    final store = MemorySecretStore();
    final key = await databaseKeyOf(store);
    expect(await databaseKeyOf(store), key, reason: 'la clave se genera una sola vez');

    final app = AppDatabase(openEncryptedDatabase(file, key));
    await app.setState('negocio', 'Bodega Rosita');
    await app.close();

    final bytes = await file.readAsBytes();
    expect(
      String.fromCharCodes(bytes).contains('Bodega Rosita'),
      isFalse,
      reason: 'el texto no debe aparecer en claro en el archivo',
    );
    expect(String.fromCharCodes(bytes.take(15)), isNot('SQLite format 3'));

    final raw = sqlite3.open(file.path);
    expect(() => raw.select('SELECT count(*) FROM sqlite_master;'), throwsA(isA<SqliteException>()));
    raw.close();

    final wrong = AppDatabase(openEncryptedDatabase(file, 'clave-equivocada-0123456789'));
    await expectLater(wrong.getState('negocio'), throwsA(anything));
    await wrong.close();

    final reopened = AppDatabase(openEncryptedDatabase(file, key));
    expect(await reopened.getState('negocio'), 'Bodega Rosita');
    await reopened.close();
  });
}
