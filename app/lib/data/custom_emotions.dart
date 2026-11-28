import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:shared_preferences/shared_preferences.dart';

import 'emotions.dart';

/// Emotions added by the user. They live next to the built-in words on the map.
class CustomEmotions {
  CustomEmotions._();

  static const String _key = 'custom_emotions';
  static const int _firstId = 1001;
  static const double _minDistance = 126;

  /// Restores saved emotions into [kCustomEmotions].
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    kCustomEmotions.clear();
    if (raw == null) return;
    for (final item in (jsonDecode(raw) as List<dynamic>)) {
      final m = item as Map<String, dynamic>;
      kCustomEmotions.add(Emotion(
        m['id'] as int,
        m['name'] as String,
        (m['v'] as num).toDouble(),
        (m['e'] as num).toDouble(),
        m['def'] as String,
        (m['x'] as num).toDouble(),
        (m['y'] as num).toDouble(),
      ));
    }
  }

  /// True when a word with this name already exists (case-insensitive).
  static bool exists(String name) {
    final n = name.trim().toLowerCase();
    return allEmotions().any((e) => e.name.toLowerCase() == n);
  }

  /// Adds an emotion to the quadrant given by the signs [vSign] (pleasant = 1) and [eSign] (energetic = 1).
  static Future<Emotion> add({
    required String name,
    required String def,
    required int vSign,
    required int eSign,
  }) async {
    final (v, e) = spot(name, vSign, eSign);
    final p = place(v, e, allEmotions());
    final id = kCustomEmotions.isEmpty ? _firstId : kCustomEmotions.map((c) => c.id).reduce(math.max) + 1;
    final emotion = Emotion(id, name, v, e, def, p.dx, p.dy);
    kCustomEmotions.add(emotion);
    await _save();
    return emotion;
  }

  /// Deterministic position inside a quadrant derived from the name.
  static (double, double) spot(String name, int vSign, int eSign) {
    var h = 0;
    for (final c in name.codeUnits) {
      h = (h * 31 + c) & 0xFFFFFFFF;
    }
    final v = vSign * (0.25 + (h % 100) / 100 * 0.55);
    final e = eSign * (0.25 + ((h >> 7) % 100) / 100 * 0.55);
    return (v, e);
  }

  /// Map point for (v, e): the nearest free spot on a spiral around the base position.
  static Offset place(double v, double e, Iterable<Emotion> others) {
    const span = kWorld - 2 * kMargin;
    final bx = kMargin + (placeV(v) + 1) / 2 * span;
    final by = kMargin + (1 - e) / 2 * span;
    const lo = kMargin - 50;
    const hi = kWorld - kMargin + 50;
    bool free(double x, double y) {
      if (x < lo || x > hi || y < lo || y > hi) return false;
      for (final o in others) {
        final dx = x - o.x;
        final dy = y - o.y;
        if (dx * dx + dy * dy < _minDistance * _minDistance) return false;
      }
      return true;
    }

    if (free(bx, by)) return Offset(bx, by);
    for (var r = 12.0; r <= kWorld; r += 12) {
      final steps = math.max(8, (2 * math.pi * r / 24).round());
      for (var i = 0; i < steps; i++) {
        final a = 2 * math.pi * i / steps;
        final x = bx + r * math.cos(a);
        final y = by + r * math.sin(a);
        if (free(x, y)) return Offset(x, y);
      }
    }
    return Offset(bx.clamp(lo, hi).toDouble(), by.clamp(lo, hi).toDouble());
  }

  static Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode([
        for (final c in kCustomEmotions)
          {'id': c.id, 'name': c.name, 'def': c.def, 'v': c.v, 'e': c.e, 'x': c.x, 'y': c.y},
      ]),
    );
  }
}
