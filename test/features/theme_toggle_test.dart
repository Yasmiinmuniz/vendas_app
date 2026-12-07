import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendas_app/src/app.dart';

ThemeMode currentThemeMode(WidgetTester tester) => tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;

/// A Home tem uma animação em loop, então `pumpAndSettle` nunca termina;
/// avançamos um tempo fixo, suficiente para transições de rota e do drawer.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> openDrawer(WidgetTester tester) async {
  final scaffold = tester.firstState<ScaffoldState>(find.byType(Scaffold));
  scaffold.openDrawer();
  await settle(tester);
}

void main() {
  testWidgets('alterna o tema pelo menu lateral e mantém ao navegar', (tester) async {
    await tester.pumpWidget(const App());
    await settle(tester);

    // Inicia no modo claro
    expect(currentThemeMode(tester), ThemeMode.light);

    await openDrawer(tester);
    expect(find.text('Tema claro ativo'), findsOneWidget);

    // Ativa o modo escuro pelo switch do menu
    await tester.tap(find.byKey(const Key('theme_switch')));
    await settle(tester);

    expect(currentThemeMode(tester), ThemeMode.dark);
    expect(find.text('Tema escuro ativo'), findsOneWidget);

    // Navega para outra tela: o tema continua escuro
    await tester.tap(find.text('Clientes'));
    await settle(tester);
    expect(currentThemeMode(tester), ThemeMode.dark);
    expect(Theme.of(tester.element(find.byType(Scaffold).last)).brightness, Brightness.dark);

    // Volta para a Home e reabre o menu: o switch reflete a mesma preferência
    Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
    await settle(tester);
    await openDrawer(tester);
    expect(find.text('Tema escuro ativo'), findsOneWidget);

    // Volta para o modo claro
    await tester.tap(find.byKey(const Key('theme_switch')));
    await settle(tester);
    expect(currentThemeMode(tester), ThemeMode.light);
  });
}
