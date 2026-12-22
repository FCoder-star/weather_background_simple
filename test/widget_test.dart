import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_background_simple/background/animated_background.dart';
import 'package:weather_background_simple/background/app_background.dart';
import 'package:weather_background_simple/background/weather_bg.dart';
import 'package:weather_background_simple/background/weather_type.dart';
import 'package:weather_background_simple/main.dart';

void main() {
  group('WeatherUtil', () {
    test('returns accurate Chinese descriptions including hazy/foggy/flowers', () {
      expect(WeatherUtil.getWeatherDesc(WeatherType.hazy), '霾');
      expect(WeatherUtil.getWeatherDesc(WeatherType.foggy), '雾');
      expect(WeatherUtil.getWeatherDesc(WeatherType.lightFlower), '落花');
      expect(WeatherUtil.getWeatherDesc(WeatherType.middleFlower), '飞花');
      expect(WeatherUtil.getWeatherDesc(WeatherType.heavyFlower), '繁花');
    });

    test('returns non-empty gradient colors for every WeatherType', () {
      for (final type in WeatherType.values) {
        expect(WeatherUtil.getColor(type).length, greaterThanOrEqualTo(2));
      }
    });
  });

  group('Background widgets', () {
    testWidgets('AppBackground handles null weatherType safely when isWeather is true',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppBackground(
              isWeather: true,
              backgroundImagePath: 'assets/image/app_bg/streams.webp',
              weatherType: null,
            ),
          ),
        ),
      );

      expect(find.byType(AnimatedBackground), findsOneWidget);
      expect(find.byType(WeatherBg), findsNothing);
    });

    testWidgets('BackgroundExamples switches through all weather modes cleanly',
        (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp());
      expect(find.byType(WeatherBg), findsOneWidget);
      expect(find.byIcon(Icons.refresh), findsOneWidget);

      // Cycle through all configured backgrounds and verify no exceptions occur.
      for (int i = 0; i < 6; i++) {
        await tester.tap(find.byIcon(Icons.refresh));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }

      expect(tester.takeException(), isNull);
    });
  });
}
