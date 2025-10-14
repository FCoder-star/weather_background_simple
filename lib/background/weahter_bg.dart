import 'package:flutter/material.dart';
import 'package:weather_background_simple/background/weather_color_bg.dart';
import 'package:weather_background_simple/background/weather_flower_bg.dart';
import 'package:weather_background_simple/background/weather_rain_snow_bg.dart';
import 'package:weather_background_simple/background/weather_thunder_bg.dart';
import 'package:weather_background_simple/background/weather_type.dart';

import 'cloud_background.dart';

/// WeatherBg
///
/// 应用的天气背景容器，负责将颜色背景、云层、雨雪、雷暴、花瓣等不同效果组合在一起，
/// 并支持在天气类型变化时做平滑的 cross-fade（通过 `AnimatedCrossFade` 实现）。
///
/// 主要组成：
/// - `WeatherColorBg`：渲染背景图片/颜色
/// - `CloudBackground`：云层效果（可选）
/// - `WeatherRainSnowBg`：雨/雪粒子层（可选）
/// - `WeatherThunderBg`：雷暴闪电（可选）
/// - `WeatherFlowerBg`：花瓣粒子（可选）
// imports above are sufficient

/// 最核心的类，集合背景&雷&雨雪&晴晚&流星效果
/// 1. 支持动态切换大小
/// 2. 支持渐变过度
class WeatherBg extends StatefulWidget {
  final WeatherType weatherType;
  final double width;
  final double height;
  final String bgPath;

  const WeatherBg({
    Key? key,
    required this.weatherType,
    required this.width,
    required this.height,
    required this.bgPath,
  }) : super(key: key);

  @override
  _WeatherBgState createState() => _WeatherBgState();
}

class _WeatherBgState extends State<WeatherBg>
    with SingleTickerProviderStateMixin {
  WeatherType? _oldWeatherType;
  bool needChange = false;
  var state = CrossFadeState.showSecond;

  @override
  void didUpdateWidget(WeatherBg oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.weatherType != oldWidget.weatherType) {
      // 如果类别发生改变，需要 start 渐变动画
      _oldWeatherType = oldWidget.weatherType;
      needChange = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    var oldBgWidget;
    if (_oldWeatherType != null) {
      oldBgWidget = WeatherItemBg(
        weatherType: _oldWeatherType!,
        width: widget.width,
        height: widget.height,
        bgPath: widget.bgPath,
      );
    }
    var currentBgWidget = WeatherItemBg(
      weatherType: widget.weatherType,
      width: widget.width,
      height: widget.height,
      bgPath: widget.bgPath,
    );
    if (oldBgWidget == null) {
      oldBgWidget = currentBgWidget;
    }
    var firstWidget = currentBgWidget;
    var secondWidget = currentBgWidget;
    if (needChange) {
      if (state == CrossFadeState.showSecond) {
        state = CrossFadeState.showFirst;
        firstWidget = currentBgWidget;
        secondWidget = oldBgWidget;
      } else {
        state = CrossFadeState.showSecond;
        secondWidget = currentBgWidget;
        firstWidget = oldBgWidget;
      }
    }
    needChange = false;
    return SizeInherited(
      size: Size(widget.width, widget.height),
      child: AnimatedCrossFade(
        firstChild: firstWidget,
        secondChild: secondWidget,
        duration: Duration(milliseconds: 300),
        crossFadeState: state,
      ),
    );
  }
}

class WeatherItemBg extends StatelessWidget {
  final WeatherType weatherType;
  final String bgPath;
  final double? width;
  final double? height;

  const WeatherItemBg({
    Key? key,
    required this.weatherType,
    required this.bgPath,
    this.width,
    this.height,
  }) : super(key: key);

  /// 构建雷暴效果
  Widget _buildThunderBg() {
    if (weatherType == WeatherType.thunder) {
      return WeatherThunderBg(
        weatherType: weatherType,
      );
    }
    return Container();
  }

  /// 构建雨雪背景效果
  Widget _buildRainSnowBg() {
    if (WeatherUtil.isSnowRain(weatherType)) {
      return WeatherRainSnowBg(
        weatherType: weatherType,
        viewWidth: width ?? 0,
        viewHeight: height ?? 0,
      );
    }
    return Container();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: ClipRect(
        child: Stack(
          children: [
            WeatherColorBg(weatherType: weatherType, bgPath: bgPath),
            _buildCloudBg(context),
            _buildRainSnowBg(),
            _buildThunderBg(),
            _buildFlowerBg()
          ],
        ),
      ),
    );
  }

  _buildFlowerBg() {
    if (WeatherUtil.isFlower(weatherType)) {
      return WeatherFlowerBg(
        weatherType: weatherType,
        viewWidth: width ?? 0,
        viewHeight: height ?? 0,
      );
    }
    return Container();
  }

  _buildCloudBg(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    if (weatherType == WeatherType.cloudy) {
      return CloudBackground(
        cloud1Asset: "assets/image/weather_image/cloud.webp",
        cloud1Width: 1.2 * screenWidth,
        cloud1Height: 1.5 * screenWidth,
        cloud1Top: 80,
        cloud1Duration: const Duration(seconds: 110),
        cloud2Asset: "assets/image/weather_image/cloud.webp",
        cloud2Width: 1.2 * screenWidth,
        cloud2Height: 1.5 * screenWidth,
        cloud2Top: 0,
        cloud2Duration: const Duration(seconds: 80),
      );
    } else {
      return Container();
    }
  }
}

class SizeInherited extends InheritedWidget {
  final Size size;

  const SizeInherited({
    Key? key,
    required Widget child,
    required this.size,
  }) : super(key: key, child: child);

  static SizeInherited? of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<SizeInherited>();
  }

  @override
  bool updateShouldNotify(SizeInherited old) {
    return old.size != size;
  }
}
