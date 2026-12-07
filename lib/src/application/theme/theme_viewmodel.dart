import 'package:flutter/material.dart';

/// Guarda o tema ativo do aplicativo e notifica os widgets dependentes
/// sempre que ele muda. A preferência fica apenas em memória durante a
/// execução, e o aplicativo sempre inicia no modo claro.
class ThemeViewModel extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;

  bool get isDarkMode => _themeMode == ThemeMode.dark;

  /// Define o tema explicitamente. Não notifica se o valor não mudou.
  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  /// Ativa o modo escuro quando [isDark] for verdadeiro; caso contrário, o claro.
  void setDarkMode(bool isDark) {
    setThemeMode(isDark ? ThemeMode.dark : ThemeMode.light);
  }

  /// Alterna entre os modos claro e escuro.
  void toggleTheme() {
    setDarkMode(!isDarkMode);
  }
}
