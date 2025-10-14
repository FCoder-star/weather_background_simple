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
    with SingleTickerProviderStateMixin, WidgetsBindingObserver, RouteAware {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 初始化动画控制器
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    // 配置动画行为
    if (widget.repeat) {
      _controller.repeat(reverse: true);
    } else {
      _controller.forward();
    }

    // 创建带曲线效果的动画
    _animation = CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    ).drive(
      Tween<double>(
        begin: widget.beginScale,
        end: widget.endScale,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didPushNext() {
    _controller.stop();
  }

  @override
  void didPopNext() {
    if (widget.repeat) {
      _controller.repeat(reverse: true);
    } else {
      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return TickerMode(
      enabled: ModalRoute.of(context)?.isCurrent ?? false,
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: _animation,
            builder: (context, _) {
              return Transform.scale(
                scale: _animation.value,
                child: Container(
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: widget.image,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              );
            },
          ),
          if (widget.child != null) widget.child!,
        ],
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _controller.stop();
    } else if (state == AppLifecycleState.resumed) {
      _controller.repeat();
    }
  }
}
