import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendas_app/src/application/theme/theme_viewmodel.dart';

void main() {
  group('ThemeViewModel', () {
    test('inicia no modo claro', () {
      final viewModel = ThemeViewModel();

      expect(viewModel.themeMode, ThemeMode.light);
      expect(viewModel.isDarkMode, isFalse);
    });

    test('toggleTheme alterna entre claro e escuro e notifica', () {
      final viewModel = ThemeViewModel();
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      viewModel.toggleTheme();
      expect(viewModel.themeMode, ThemeMode.dark);

      viewModel.toggleTheme();
      expect(viewModel.themeMode, ThemeMode.light);

      expect(notifications, 2);
    });

    test('setDarkMode não notifica quando o tema não muda', () {
      final viewModel = ThemeViewModel();
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      viewModel.setDarkMode(false);
      expect(notifications, 0);

      viewModel.setDarkMode(true);
      expect(viewModel.isDarkMode, isTrue);
      expect(notifications, 1);
    });
  });
}
