import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// ImageUtils
///
/// 简单的资源加载工具，将 assets 中的图片解码为 `ui.Image`，便于在 `CustomPainter`
/// 中直接使用 `canvas.drawImage(...)`。注意：调用此方法会在内存中解码图片，
/// 不适合频繁调用大量大图（需做好缓存）。
class ImageUtils {
  /// 将 assets 下的图片转换为 ui.Image
  ///
  /// asset: 相对于 `assets/image/weather_image/` 的文件名
  static Future<ui.Image> getImage(String asset) async {
    ByteData data = await rootBundle.load("assets/image/weather_image/$asset");
    ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    ui.FrameInfo fi = await codec.getNextFrame();
    return fi.image;
  }
}
