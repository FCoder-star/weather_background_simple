# weather_background_simple

一个轻量、高性能的 Flutter 动态天气背景示例项目，支持雨、雪、雷暴、多云漂移、花瓣飘落以及通用缩放视差背景，并支持在天气切换时平滑淡入淡出过渡。

---

## 功能特性

- **多种动态天气效果**
  - **雨 / 雪粒子**：支持小/中/大雨、小/中/大雪及雷暴降雨，雪花带正弦左右摆动效果。
  - **雷暴闪电**：3 组错落闪烁的闪电动画，随机组合多张闪电素材与位置。
  - **花瓣飘落**：双层花瓣视差下落，支持旋转、左右轻摆与三档密度（落花 / 飞花 / 繁花）。
  - **多层云漂移**：多层水平平滑滚动云层与淡入淡出效果。
  - **通用缩放背景**：`AnimatedBackground` 支持对任意图片应用缓慢缩放呼吸动画，自动响应路由可见性与前后台生命周期。
- **平滑过渡与资源管理**
  - `WeatherBg` 使用 `AnimatedSwitcher` 实现天气与背景图切换时的 cross-fade 过渡，切换后自动销毁旧天气动画控制器。
  - `ImageUtils` 内置 `ui.Image` 内存缓存、并发加载去重与 `ui.Codec` 释放，避免重复解码与 GPU 纹理泄漏。
- **高性能渲染**
  - 雨雪、花瓣粒子基于 `Ticker` 帧率无关物理更新（`dt` 步进），在 60Hz / 90Hz / 120Hz 屏幕上运动速度一致。
  - 通过 `ChangeNotifier` + `CustomPainter(repaint: ...)` + `RepaintBoundary` 实现零 `setState` 重建重绘。
  - 使用 `canvas.drawRawAtlas` 与预分配缓冲区批量绘制粒子，大幅减少 GPU Draw Call 与每帧内存分配。

---

## 快速开始

### 环境要求

- Dart SDK `^3.9.2`
- Flutter SDK（支持 iOS / Android）

### 运行示例

```bash
flutter pub get
flutter run
```

运行后点击屏幕底部的刷新按钮即可循环预览多云、中雨、中雪、雷暴、落花以及缩放背景等效果。

### 运行测试

```bash
flutter test
```

---

## 使用方式

### 1. 通用背景容器 `AppBackground`

适合页面级统一背景管理：根据 `isWeather`、`showBlur` 与 `weatherType` 自动切换动态天气、静态背景或缩放背景。

```dart
import 'package:flutter/material.dart';
import 'package:weather_background_simple/background/app_background.dart';
import 'package:weather_background_simple/background/weather_type.dart';

class DemoPage extends StatelessWidget {
  const DemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: AppBackground(
        isWeather: true,
        backgroundImagePath: 'assets/image/app_bg/rain.jpg',
        weatherType: WeatherType.middleRainy,
      ),
    );
  }
}
```

### 2. 直接使用 `WeatherBg`

```dart
import 'package:flutter/material.dart';
import 'package:weather_background_simple/background/weather_bg.dart';
import 'package:weather_background_simple/background/weather_type.dart';

WeatherBg(
  weatherType: WeatherType.thunder,
  bgPath: 'assets/image/app_bg/thunder.webp', // 传空字符串时自动回退为天气渐变色
  width: MediaQuery.sizeOf(context).width,
  height: MediaQuery.sizeOf(context).height,
  transitionDuration: const Duration(milliseconds: 300),
);
```

### 3. 通用图片缩放背景 `AnimatedBackground`

```dart
import 'package:flutter/material.dart';
import 'package:weather_background_simple/background/animated_background.dart';

const AnimatedBackground(
  image: AssetImage('assets/image/app_bg/streams.webp'),
  duration: Duration(seconds: 35),
  beginScale: 1.0,
  endScale: 1.5,
  repeat: true,
);
```

---

## 支持的天气类型 (`WeatherType`)

| 枚举值 | 中文描述 | 视觉效果 |
| --- | --- | --- |
| `sunny` / `sunnyNight` | 晴 | 背景图 / 晴天渐变色（支持 `WeatherCloudBg` 阳光层） |
| `cloudy` / `cloudyNight` | 多云 | 多层水平滚动云层（`CloudBackground`） |
| `overcast` | 阴 | 背景图 / 阴天渐变色 |
| `lightRainy` / `middleRainy` / `heavyRainy` | 小雨 / 中雨 / 大雨 | 70 / 100 / 200 雨滴粒子 |
| `thunder` | 雷阵雨 | 200 雨滴粒子 + 3 组随机闪电闪烁 |
| `lightSnow` / `middleSnow` / `heavySnow` | 小雪 / 中雪 / 大雪 | 30 / 100 / 200 雪花飘落与摆动 |
| `hazy` / `foggy` / `dusty` | 霾 / 雾 / 浮尘 | 背景图 / 对应色调渐变与云雾渲染 |
| `lightFlower` / `middleFlower` / `heavyFlower` | 落花 / 飞花 / 繁花 | 双层 30×2 / 100×2 / 200×2 旋转花瓣飘落 |

---

## 项目结构

```text
lib/
├── main.dart                              # 应用入口
└── background/
    ├── background_examples.dart           # 演示页面（点击按钮切换背景）
    ├── app_background.dart                # 顶层通用背景封装（天气 / 静态 / 缩放）
    ├── weather_bg.dart                    # 天气组合容器（AnimatedSwitcher 过渡）
    ├── weahter_bg.dart                    # 兼容旧路径导出（export weather_bg.dart）
    ├── weather_type.dart                  # WeatherType 枚举与 WeatherUtil 工具类
    ├── weather_color_bg.dart              # 底层背景图与渐变色兜底
    ├── cloud_background.dart              # 多层滚动云层动画
    ├── weather_cloud_bg.dart              # Canvas 染色云层与阳光绘制
    ├── weather_rain_snow_bg.dart          # 雨雪粒子引擎（Ticker + drawRawAtlas）
    ├── weather_thunder_bg.dart            # 雷暴闪电动画层
    ├── weather_flower_bg.dart             # 双层花瓣粒子引擎（Ticker + drawRawAtlas）
    ├── animated_background.dart           # 通用缩放呼吸背景组件
    └── image_util.dart                    # ui.Image 解码、缓存与预加载工具
assets/
└── image/
    ├── app_bg/                            # 场景底图素材
    └── weather_image/                     # 雨滴、雪花、闪电、云层、花瓣贴图
```
