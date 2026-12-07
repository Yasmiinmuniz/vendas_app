import 'package:flutter/material.dart';
import 'src/app.dart';
import 'src/data/database/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Abre (e, na primeira execução, cria e popula) o banco antes de exibir o app.
  final database = AppDatabase();
  await database.database;

  runApp(App(database: database));
}
