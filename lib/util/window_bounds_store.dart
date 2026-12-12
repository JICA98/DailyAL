import 'dart:ui';

import 'package:shared_preferences/shared_preferences.dart';

class WindowBoundsStore {
  WindowBoundsStore._();

  static const minimumSize = Size(800, 600);
  static const _key = 'window_bounds';
  static const _maxCoordinate = 20000.0;

  static Rect? sanitize(Rect bounds) {
    final values = [bounds.left, bounds.top, bounds.width, bounds.height];
    if (values.any((v) => !v.isFinite)) return null;
    if (bounds.width < minimumSize.width ||
        bounds.height < minimumSize.height) {
      return null;
    }
    if (bounds.left.abs() > _maxCoordinate ||
        bounds.top.abs() > _maxCoordinate) {
      return null;
    }
    return bounds;
  }

  static Future<Rect?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final parts = prefs.getStringList(_key)?.map(double.parse).toList();
      if (parts == null || parts.length != 4) return null;
      return sanitize(Rect.fromLTWH(parts[0], parts[1], parts[2], parts[3]));
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(Rect bounds) async {
    final clean = sanitize(bounds);
    if (clean == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, [
      clean.left.toString(),
      clean.top.toString(),
      clean.width.toString(),
      clean.height.toString(),
    ]);
  }
}
