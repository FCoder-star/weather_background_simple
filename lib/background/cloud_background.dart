import 'dart:math';
import 'package:flutter/material.dart';

/// CloudBackground
///
/// 负责绘制多朵在屏幕上水平滚动的云。支持两层/多层云动画，
/// 通过不同的 `AnimationController` 和延迟启动实现云的错落重复运动。
/// 常用配置：云图片路径、宽高、顶部位置、运动时长。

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
  // If true, the layer will softly fade in/out during its animation cycle
  final bool fade;
  // Random phase offset so layers don't sway in sync
  final double phase;

  late final AnimationController controller;
  late final Animation<double> animation;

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
    // sway removed — keep phase and fade only
    this.fade = false,
    double? phase,
  }) : phase = phase ?? (Random().nextDouble() * 2 * pi);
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
        // sway removed for this layer; keep subtle fade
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
        // sway removed for this layer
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
        // sway removed for this layer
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
        // sway removed for this layer
        fade: true,
      ),
    ];

    for (var layer in _layers) {
      layer.controller =
          AnimationController(duration: layer.duration, vsync: this);
      layer.animation = Tween(begin: 0.0, end: 1.0).animate(layer.controller);

      if (layer.startDelay > Duration.zero) {
        Future.delayed(layer.startDelay, () {
          if (!mounted) return;
          if (layer.repeat) {
            layer.controller.repeat();
          } else {
            layer.controller.forward();
          }
        });
      } else {
        if (layer.repeat) {
          layer.controller.repeat();
        } else {
          layer.controller.forward();
        }
      }
    }
  }

  @override
  void dispose() {
    for (var layer in _layers) {
      layer.controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return Stack(
      children: _layers.map((layer) {
        return AnimatedBuilder(
          animation: layer.controller,
          builder: (context, child) {
            final value = layer.animation.value;
            final left = layer.negativeLeft
                ? -layer.width * value
                : screenWidth - (screenWidth + layer.width) * value;

            final image = Image.asset(
              layer.asset,
              width: layer.width,
              height: layer.height,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.low,
              isAntiAlias: false,
            );

            // vertical sway removed — keep clouds at their configured top
            final currentTop = layer.top;

            // compute fade factor if enabled (triangle wave)
            double fadeFactor = 1.0;
            if (layer.fade) {
              fadeFactor = 1.0 - ((value - 0.5).abs() * 2.0);
              fadeFactor = fadeFactor.clamp(0.0, 1.0);
            }

            final finalOpacity = (layer.opacity * fadeFactor).clamp(0.0, 1.0);

            final content = Opacity(opacity: finalOpacity, child: image);

            return Positioned(left: left, top: currentTop, child: content);
          },
        );
      }).toList(),
    );
  }
}
