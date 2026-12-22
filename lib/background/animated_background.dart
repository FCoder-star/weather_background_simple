import 'package:flutter/material.dart';

/// AnimatedBackground
///
/// 一个通用的背景缩放动画组件。它会在给定的 `image` 上应用一个缓慢的缩放动画，
/// 常用于页面背景的轻微视差/动态效果。支持：
/// - 自定义动画时长（`duration`）
/// - 缩放起止值（`beginScale` / `endScale`）
/// - 曲线（`curve`）
/// - 是否循环（`repeat`）
/// - 可选子组件 `child`，会叠加在背景之上
class AnimatedBackground extends StatefulWidget {
  final ImageProvider image;
  final Duration duration;
  final double beginScale;
  final double endScale;
  final Curve curve;
  final bool repeat;
  final Widget? child;

  const AnimatedBackground({
    super.key,
    required this.image,
    this.duration = const Duration(seconds: 35),
    this.beginScale = 1.0,
    this.endScale = 1.5,
    this.curve = Curves.linear,
    this.repeat = true,
    this.child,
  })  : assert(beginScale > 0, 'Scale must be positive'),
        assert(endScale > 0, 'Scale must be positive');

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  late CurvedAnimation _curvedAnimation;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _configureAnimation();
    _startAnimation();
  }

  void _configureAnimation() {
    _curvedAnimation = CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    );
    _animation = Tween<double>(
      begin: widget.beginScale,
      end: widget.endScale,
    ).animate(_curvedAnimation);
  }

  void _startAnimation() {
    if (widget.repeat) {
      _controller.repeat(reverse: true);
    } else {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(AnimatedBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.curve != widget.curve ||
        oldWidget.beginScale != widget.beginScale ||
        oldWidget.endScale != widget.endScale) {
      _curvedAnimation.dispose();
      _configureAnimation();
    }
    if (oldWidget.repeat != widget.repeat) {
      _startAnimation();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _curvedAnimation.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _controller.stop(canceled: false);
    } else if (state == AppLifecycleState.resumed) {
      if (widget.repeat) {
        _controller.repeat(reverse: true);
      } else if (!_controller.isCompleted) {
        _controller.forward();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return TickerMode(
      enabled: ModalRoute.of(context)?.isCurrent ?? true,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: ScaleTransition(
                scale: _animation,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: widget.image,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ),
            if (widget.child != null) widget.child!,
          ],
        ),
      ),
    );
  }
}
