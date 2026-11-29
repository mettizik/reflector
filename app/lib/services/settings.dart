import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';
import 'features.dart';
import 'templates.dart';

/// Вікно дня, у якому приходить одне випадкове сповіщення.
class PingWindow {
  PingWindow({
    required this.key,
    required this.title,
    required this.enabled,
    required this.startMin,
    required this.endMin,
  });

  final String key;
  final String title;
  bool enabled;
  int startMin; // хвилини від півночі
  int endMin;
}

class AppSettings extends ChangeNotifier {
  AppSettings._(
    this._prefs,
    this.notificationsOn,
    this.windows,
    this.themeMode,
    this.features,
    this.catalog,
    this.templates,
  );

  final SharedPreferences _prefs;
  bool notificationsOn;
  final List<PingWindow> windows;

  /// Chosen colour theme; follows the system until the user switches it.
  ThemeMode themeMode;

  final Features features;
  final Catalog catalog;
  final Templates templates;

  /// [legacyCategories] are the categories stored by older versions; they seed the catalog once.
  static Future<AppSettings> load({List<String> legacyCategories = const []}) async {
    final prefs = await SharedPreferences.getInstance();
    PingWindow w(String key, String title, int s, int e) => PingWindow(
          key: key,
          title: title,
          enabled: prefs.getBool('w_${key}_on') ?? true,
          startMin: prefs.getInt('w_${key}_s') ?? s,
          endMin: prefs.getInt('w_${key}_e') ?? e,
        );
    return AppSettings._(
      prefs,
      prefs.getBool('notif_on') ?? false,
      [
        w('morning', 'Ранок', 8 * 60, 11 * 60),
        w('noon', 'Обід', 12 * 60, 15 * 60),
        w('evening', 'Вечір', 17 * 60, 20 * 60),
        w('night', 'Ніч', 21 * 60, 23 * 60 + 30),
      ],
      switch (prefs.getString('theme')) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      Features.load(prefs),
      Catalog.load(prefs, legacyCategories: legacyCategories),
      Templates.load(prefs),
    );
  }

  Future<void> setTheme(ThemeMode mode) async {
    themeMode = mode;
    await _prefs.setString('theme', mode.name);
    notifyListeners();
  }

  /// Saves features, catalog and templates and tells the listeners.
  Future<void> persist() async {
    await features.save(_prefs);
    await catalog.save(_prefs);
    await templates.save(_prefs);
    notifyListeners();
  }

  Future<void> save() async {
    await _prefs.setBool('notif_on', notificationsOn);
    for (final w in windows) {
      await _prefs.setBool('w_${w.key}_on', w.enabled);
      await _prefs.setInt('w_${w.key}_s', w.startMin);
      await _prefs.setInt('w_${w.key}_e', w.endMin);
    }
    notifyListeners();
  }
}
