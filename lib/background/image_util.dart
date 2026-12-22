import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// ImageUtils
///
/// 简单的资源加载工具，将 assets 中的图片解码为 `ui.Image`，便于在 `CustomPainter`
/// 中直接使用 `canvas.drawImage(...)` / `canvas.drawAtlas(...)`。
/// 内置内存缓存与并发去重，避免重复解码及 GPU 纹理泄漏。
class ImageUtils {
  static const String _basePath = 'assets/image/weather_image/';
  static final Map<String, ui.Image> _cache = {};
  static final Map<String, Future<ui.Image>> _pending = {};

  /// 将 assets 下的图片转换为 ui.Image（带内存缓存与并发去重）
  ///
  /// [asset]: 相对于 `assets/image/weather_image/` 的文件名
  static Future<ui.Image> getImage(String asset) {
    final cached = _cache[asset];
    if (cached != null) {
      return Future.value(cached);
    }
    return _pending.putIfAbsent(asset, () => _loadAndCache(asset));
  }

  static Future<ui.Image> _loadAndCache(String asset) async {
    ui.Codec? codec;
    try {
      final ByteData data = await rootBundle.load('$_basePath$asset');
      codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final ui.FrameInfo fi = await codec.getNextFrame();
      _cache[asset] = fi.image;
      return fi.image;
    } finally {
      codec?.dispose();
      _pending.remove(asset);
    }
  }

  /// 预加载多张天气图片资源
  static Future<List<ui.Image>> preload(Iterable<String> assets) {
    return Future.wait(assets.map(getImage));
  }

  /// 释放所有缓存的 `ui.Image`（仅在确认没有组件仍在使用这些图片时调用）
  static void clearCache() {
    for (final image in _cache.values) {
      image.dispose();
    }
    _cache.clear();
  }
}
