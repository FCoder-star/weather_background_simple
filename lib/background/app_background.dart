import 'package:flutter/material.dart';
import 'package:weather_background_simple/background/animated_background.dart';
import 'package:weather_background_simple/background/weahter_bg.dart';
import 'package:weather_background_simple/background/weather_type.dart';

/// AppBackground
///
/// 项目通用的背景容器，根据传入的参数决定显示哪种背景：
/// - 当 `isWeather` 为 true 且没有模糊时，使用 `WeatherBg` 绘制天气动态背景；
/// - 当 `showBlur` 为 true 时，显示静态图片（用于模糊/背景覆盖场景）；
/// - 否则使用 `AnimatedBackground` 给图片添加平滑缩放动画。

class AppBackground extends StatefulWidget {
  final bool showBlur;
  final bool isWeather;
  final String backgroundImagePath;
  final WeatherType? weatherType;

  const AppBackground(
      {super.key,
      this.showBlur = false,
      required this.isWeather,
      required this.backgroundImagePath,
      required this.weatherType});

  @override
  State<AppBackground> createState() => _AppBackgroundState();
}

class _AppBackgroundState extends State<AppBackground> {
  @override
  Widget build(BuildContext context) {
    if (widget.isWeather && !widget.showBlur) {
      return WeatherBg(
        weatherType: widget.weatherType!,
        bgPath: widget.backgroundImagePath,
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,
      );
    }

    if (widget.showBlur) {
      return Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
            image:
                DecorationImage(image: AssetImage(widget.backgroundImagePath))),
      );
    }

    return AnimatedBackground(image: AssetImage(widget.backgroundImagePath));
  }
}
