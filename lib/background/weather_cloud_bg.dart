import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:weather_background_simple/background/image_util.dart';
import 'package:weather_background_simple/background/weather_bg.dart';
import 'package:weather_background_simple/background/weather_type.dart';

/// 专门负责绘制背景云层
///
/// 会根据不同的天气类型，选择需要绘制的图片类型，并控制缩放、渐变、位移以及染色，最终显示在屏幕上。
class WeatherCloudBg extends StatefulWidget {
  final WeatherType weatherType;

  const WeatherCloudBg({super.key, required this.weatherType});

  @override
  State<WeatherCloudBg> createState() => _WeatherCloudBgState();
}

class _WeatherCloudBgState extends State<WeatherCloudBg> {
  List<ui.Image> _images = const [];

  Future<void> _fetchImages() async {
    final images = await ImageUtils.preload(const ['cloud.webp', 'sun.webp']);
    if (!mounted) return;
    setState(() {
      _images = images;
    });
  }

  @override
  void initState() {
    super.initState();
    _fetchImages();
  }

  @override
  Widget build(BuildContext context) {
    if (_images.isEmpty) {
      return const SizedBox.shrink();
    }
    final width =
        SizeInherited.of(context)?.size.width ?? MediaQuery.sizeOf(context).width;
    return RepaintBoundary(
      child: CustomPaint(
        painter: BgPainter(
          _images,
          widget.weatherType,
          width / 392.0,
          width,
        ),
      ),
    );
  }
}

class _CloudDrawStyle {
  final double r;
  final double g;
  final double b;
  final double a;
  final double scaleFactor;
  final List<Offset> Function(ui.Image image) offsets;

  const _CloudDrawStyle({
    required this.r,
    required this.g,
    required this.b,
    this.a = 1.0,
    required this.scaleFactor,
    required this.offsets,
  });

  ColorFilter toColorFilter() => ColorFilter.matrix(<double>[
        r, 0, 0, 0, 0,
        0, g, 0, 0, 0,
        0, 0, b, 0, 0,
        0, 0, 0, a, 0,
      ]);
}

class BgPainter extends CustomPainter {
  final Paint _paint = Paint();
  final List<ui.Image> images;
  final WeatherType weatherType;
  final double widthRatio;
  final double width;

  BgPainter(this.images, this.weatherType, this.widthRatio, this.width);

  static List<Offset> _cloudyOffsets(ui.Image image) => [
        const Offset(0, -200),
        Offset(-image.width / 2, -130),
        const Offset(100, 0),
      ];

  static List<Offset> _rainOffsets(ui.Image _) => const [
        Offset(-380, -150),
        Offset(0, -60),
        Offset(0, 60),
      ];

  static List<Offset> _snowOffsets(ui.Image _) => const [
        Offset(-380, -100),
        Offset(0, -170),
      ];

  static List<Offset> _wideCloudOffsets(ui.Image image) => [
        Offset(-image.width * 0.5, -200),
      ];

  static final Map<WeatherType, _CloudDrawStyle> _styles = {
    WeatherType.cloudy: _CloudDrawStyle(
      r: 1, g: 1, b: 1, a: 0.9, scaleFactor: 0.8, offsets: _cloudyOffsets,
    ),
    WeatherType.cloudyNight: _CloudDrawStyle(
      r: 0.32, g: 0.39, b: 0.52, a: 0.9, scaleFactor: 0.8, offsets: _cloudyOffsets,
    ),
    WeatherType.overcast: _CloudDrawStyle(
      r: 1, g: 1, b: 1, a: 0.7, scaleFactor: 0.8, offsets: _cloudyOffsets,
    ),
    WeatherType.lightRainy: _CloudDrawStyle(
      r: 0.45, g: 0.52, b: 0.6, scaleFactor: 0.8, offsets: _rainOffsets,
    ),
    WeatherType.middleRainy: _CloudDrawStyle(
      r: 0.16, g: 0.22, b: 0.31, scaleFactor: 0.8, offsets: _rainOffsets,
    ),
    WeatherType.heavyRainy: _CloudDrawStyle(
      r: 0.19, g: 0.2, b: 0.22, scaleFactor: 0.8, offsets: _rainOffsets,
    ),
    WeatherType.thunder: _CloudDrawStyle(
      r: 0.19, g: 0.2, b: 0.22, scaleFactor: 0.8, offsets: _rainOffsets,
    ),
    WeatherType.hazy: _CloudDrawStyle(
      r: 0.67, g: 0.67, b: 0.67, scaleFactor: 2.0, offsets: _wideCloudOffsets,
    ),
    WeatherType.foggy: _CloudDrawStyle(
      r: 0.75, g: 0.77, b: 0.82, scaleFactor: 2.0, offsets: _wideCloudOffsets,
    ),
    WeatherType.dusty: _CloudDrawStyle(
      r: 0.62, g: 0.55, b: 0.45, scaleFactor: 2.0, offsets: _wideCloudOffsets,
    ),
    WeatherType.lightSnow: _CloudDrawStyle(
      r: 0.67, g: 0.75, b: 0.87, scaleFactor: 0.8, offsets: _snowOffsets,
    ),
    WeatherType.middleSnow: _CloudDrawStyle(
      r: 0.7, g: 0.77, b: 0.87, scaleFactor: 0.8, offsets: _snowOffsets,
    ),
    WeatherType.heavySnow: _CloudDrawStyle(
      r: 0.74, g: 0.74, b: 0.81, scaleFactor: 0.8, offsets: _snowOffsets,
    ),
  };

  @override
  void paint(Canvas canvas, Size size) {
    if (images.isEmpty) return;

    if (weatherType == WeatherType.sunny) {
      if (images.length > 1) {
        _drawSunny(canvas);
      }
      return;
    }

    final style = _styles[weatherType];
    if (style != null) {
      _drawTintedClouds(canvas, images[0], style);
    }
  }

  /// 绘制阳光
  void _drawSunny(Canvas canvas) {
    final cloudImage = images[0];
    final sunImage = images[1];
    _paint
      ..colorFilter = null
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40);

    canvas.save();
    final sunScale = 1.2 * widthRatio;
    canvas.scale(sunScale, sunScale);
    final sunOffset = Offset(
      width - sunImage.width * sunScale,
      -sunImage.width / 2,
    );
    canvas.drawImage(sunImage, sunOffset, _paint);
    canvas.restore();

    canvas.save();
    final cloudScale = 0.6 * widthRatio;
    canvas.scale(cloudScale, cloudScale);
    canvas.drawImage(cloudImage, const Offset(-100, -100), _paint);
    canvas.restore();
  }

  void _drawTintedClouds(
    Canvas canvas,
    ui.Image image,
    _CloudDrawStyle style,
  ) {
    _paint
      ..maskFilter = null
      ..colorFilter = style.toColorFilter();
    final scale = style.scaleFactor * widthRatio;
    canvas.save();
    canvas.scale(scale, scale);
    for (final offset in style.offsets(image)) {
      canvas.drawImage(image, offset, _paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant BgPainter oldDelegate) {
    return oldDelegate.weatherType != weatherType ||
        oldDelegate.width != width ||
        oldDelegate.widthRatio != widthRatio ||
        oldDelegate.images != images;
  }
}
