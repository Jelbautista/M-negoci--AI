import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/auth/secret_store.dart';
import 'data/db/database.dart';
import 'data/db/open.dart';
import 'features/auth/application/session_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = SecureSecretStore();
  final database = AppDatabase(
    openEncryptedDatabase(await defaultDatabaseFile(), await databaseKeyOf(store)),
  );
  runApp(
    ProviderScope(
      overrides: [secretStoreProvider.overrideWithValue(store), databaseProvider.overrideWithValue(database)],
      child: const MiNegocioApp(),
    ),
  );
}
