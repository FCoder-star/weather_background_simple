import 'package:flutter/material.dart';
import 'package:weather_background_simple/background/app_background.dart';
import 'package:weather_background_simple/background/weather_type.dart';

class BackgroundExamples extends StatefulWidget {
  const BackgroundExamples({super.key});

  @override
  State<BackgroundExamples> createState() => _BackgroundExamplesState();
}

class _BackgroundExamplesState extends State<BackgroundExamples> {
  int index = 1;

  List<AppBackgroundEntity> appBackgroundList = [
    AppBackgroundEntity("assets/image/app_bg/white_cloud.webp", true,
        weatherType: WeatherType.cloudy),
    AppBackgroundEntity("assets/image/app_bg/rain.jpg", true,
        weatherType: WeatherType.middleRainy),
    AppBackgroundEntity("assets/image/app_bg/snow.jpg", true,
        weatherType: WeatherType.middleSnow),
    AppBackgroundEntity("assets/image/app_bg/thunder.webp", true,
        weatherType: WeatherType.thunder),
    AppBackgroundEntity("assets/image/app_bg/flower.webp", true,
        weatherType: WeatherType.lightFlower),
    AppBackgroundEntity("assets/image/app_bg/streams.webp", false),
    // AppBackgroundEntity("assets/image/app_bg/wave.webp", false),
    // AppBackgroundEntity("assets/image/app_bg/light_wind.webp", false),
    // AppBackgroundEntity("assets/image/app_bg/afternoon.jpg", false),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: AppBackground(
          isWeather: appBackgroundList[index].isWeather,
          backgroundImagePath: appBackgroundList[index].bgImagePath,
          weatherType: appBackgroundList[index].weatherType),
      floatingActionButton: FloatingActionButton(
          child: Icon(Icons.refresh),
          onPressed: () {
            if (index == appBackgroundList.length - 1) {
              index = 0;
            } else {
              index++;
            }
            setState(() {});
          }),
    );
  }
}

class AppBackgroundEntity {
  String bgImagePath;

  bool isWeather;
  WeatherType? weatherType;

  AppBackgroundEntity(this.bgImagePath, this.isWeather, {this.weatherType});
}
