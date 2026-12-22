import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:weather_background_simple/background/image_util.dart';
import 'package:weather_background_simple/background/weather_bg.dart';
import 'package:weather_background_simple/background/weather_type.dart';

/// 花瓣动画层
///
/// 基于 `CustomPainter` + `canvas.drawRawAtlas` 的双层花瓣下落动画：
/// - 支持 light/middle/heavy 三档花瓣密度
/// - 使用 `Ticker` 按真实帧间隔（delta time）更新位置与旋转，不同刷新率下速度一致
/// - 通过 `ChangeNotifier` 驱动重绘，零 `setState`、零每帧 `Paint`/`ColorFilter` 分配
class WeatherFlowerBg extends StatefulWidget {
  final WeatherType weatherType;
  final double viewWidth;
  final double viewHeight;

  const WeatherFlowerBg({
    super.key,
    required this.weatherType,
    required this.viewWidth,
    required this.viewHeight,
  });

  @override
  State<WeatherFlowerBg> createState() => _WeatherFlowerBgState();
}

class _FlowerTickNotifier extends ChangeNotifier {
  void tick() => notifyListeners();
}

class _WeatherFlowerBgState extends State<WeatherFlowerBg>
    with SingleTickerProviderStateMixin {
  static final Random _random = Random();

  List<ui.Image> _images = const [];
  late final Ticker _ticker;
  final _FlowerTickNotifier _tickNotifier = _FlowerTickNotifier();
  final List<FlowerParams> _flowers = [];
  final List<FlowerParams> _flowersTwo = [];
  Duration _lastElapsed = Duration.zero;
  Size? _inheritedSize;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _fetchImages();
  }

  Future<void> _fetchImages() async {
    final images =
        await ImageUtils.preload(const ['petals1.webp', 'petals2.webp']);
    if (!mounted) return;
    _images = images;
    _initParams();
    setState(() {});
  }

  int _petalCount(WeatherType type) {
    return switch (type) {
      WeatherType.lightFlower => 30,
      WeatherType.middleFlower => 100,
      WeatherType.heavyFlower => 200,
      _ => 0,
    };
  }

  void _initParams() {
    if (_images.length < 2 || widget.viewWidth <= 0 || widget.viewHeight <= 0) {
      return;
    }
    _flowers.clear();
    _flowersTwo.clear();

    if (WeatherUtil.isFlower(widget.weatherType)) {
      final count = _petalCount(widget.weatherType);
      final size = _inheritedSize ?? Size(widget.viewWidth, widget.viewHeight);
      final widthRatio = size.width / 392.0 / 2.0;
      final heightRatio = size.height / 817.0 / 2.0;
      final minSpacing = 36.0 * heightRatio;
      final imageHeight = _images[0].height.toDouble();
      final jitterRange = widget.viewHeight / max(6, count);

      for (int i = 0; i < count; i++) {
        _flowers.add(
          _createInitialPetal(
            baseY: (i / max(1, count)) * widget.viewHeight,
            jitterRange: jitterRange,
            minSpacing: minSpacing,
            imageHeight: imageHeight,
            widthRatio: widthRatio,
            heightRatio: heightRatio,
            existing: _flowers,
            preferPositiveShift: true,
          ),
        );
        _flowersTwo.add(
          _createInitialPetal(
            baseY: ((i + 0.5) / max(1, count)) * widget.viewHeight,
            jitterRange: jitterRange,
            minSpacing: minSpacing,
            imageHeight: imageHeight,
            widthRatio: widthRatio,
            heightRatio: heightRatio,
            existing: _flowersTwo,
            preferPositiveShift: false,
          ),
        );
      }
    }

    if (_flowers.isNotEmpty) {
      _lastElapsed = Duration.zero;
      if (!_ticker.isActive) {
        _ticker.start();
      }
    } else if (_ticker.isActive) {
      _ticker.stop();
    }
  }

  FlowerParams _createInitialPetal({
    required double baseY,
    required double jitterRange,
    required double minSpacing,
    required double imageHeight,
    required double widthRatio,
    required double heightRatio,
    required List<FlowerParams> existing,
    required bool preferPositiveShift,
  }) {
    final flower = FlowerParams(
      widget.viewWidth,
      widget.viewHeight,
      widget.weatherType,
    )..init(widthRatio, heightRatio, _random);

    final jitter = (_random.nextDouble() - 0.5) * jitterRange;
    flower.y = (baseY + jitter).clamp(-imageHeight, widget.viewHeight);

    for (int attempts = 0; attempts < 12; attempts++) {
      bool collision = false;
      for (final other in existing) {
        if ((other.y - flower.y).abs() < minSpacing) {
          collision = true;
          break;
        }
      }
      if (!collision) break;
      final sign = (attempts.isEven == preferPositiveShift) ? 1 : -1;
      flower.y = (flower.y + minSpacing * sign * (0.5 + _random.nextDouble()))
          .clamp(-imageHeight, widget.viewHeight);
    }
    return flower;
  }

  void _onTick(Duration elapsed) {
    if (_images.length < 2 || _flowers.isEmpty) return;
    final dtSeconds = _lastElapsed == Duration.zero
        ? (1.0 / 60.0)
        : ((elapsed - _lastElapsed).inMicroseconds / 1000000.0)
            .clamp(0.0, 0.05);
    _lastElapsed = elapsed;
    final step = dtSeconds * 60.0;

    _updateLayer(_flowers, _images[0].height.toDouble(), step);
    _updateLayer(_flowersTwo, _images[1].height.toDouble(), step);
    _tickNotifier.tick();
  }

  void _updateLayer(
    List<FlowerParams> petals,
    double imageHeight,
    double step,
  ) {
    for (final params in petals) {
      params.y += params.speed * step;

      final offsetX = params.direction *
          sin(params.y / (500 + 100 * params.alpha)) *
          (0.6 + 0.3 * params.alpha) *
          params.widthRatio *
          0.5 *
          step;
      params.x += offsetX;
      params.rotation += params.rotationSpeed * step;

      final petalHeight = imageHeight * params.scale;
      if (params.y - petalHeight > params.height) {
        params.reset(_random);
        final chance = _random.nextDouble();
        if (chance < 0.7) {
          params.y = -_random.nextDouble() * (petalHeight * 0.5);
        } else if (chance < 0.95) {
          params.y = _random.nextDouble() * (params.height * 0.15);
        } else {
          params.y = -_random.nextDouble() * params.height * 0.2;
        }
        params.x += (_random.nextDouble() - 0.5) * petalHeight;
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = SizeInherited.of(context)?.size;
    if (_inheritedSize != size) {
      _inheritedSize = size;
      if (_images.length >= 2) {
        _initParams();
      }
    }
  }

  @override
  void didUpdateWidget(WeatherFlowerBg oldWidget) {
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
    if (_images.length < 2 || _flowers.isEmpty) {
      return const SizedBox.shrink();
    }
    return RepaintBoundary(
      child: CustomPaint(
        painter: FlowerPainter(
          imageOne: _images[0],
          imageTwo: _images[1],
          flowersOne: _flowers,
          flowersTwo: _flowersTwo,
          repaint: _tickNotifier,
        ),
      ),
    );
  }
}

class _AtlasLayerBuffer {
  Float32List transforms = Float32List(0);
  Float32List rects = Float32List(0);
  Int32List colors = Int32List(0);
  int _count = 0;

  void ensure(int count, ui.Image image) {
    if (_count == count) return;
    _count = count;
    transforms = Float32List(count * 4);
    rects = Float32List(count * 4);
    colors = Int32List(count);

    final imgW = image.width.toDouble();
    final imgH = image.height.toDouble();
    for (int i = 0; i < count; i++) {
      final offset = i * 4;
      rects[offset] = 0;
      rects[offset + 1] = 0;
      rects[offset + 2] = imgW;
      rects[offset + 3] = imgH;
    }
  }
}

class FlowerPainter extends CustomPainter {
  final ui.Image imageOne;
  final ui.Image imageTwo;
  final List<FlowerParams> flowersOne;
  final List<FlowerParams> flowersTwo;

  final Paint _paint = Paint()..isAntiAlias = true;
  final _AtlasLayerBuffer _bufferOne = _AtlasLayerBuffer();
  final _AtlasLayerBuffer _bufferTwo = _AtlasLayerBuffer();

  FlowerPainter({
    required this.imageOne,
    required this.imageTwo,
    required this.flowersOne,
    required this.flowersTwo,
    required Listenable repaint,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    _drawLayer(canvas, imageOne, flowersOne, _bufferOne);
    _drawLayer(canvas, imageTwo, flowersTwo, _bufferTwo);
  }

  void _drawLayer(
    Canvas canvas,
    ui.Image image,
    List<FlowerParams> petals,
    _AtlasLayerBuffer buffer,
  ) {
    final count = petals.length;
    if (count == 0) return;

    buffer.ensure(count, image);
    final imgHalfW = image.width * 0.5;
    final imgHalfH = image.height * 0.5;

    for (int i = 0; i < count; i++) {
      final p = petals[i];
      final scos = cos(p.rotation) * p.scale;
      final ssin = sin(p.rotation) * p.scale;
      final cx = p.x + imgHalfW * p.scale;
      final cy = p.y + imgHalfH * p.scale;

      final offset = i * 4;
      buffer.transforms[offset] = scos;
      buffer.transforms[offset + 1] = ssin;
      buffer.transforms[offset + 2] = cx - scos * imgHalfW + ssin * imgHalfH;
      buffer.transforms[offset + 3] = cy - ssin * imgHalfW - scos * imgHalfH;

      final alphaByte = (p.alpha.clamp(0.0, 1.0) * 255.0).round();
      buffer.colors[i] = (alphaByte << 24) | 0x00FFFFFF;
    }

    canvas.drawRawAtlas(
      image,
      buffer.transforms,
      buffer.rects,
      buffer.colors,
      BlendMode.modulate,
      null,
      _paint,
    );
  }

  @override
  bool shouldRepaint(covariant FlowerPainter oldDelegate) {
    return oldDelegate.imageOne != imageOne ||
        oldDelegate.imageTwo != imageTwo ||
        oldDelegate.flowersOne != flowersOne ||
        oldDelegate.flowersTwo != flowersTwo;
  }
}

class FlowerParams {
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

  late double rotation;
  late double rotationSpeed;
  late int direction; // -1 向左，1 向右

  /// 天气类型
  final WeatherType weatherType;

  late double widthRatio;
  late double heightRatio;

  FlowerParams(this.width, this.height, this.weatherType);

  void init(double widthRatio, double heightRatio, Random random) {
    this.widthRatio = widthRatio;
    this.heightRatio = max(heightRatio, 0.65);
    direction = random.nextBool() ? 1 : -1;

    reset(random);
    final maxStart = (height / max(scale, 0.1)).toInt();
    y = random.nextInt(max(1, maxStart)).toDouble();
  }

  double _intensityRatio() {
    return switch (weatherType) {
      WeatherType.lightFlower => 0.5,
      WeatherType.middleFlower => 0.75,
      _ => 1.0,
    };
  }

  void reset(Random random) {
    final ratio = _intensityRatio();
    final randFactor = 0.4 + 0.6 * random.nextDouble();
    scale = randFactor * 0.8 * heightRatio;
    speed = (8 * randFactor * ratio * heightRatio) / 8;
    alpha = 1.0;
    rotation = random.nextDouble() * 2 * pi;
    rotationSpeed = (random.nextDouble() - 0.5) * 0.03;

    final safeScale = max(scale, 0.1);
    final maxX = max(1, (width * 1.2 ~/ safeScale));
    x = random.nextInt(maxX).toDouble() - (width * 0.1 / safeScale);

    if (x < 15 || x > width - 15) {
      final maxRange = max(1, (width - 30).toInt());
      x = random.nextInt(maxRange).toDouble() + 15;
    }

    final r = random.nextDouble();
    if (r < 0.75) {
      y = -random.nextDouble() * 20.0;
    } else if (r < 0.95) {
      y = random.nextDouble() * (height * 0.12);
    } else {
      y = -random.nextDouble() * height * 0.3;
    }
  }
}
