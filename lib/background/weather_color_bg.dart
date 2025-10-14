import 'package:flutter/material.dart';
import 'package:weather_background_simple/background/weather_type.dart';

/// WeatherColorBg
///
/// 简单的容器组件，用于渲染背景图片或颜色（当前实现通过 `AssetImage` 填充背景）。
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
    return Container(
      height: double.infinity,
      width: double.infinity,
      decoration: BoxDecoration(
          image: DecorationImage(image: AssetImage(bgPath), fit: BoxFit.cover)),
    );
  }
}
