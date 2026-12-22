import 'dart:async';

import 'package:flutter/material.dart';

/// CloudBackground
///
/// 负责绘制多朵在屏幕上水平滚动的云。支持多层云动画，
/// 通过不同的 `AnimationController` 和延迟启动实现云的错落重复运动。
/// 使用 `Transform.translate` 避免每帧触发 layout，并通过 `Image.asset(opacity: ...)`
/// 避免 `Opacity` 组件带来的额外离屏 `saveLayer` 开销。
class CloudBackground extends StatefulWidget {
  final String cloud1Asset;
  final String cloud2Asset;
  final Duration cloud1Duration;
  final Duration cloud2Duration;
  final double cloud1Width;
  final double cloud1Height;
  final double cloud2Width;
  final double cloud2Height;
  final double cloud1Top;
  final double cloud2Top;

  const CloudBackground({
    super.key,
    required this.cloud1Asset,
    required this.cloud2Asset,
    this.cloud1Duration = const Duration(seconds: 20),
    this.cloud2Duration = const Duration(seconds: 25),
    this.cloud1Width = 100,
    this.cloud1Height = 60,
    this.cloud2Width = 120,
    this.cloud2Height = 80,
    this.cloud1Top = 100,
    this.cloud2Top = 200,
  });

  @override
  State<CloudBackground> createState() => _CloudBackgroundState();
}

class _CloudLayer {
  final String asset;
  final double width;
  final double height;
  final double top;
  final Duration duration;
  final Duration startDelay;
  final bool repeat;
  final double opacity;
  final bool negativeLeft;
  final bool fade;

  late final AnimationController controller;
  late final Animation<double> opacityAnimation;
  Timer? delayTimer;

  _CloudLayer({
    required this.asset,
    required this.width,
    required this.height,
    required this.top,
    required this.duration,
    this.startDelay = Duration.zero,
    this.repeat = true,
    this.opacity = 1.0,
    this.negativeLeft = false,
    this.fade = false,
  });

  void dispose() {
    delayTimer?.cancel();
    controller.dispose();
  }
}

/// 将 [0, 1] 进度映射为三角波淡入淡出透明度，避免使用 `Opacity` saveLayer。
class _TriangleFadeAnimation extends Animation<double>
    with AnimationWithParentMixin<double> {
  @override
  final Animation<double> parent;
  final double baseOpacity;

  _TriangleFadeAnimation(this.parent, this.baseOpacity);

  @override
  double get value {
    final fadeFactor = (1.0 - (parent.value - 0.5).abs() * 2.0).clamp(0.0, 1.0);
    return (baseOpacity * fadeFactor).clamp(0.0, 1.0);
  }
}

class _CloudBackgroundState extends State<CloudBackground>
    with TickerProviderStateMixin {
  late final List<_CloudLayer> _layers;

  @override
  void initState() {
    super.initState();

    _layers = [
      _CloudLayer(
        asset: widget.cloud1Asset,
        width: widget.cloud1Width,
        height: widget.cloud1Height,
        top: widget.cloud1Top,
        duration: widget.cloud1Duration,
        startDelay:
            Duration(seconds: (widget.cloud1Duration.inSeconds / 4).toInt()),
        repeat: true,
        opacity: 0.4,
        negativeLeft: false,
        fade: true,
      ),
      _CloudLayer(
        asset: widget.cloud2Asset,
        width: widget.cloud2Width,
        height: widget.cloud2Height,
        top: widget.cloud2Top,
        duration: widget.cloud2Duration,
        repeat: true,
        negativeLeft: false,
      ),
      _CloudLayer(
        asset: widget.cloud2Asset,
        width: widget.cloud2Width,
        height: widget.cloud2Height,
        top: widget.cloud2Top,
        duration: widget.cloud2Duration,
        startDelay:
            Duration(seconds: (widget.cloud2Duration.inSeconds / 2).toInt()),
        repeat: true,
        negativeLeft: false,
      ),
      _CloudLayer(
        asset: widget.cloud2Asset,
        width: widget.cloud2Width,
        height: widget.cloud2Height,
        top: widget.cloud2Top,
        duration:
            Duration(seconds: (widget.cloud2Duration.inSeconds / 2).toInt()),
        repeat: false,
        negativeLeft: true,
        fade: true,
      ),
    ];

    for (final layer in _layers) {
      layer.controller =
          AnimationController(duration: layer.duration, vsync: this);
      layer.opacityAnimation = layer.fade
          ? _TriangleFadeAnimation(layer.controller, layer.opacity)
          : AlwaysStoppedAnimation<double>(layer.opacity.clamp(0.0, 1.0));

      void start() {
        if (!mounted) return;
        if (layer.repeat) {
          layer.controller.repeat();
        } else {
          layer.controller.forward();
        }
      }

      if (layer.startDelay > Duration.zero) {
        layer.delayTimer = Timer(layer.startDelay, start);
      } else {
        start();
      }
    }
  }

  @override
  void dispose() {
    for (final layer in _layers) {
      layer.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    return RepaintBoundary(
      child: Stack(
        children: [
          for (final layer in _layers)
            Positioned(
              left: 0,
              top: layer.top,
              child: AnimatedBuilder(
                animation: layer.controller,
                child: Image.asset(
                  layer.asset,
                  width: layer.width,
                  height: layer.height,
                  fit: BoxFit.cover,
                  opacity: layer.opacityAnimation,
                  filterQuality: FilterQuality.low,
                  isAntiAlias: false,
                ),
                builder: (context, child) {
                  final value = layer.controller.value;
                  final dx = layer.negativeLeft
                      ? -layer.width * value
                      : screenWidth - (screenWidth + layer.width) * value;
                  return Transform.translate(
                    offset: Offset(dx, 0),
                    child: child,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
