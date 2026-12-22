import 'package:flutter/material.dart';
import 'package:weather_background_simple/background/cloud_background.dart';
import 'package:weather_background_simple/background/weather_color_bg.dart';
import 'package:weather_background_simple/background/weather_flower_bg.dart';
import 'package:weather_background_simple/background/weather_rain_snow_bg.dart';
import 'package:weather_background_simple/background/weather_thunder_bg.dart';
import 'package:weather_background_simple/background/weather_type.dart';

/// WeatherBg
///
/// 应用的天气背景容器，负责将颜色背景、云层、雨雪、雷暴、花瓣等不同效果组合在一起，
/// 并支持在天气类型或背景图片变化时通过 `AnimatedSwitcher` 做平滑的 cross-fade 过渡。
/// 切换完成后会自动销毁旧天气组件，避免不可见的动画控制器持续消耗性能。
class WeatherBg extends StatelessWidget {
  final WeatherType weatherType;
  final double width;
  final double height;
  final String bgPath;
  final Duration transitionDuration;

  const WeatherBg({
    super.key,
    required this.weatherType,
    required this.width,
    required this.height,
    required this.bgPath,
    this.transitionDuration = const Duration(milliseconds: 300),
  });

  @override
  Widget build(BuildContext context) {
    return SizeInherited(
      size: Size(width, height),
      child: RepaintBoundary(
        child: AnimatedSwitcher(
          duration: transitionDuration,
          layoutBuilder: (currentChild, previousChildren) {
            return Stack(
              fit: StackFit.passthrough,
              children: [
                ...previousChildren,
                if (currentChild != null) currentChild,
              ],
            );
          },
          child: WeatherItemBg(
            key: ValueKey<String>('${weatherType.name}_$bgPath'),
            weatherType: weatherType,
            width: width,
            height: height,
            bgPath: bgPath,
          ),
        ),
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
    super.key,
    required this.weatherType,
    required this.bgPath,
    this.width,
    this.height,
  });

  /// 构建雷暴效果
  Widget _buildThunderBg() {
    if (weatherType == WeatherType.thunder) {
      return WeatherThunderBg(weatherType: weatherType);
    }
    return const SizedBox.shrink();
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
    return const SizedBox.shrink();
  }

  /// 构建花瓣背景效果
  Widget _buildFlowerBg() {
    if (WeatherUtil.isFlower(weatherType)) {
      return WeatherFlowerBg(
        weatherType: weatherType,
        viewWidth: width ?? 0,
        viewHeight: height ?? 0,
      );
    }
    return const SizedBox.shrink();
  }

  /// 构建云层背景效果
  Widget _buildCloudBg(BuildContext context) {
    if (weatherType != WeatherType.cloudy) {
      return const SizedBox.shrink();
    }
    final viewWidth = width ?? MediaQuery.sizeOf(context).width;
    return CloudBackground(
      cloud1Asset: 'assets/image/weather_image/cloud.webp',
      cloud1Width: 1.2 * viewWidth,
      cloud1Height: 1.5 * viewWidth,
      cloud1Top: 80,
      cloud1Duration: const Duration(seconds: 110),
      cloud2Asset: 'assets/image/weather_image/cloud.webp',
      cloud2Width: 1.2 * viewWidth,
      cloud2Height: 1.5 * viewWidth,
      cloud2Top: 0,
      cloud2Duration: const Duration(seconds: 80),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            WeatherColorBg(weatherType: weatherType, bgPath: bgPath),
            _buildCloudBg(context),
            _buildRainSnowBg(),
            _buildThunderBg(),
            _buildFlowerBg(),
          ],
        ),
      ),
    );
  }
}

class SizeInherited extends InheritedWidget {
  final Size size;

  const SizeInherited({
    super.key,
    required super.child,
    required this.size,
  });

  static SizeInherited? of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<SizeInherited>();
  }

  @override
  bool updateShouldNotify(SizeInherited oldWidget) {
    return oldWidget.size != size;
  }
}
