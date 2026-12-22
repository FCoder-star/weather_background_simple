import 'package:flutter/material.dart';
import 'package:weather_background_simple/background/weather_type.dart';

/// WeatherColorBg
///
/// 简单的容器组件，用于渲染背景图片或天气渐变色（当 `bgPath` 为空时回退到 `WeatherUtil.getColor` 渐变）。
/// 在 `WeatherBg` 中作为最底层背景使用，后续会在其上叠加云、雨雪等效果。
class WeatherColorBg extends StatelessWidget {
  final WeatherType weatherType;
  final String bgPath;
  final double? height;

  const WeatherColorBg({
    super.key,
    required this.weatherType,
    required this.bgPath,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final decoration = bgPath.isNotEmpty
        ? BoxDecoration(
            image: DecorationImage(
              image: AssetImage(bgPath),
              fit: BoxFit.cover,
            ),
          )
        : BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: WeatherUtil.getColor(weatherType),
            ),
          );

    return SizedBox(
      width: double.infinity,
      height: height ?? double.infinity,
      child: DecoratedBox(decoration: decoration),
    );
  }
}
