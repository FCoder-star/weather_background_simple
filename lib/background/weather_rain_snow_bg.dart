import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:weather_background_simple/background/image_util.dart';
import 'package:weather_background_simple/background/weather_bg.dart';
import 'package:weather_background_simple/background/weather_type.dart';

/// 雨雪动画层
///
/// 负责绘制雨/雪粒子效果：
/// - 使用 `Ticker` 按真实帧间隔（delta time）更新粒子，在 60Hz/90Hz/120Hz 屏幕上速度一致
/// - 通过 `ChangeNotifier` 驱动 `CustomPainter` 重绘，零 `setState` 重建
/// - 使用 `canvas.drawRawAtlas` 预分配缓冲区批量绘制全部粒子，单次 GPU Draw Call 且零每帧对象分配
class WeatherRainSnowBg extends StatefulWidget {
  final WeatherType weatherType;
  final double viewWidth;
  final double viewHeight;

  const WeatherRainSnowBg({
    super.key,
    required this.weatherType,
    required this.viewWidth,
    required this.viewHeight,
  });

  @override
  State<WeatherRainSnowBg> createState() => _WeatherRainSnowBgState();
}

class _TickNotifier extends ChangeNotifier {
  void tick() => notifyListeners();
}

class _WeatherRainSnowBgState extends State<WeatherRainSnowBg>
    with SingleTickerProviderStateMixin {
  static final Random _random = Random();

  List<ui.Image> _images = const [];
  late final Ticker _ticker;
  final _TickNotifier _tickNotifier = _TickNotifier();
  final List<RainSnowParams> _rainSnows = [];
  Duration _lastElapsed = Duration.zero;
  Size? _inheritedSize;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _fetchImages();
  }

  Future<void> _fetchImages() async {
    final images = await ImageUtils.preload(const ['rain1.webp', 'snow.webp']);
    if (!mounted) return;
    _images = images;
    _initParams();
    setState(() {});
  }

  int _particleCount(WeatherType type) {
    return switch (type) {
      WeatherType.lightRainy => 70,
      WeatherType.middleRainy => 100,
      WeatherType.heavyRainy || WeatherType.thunder => 200,
      WeatherType.lightSnow => 30,
      WeatherType.middleSnow => 100,
      WeatherType.heavySnow => 200,
      _ => 0,
    };
  }

  void _initParams() {
    if (_images.isEmpty || widget.viewWidth <= 0 || widget.viewHeight <= 0) {
      return;
    }
    _rainSnows.clear();
    if (WeatherUtil.isSnowRain(widget.weatherType)) {
      final count = _particleCount(widget.weatherType);
      final size = _inheritedSize ?? Size(widget.viewWidth, widget.viewHeight);
      final widthRatio = size.width / 392.0;
      final heightRatio = size.height / 817.0;
      for (int i = 0; i < count; i++) {
        final rainSnow = RainSnowParams(
          widget.viewWidth,
          widget.viewHeight,
          widget.weatherType,
        )..init(widthRatio, heightRatio, _random);
        _rainSnows.add(rainSnow);
      }
    }

    if (_rainSnows.isNotEmpty) {
      _lastElapsed = Duration.zero;
      if (!_ticker.isActive) {
        _ticker.start();
      }
    } else if (_ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    if (_rainSnows.isEmpty || _images.length < 2) return;
    final dtSeconds = _lastElapsed == Duration.zero
        ? (1.0 / 60.0)
        : ((elapsed - _lastElapsed).inMicroseconds / 1000000.0)
            .clamp(0.0, 0.05);
    _lastElapsed = elapsed;
    final step = dtSeconds * 60.0;

    final isSnow = WeatherUtil.isSnow(widget.weatherType);
    final isRainy = WeatherUtil.isRainy(widget.weatherType);
    final rainImgHeight = _images[0].height.toDouble();

    for (final params in _rainSnows) {
      params.y += params.speed * step;
      if (isSnow) {
        final offsetX = sin(params.y / (300 + 50 * params.alpha)) *
            (1 + 0.5 * params.alpha) *
            params.widthRatio *
            step;
        params.x += offsetX;
      }
      if (params.y > params.height / params.scale) {
        params.y = isRainy ? -rainImgHeight : -params.height * params.scale;
        params.reset(_random);
      }
    }

    _tickNotifier.tick();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = SizeInherited.of(context)?.size;
    if (_inheritedSize != size) {
      _inheritedSize = size;
      if (_images.isNotEmpty) {
        _initParams();
      }
    }
  }

  @override
  void didUpdateWidget(WeatherRainSnowBg oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.weatherType != widget.weatherType ||
        oldWidget.viewWidth != widget.viewWidth ||
        oldWidget.viewHeight != widget.viewHeight) {
      _initParams();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _tickNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_images.length < 2 || _rainSnows.isEmpty) {
      return const SizedBox.shrink();
    }
    final isSnow = WeatherUtil.isSnow(widget.weatherType);
    return RepaintBoundary(
      child: CustomPaint(
        painter: RainSnowPainter(
          image: isSnow ? _images[1] : _images[0],
          particles: _rainSnows,
          repaint: _tickNotifier,
        ),
      ),
    );
  }
}

class RainSnowPainter extends CustomPainter {
  final ui.Image image;
  final List<RainSnowParams> particles;
  final Paint _paint = Paint();

  Float32List _transforms = Float32List(0);
  Float32List _rects = Float32List(0);
  Int32List _colors = Int32List(0);
  int _allocatedCount = 0;

  RainSnowPainter({
    required this.image,
    required this.particles,
    required Listenable repaint,
  }) : super(repaint: repaint);

  void _ensureBuffers(int count) {
    if (_allocatedCount == count) return;
    _allocatedCount = count;
    _transforms = Float32List(count * 4);
    _rects = Float32List(count * 4);
    _colors = Int32List(count);

    final imgW = image.width.toDouble();
    final imgH = image.height.toDouble();
    for (int i = 0; i < count; i++) {
      final offset = i * 4;
      _rects[offset] = 0;
      _rects[offset + 1] = 0;
      _rects[offset + 2] = imgW;
      _rects[offset + 3] = imgH;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final count = particles.length;
    if (count == 0) return;

    _ensureBuffers(count);

    for (int i = 0; i < count; i++) {
      final p = particles[i];
      final tOffset = i * 4;
      _transforms[tOffset] = p.scale; // scos (rotation = 0)
      _transforms[tOffset + 1] = 0.0; // ssin
      _transforms[tOffset + 2] = p.x * p.scale; // tx
      _transforms[tOffset + 3] = p.y * p.scale; // ty

      final alphaByte = (p.alpha.clamp(0.0, 1.0) * 255.0).round();
      _colors[i] = (alphaByte << 24) | 0x00FFFFFF;
    }

    canvas.drawRawAtlas(
      image,
      _transforms,
      _rects,
      _colors,
      BlendMode.modulate,
      null,
      _paint,
    );
  }

  @override
  bool shouldRepaint(covariant RainSnowPainter oldDelegate) {
    return oldDelegate.image != image || oldDelegate.particles != particles;
  }
}

class RainSnowParams {
  /// x 坐标
  late double x;

  /// y 坐标
  late double y;

  /// 下落速度
  late double speed;

  /// 绘制的缩放
  late double scale;

  /// 宽度
  final double width;

  /// 高度
  final double height;

  /// 透明度
  late double alpha;

  /// 天气类型
  final WeatherType weatherType;

  late double widthRatio;
  late double heightRatio;

  RainSnowParams(this.width, this.height, this.weatherType);

  void init(double widthRatio, double heightRatio, Random random) {
    this.widthRatio = widthRatio;
    this.heightRatio = max(heightRatio, 0.65);

    reset(random);
    final maxY = max(1, (height / max(scale, 0.1)).toInt());
    y = random.nextInt(maxY).toDouble();
  }

  double _intensityRatio() {
    return switch (weatherType) {
      WeatherType.lightRainy || WeatherType.lightSnow => 0.5,
      WeatherType.middleRainy || WeatherType.middleSnow => 0.75,
      _ => 1.0,
    };
  }

  /// 当雨滴/雪花移出屏幕时，重置参数
  void reset(Random random) {
    final ratio = _intensityRatio();
    final randFactor = 0.4 + 0.6 * random.nextDouble();
    if (WeatherUtil.isRainy(weatherType)) {
      scale = randFactor * 1.2;
      speed = 30 * randFactor * ratio * heightRatio;
      alpha = randFactor * 0.6;
    } else {
      scale = randFactor * 0.8 * heightRatio;
      speed = 8 * randFactor * ratio * heightRatio;
      alpha = randFactor;
    }
    final maxX = max(1, (width * 1.2 ~/ max(scale, 0.1)));
    x = random.nextInt(maxX).toDouble() - (width * 0.1 / max(scale, 0.1));
  }
}
