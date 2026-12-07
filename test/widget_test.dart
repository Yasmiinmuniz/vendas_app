import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:vendas_app/src/app.dart';
import 'package:vendas_app/src/data/database/app_database.dart';

void main() {
  testWidgets('App inicia e exibe os produtos lidos do banco local', (WidgetTester tester) async {
    // Banco SQLite em memória (sem isolate, para funcionar dentro do testWidgets).
    sqfliteFfiInit();
    final database = AppDatabase(factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath);

    await tester.pumpWidget(App(database: database));
    // A Home tem uma animação em loop, então avançamos um tempo fixo em vez de pumpAndSettle.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Notebook'), findsWidgets);

    // Descarta a árvore (e a animação) antes de fechar o banco.
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(database.close);
  });
}
