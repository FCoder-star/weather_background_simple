import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:weather_background_simple/background/image_util.dart';
import 'package:weather_background_simple/background/weather_bg.dart';
import 'package:weather_background_simple/background/weather_type.dart';

/// 雷暴动画层
///
/// 负责闪电效果的控制与绘制：
/// - 并发加载并缓存 5 张闪电图片，每轮随机选取 3 张
/// - 通过 `CustomPainter(repaint: _controller)` 直接驱动重绘，避免每帧触发 3 次 `setState`
/// - 使用 `Paint.color` 控制透明度，避免每帧分配 `ColorFilter.matrix`
class WeatherThunderBg extends StatefulWidget {
  final WeatherType weatherType;

  const WeatherThunderBg({super.key, required this.weatherType});

  @override
  State<WeatherThunderBg> createState() => _WeatherThunderBgState();
}

class _WeatherThunderBgState extends State<WeatherThunderBg>
    with SingleTickerProviderStateMixin {
  static final Random _random = Random();
  static const List<String> _assetNames = [
    'lightning0.webp',
    'lightning1.webp',
    'lightning2.webp',
    'lightning3.webp',
    'lightning4.webp',
  ];

  List<ui.Image> _images = const [];
  late final AnimationController _controller;
  late final List<Animation<double>> _flashAnimations;
  final List<ThunderParams> _thunderParams = [];
  Timer? _restartTimer;
  Size? _lastSize;

  @override
  void initState() {
    super.initState();
    _initAnim();
    _fetchImages();
  }

  Future<void> _fetchImages() async {
    final images = await ImageUtils.preload(_assetNames);
    if (!mounted) return;
    _images = images;
    _initThunderParams();
    setState(() {});
  }

  Animation<double> _buildFlashAnimation(double begin, double end) {
    return TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 1,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 3,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(begin, end, curve: Curves.ease),
      ),
    );
  }

  /// 初始化闪电动画：将三道闪电作为一组循环播放展示
  void _initAnim() {
    _controller =
        AnimationController(duration: const Duration(seconds: 3), vsync: this);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _controller.reset();
        _restartTimer?.cancel();
        _restartTimer = Timer(const Duration(milliseconds: 50), () {
          if (!mounted) return;
          _initThunderParams();
        });
      }
    });

    _flashAnimations = [
      _buildFlashAnimation(0.0, 0.3),
      _buildFlashAnimation(0.2, 0.5),
      _buildFlashAnimation(0.6, 0.9),
    ];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = SizeInherited.of(context)?.size ?? MediaQuery.sizeOf(context);
    if (_lastSize != size) {
      _lastSize = size;
      if (_images.isNotEmpty) {
        _initThunderParams();
      }
    }
  }

  @override
  void dispose() {
    _restartTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// 初始化雷暴参数并启动新一轮播放
  void _initThunderParams() {
    if (_images.isEmpty || !mounted) return;
    final size = _lastSize ?? MediaQuery.sizeOf(context);
    final width = size.width;
    final height = size.height;
    final widthRatio = width / 392.0;

    _thunderParams.clear();
    for (var i = 0; i < _flashAnimations.length; i++) {
      final param = ThunderParams(
        _images[_random.nextInt(_images.length)],
        width,
        height,
        widthRatio,
      )..reset(_random);
      _thunderParams.add(param);
    }
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    if (_thunderParams.isEmpty || widget.weatherType != WeatherType.thunder) {
      return const SizedBox.shrink();
    }
    return RepaintBoundary(
      child: CustomPaint(
        painter: ThunderPainter(
          thunderParams: _thunderParams,
          flashAnimations: _flashAnimations,
          repaint: _controller,
        ),
      ),
    );
  }
}

class ThunderPainter extends CustomPainter {
  final Paint _paint = Paint();
  final List<ThunderParams> thunderParams;
  final List<Animation<double>> flashAnimations;

  ThunderPainter({
    required this.thunderParams,
    required this.flashAnimations,
    required Listenable repaint,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    final count = min(thunderParams.length, flashAnimations.length);
    for (var i = 0; i < count; i++) {
      final alpha = flashAnimations[i].value.clamp(0.0, 1.0);
      if (alpha <= 0.001) continue;
      _drawThunder(thunderParams[i], alpha, canvas);
    }
  }

  void _drawThunder(ThunderParams params, double alpha, Canvas canvas) {
    canvas.save();
    _paint.color = Color.fromRGBO(255, 255, 255, alpha);
    canvas.scale(params.widthRatio * 1.2);
    canvas.drawImage(params.image, Offset(params.x, params.y), _paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ThunderPainter oldDelegate) {
    return oldDelegate.thunderParams != thunderParams ||
        oldDelegate.flashAnimations != flashAnimations;
  }
}

class ThunderParams {
  final ui.Image image;
  late double x;
  late double y;
  final double width;
  final double height;
  final double widthRatio;

  int get imgWidth => image.width;
  int get imgHeight => image.height;

  ThunderParams(this.image, this.width, this.height, this.widthRatio);

  /// 重置闪电图片的位置信息
  void reset(Random random) {
    final scale = max(widthRatio * 1.2, 0.1);
    final scaledViewWidth = width / scale;
    x = random.nextDouble() * scaledViewWidth * 0.6 - imgWidth / 3;
    y = random.nextDouble() * -0.05 * height;
  }
}
