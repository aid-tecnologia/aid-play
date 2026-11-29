import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Uma única conexão com o banco do usuário por aplicação.
final appDatabaseProvider = FutureProvider<AppDatabase>((ref) async {
  final database = await AppDatabase.create();
  ref.onDispose(database.close);
  return database;
});
