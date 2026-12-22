import 'package:flutter/material.dart';
import 'package:weather_background_simple/background/app_background.dart';
import 'package:weather_background_simple/background/weather_type.dart';

class BackgroundExamples extends StatefulWidget {
  const BackgroundExamples({super.key});

  @override
  State<BackgroundExamples> createState() => _BackgroundExamplesState();
}

class _BackgroundExamplesState extends State<BackgroundExamples> {
  int _index = 1;

  static const List<AppBackgroundEntity> _appBackgroundList = [
    AppBackgroundEntity(
      'assets/image/app_bg/white_cloud.webp',
      true,
      weatherType: WeatherType.cloudy,
    ),
    AppBackgroundEntity(
      'assets/image/app_bg/rain.jpg',
      true,
      weatherType: WeatherType.middleRainy,
    ),
    AppBackgroundEntity(
      'assets/image/app_bg/snow.jpg',
      true,
      weatherType: WeatherType.middleSnow,
    ),
    AppBackgroundEntity(
      'assets/image/app_bg/thunder.webp',
      true,
      weatherType: WeatherType.thunder,
    ),
    AppBackgroundEntity(
      'assets/image/app_bg/flower.webp',
      true,
      weatherType: WeatherType.lightFlower,
    ),
    AppBackgroundEntity('assets/image/app_bg/streams.webp', false),
  ];

  @override
  Widget build(BuildContext context) {
    final current = _appBackgroundList[_index];
    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: AppBackground(
        isWeather: current.isWeather,
        backgroundImagePath: current.bgImagePath,
        weatherType: current.weatherType,
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.refresh),
        onPressed: () {
          setState(() {
            _index = (_index + 1) % _appBackgroundList.length;
          });
        },
      ),
    );
  }
}

class AppBackgroundEntity {
  final String bgImagePath;
  final bool isWeather;
  final WeatherType? weatherType;

  const AppBackgroundEntity(
    this.bgImagePath,
    this.isWeather, {
    this.weatherType,
  });
}
