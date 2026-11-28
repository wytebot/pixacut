import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

final ValueNotifier<ThemeMode> pixcutThemeMode = ValueNotifier(ThemeMode.system);
Future<void> loadThemeMode() async {
  final prefs = await SharedPreferences.getInstance();
  pixcutThemeMode.value = switch (prefs.getString('pixcut_theme_mode') ?? 'system') {
    'light' => ThemeMode.light, 'dark' => ThemeMode.dark, _ => ThemeMode.system,
  };
}
Future<void> saveThemeMode(ThemeMode mode) async {
  pixcutThemeMode.value = mode;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('pixcut_theme_mode', mode.name);
}
