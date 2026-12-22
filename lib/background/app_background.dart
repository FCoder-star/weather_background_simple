import 'package:flutter/material.dart';
import 'package:weather_background_simple/background/animated_background.dart';
import 'package:weather_background_simple/background/weather_bg.dart';
import 'package:weather_background_simple/background/weather_type.dart';

/// AppBackground
///
/// 项目通用的背景容器，根据传入的参数决定显示哪种背景：
/// - 当 `isWeather` 为 true、`weatherType` 非空且未开启模糊时，使用 `WeatherBg` 绘制天气动态背景；
/// - 当 `showBlur` 为 true 时，显示静态背景图（用于模糊/背景覆盖场景）；
/// - 否则使用 `AnimatedBackground` 给图片添加平滑缩放动画。
class AppBackground extends StatelessWidget {
  final bool showBlur;
  final bool isWeather;
  final String backgroundImagePath;
  final WeatherType? weatherType;

  const AppBackground({
    super.key,
    this.showBlur = false,
    required this.isWeather,
    required this.backgroundImagePath,
    required this.weatherType,
  });

  @override
  Widget build(BuildContext context) {
    final type = weatherType;
    if (isWeather && !showBlur && type != null) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final fallbackSize = MediaQuery.sizeOf(context);
          final width = constraints.hasBoundedWidth
              ? constraints.maxWidth
              : fallbackSize.width;
          final height = constraints.hasBoundedHeight
              ? constraints.maxHeight
              : fallbackSize.height;
          return WeatherBg(
            weatherType: type,
            bgPath: backgroundImagePath,
            width: width,
            height: height,
          );
        },
      );
    }

    if (showBlur) {
      return SizedBox.expand(
        child: DecoratedBox(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(backgroundImagePath),
              fit: BoxFit.cover,
            ),
          ),
        ),
      );
    }

    return AnimatedBackground(image: AssetImage(backgroundImagePath));
  }
}
