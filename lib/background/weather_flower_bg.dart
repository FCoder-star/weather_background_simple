import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:weather_background_simple/background/image_util.dart';
import 'package:weather_background_simple/background/weahter_bg.dart';
import 'package:weather_background_simple/background/weather_type.dart';


//// 花瓣动画层
////
//// 该文件提供基于 `CustomPainter` 的花瓣（或花瓣样式粒子）下落动画：
//// - 支持不同强度的花瓣（light/middle/heavy）通过 `WeatherType` 区分
//// - 花瓣支持缩放、透明度、旋转、左右摆动、两层并行渲染以增加深度感
//// - 重置逻辑被优化为：避免首次堆叠、快速在顶部重新出现以保证屏幕持续有粒子
class WeatherFlowerBg extends StatefulWidget {
  final WeatherType weatherType;
  final double viewWidth;
  final double viewHeight;

  const WeatherFlowerBg(
      {Key? key,
      required this.weatherType,
      required this.viewWidth,
      required this.viewHeight})
      : super(key: key);

  @override
  _WeatherFlowerBgState createState() => _WeatherFlowerBgState();
}

class _WeatherFlowerBgState extends State<WeatherFlowerBg>
    with SingleTickerProviderStateMixin {
  final List<ui.Image> _images = [];
  late AnimationController _controller;
  final List<FlowerParams> _flowers = [];
  final List<FlowerParams> _flowersTwo = [];
  int count = 0;
  WeatherDataState? _state;

  Future<void> fetchImages() async {
    var image1 = await ImageUtils.getImage('petals1.webp');
    var image2 = await ImageUtils.getImage('petals2.webp');
    _images.clear();
    _images.add(image1);
    _images.add(image2);
    _state = WeatherDataState.init;
    setState(() {});
  }

  Future<void> initParams() async {
    _state = WeatherDataState.loading;
    if (widget.viewWidth != 0 && widget.viewHeight != 0 && _flowers.isEmpty) {
      if (widget.weatherType == WeatherType.lightFlower) {
        count = 30;
      } else if (widget.weatherType == WeatherType.middleFlower) {
        count = 100;
      } else if (widget.weatherType == WeatherType.heavyFlower) {
        count = 200;
      }
      var size = SizeInherited.of(context)?.size;
      var width = size?.width ?? double.infinity;
      var height = size?.height ?? double.infinity;
      var widthRatio = width / 392.0 / 2;
      var heightRatio = height / 817 / 2;
      // Spread initial Y positions deterministically across the view height to
      // avoid top-heavy clustering. Add a small jitter per petal and increase
      // spacing and attempts to reduce initial overlaps.
      final minSpacing =
          36.0 * heightRatio; // increased minimal vertical spacing
      final imageHeight =
          _images.isNotEmpty ? _images[0].height.toDouble() : 0.0;
      for (int i = 0; i < count; i++) {
        var flower = FlowerParams(
          widget.viewWidth,
          widget.viewHeight,
          widget.weatherType,
        );
        flower.init(widthRatio, heightRatio);

        // Deterministic base position across the height with small jitter
        double baseY = (i / (count > 0 ? count : 1)) * widget.viewHeight;
        double jitterRange = widget.viewHeight / max(6, count);
        double jitter = (Random().nextDouble() - 0.5) * jitterRange;
        flower.y = baseY + jitter;
        // clamp within reasonable bounds (allow starting slightly above view)
        flower.y = max(-imageHeight, min(flower.y, widget.viewHeight));

        // avoid vertical overlap with existing flowers in this layer
        int attempts = 0;
        while (attempts < 12) {
          bool collision = false;
          for (var existing in _flowers) {
            if ((existing.y - flower.y).abs() < minSpacing) {
              collision = true;
              break;
            }
          }
          if (!collision) break;
          // shift by a small amount to find a free slot
          flower.y += minSpacing *
              (attempts.isEven ? 1 : -1) *
              (0.5 + Random().nextDouble());
          flower.y = max(-imageHeight, min(flower.y, widget.viewHeight));
          attempts++;
        }

        var flower2 = FlowerParams(
            widget.viewWidth, widget.viewHeight, widget.weatherType);
        flower2.init(widthRatio, heightRatio);

        // Stagger second layer so petals don't align exactly with layer one
        double baseY2 =
            ((i + 0.5) / (count > 0 ? count : 1)) * widget.viewHeight;
        double jitter2 = (Random().nextDouble() - 0.5) * jitterRange;
        flower2.y = baseY2 + jitter2;
        flower2.y = max(-imageHeight, min(flower2.y, widget.viewHeight));

        attempts = 0;
        while (attempts < 12) {
          bool collision = false;
          for (var existing in _flowersTwo) {
            if ((existing.y - flower2.y).abs() < minSpacing) {
              collision = true;
              break;
            }
          }
          if (!collision) break;
          flower2.y += minSpacing *
              (attempts.isEven ? -1 : 1) *
              (0.5 + Random().nextDouble());
          flower2.y = max(-imageHeight, min(flower2.y, widget.viewHeight));
          attempts++;
        }

        _flowers.add(flower);
        _flowersTwo.add(flower2);
      }
    }
    _controller.forward();
    _state = WeatherDataState.finish;
  }

  @override
  void didUpdateWidget(WeatherFlowerBg oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.weatherType != widget.weatherType ||
        oldWidget.viewWidth != widget.viewWidth ||
        oldWidget.viewHeight != widget.viewHeight) {
      _flowers.clear();
      _flowersTwo.clear();
      initParams();
    }
  }

  @override
  void initState() {
    _controller =
        AnimationController(duration: const Duration(minutes: 1), vsync: this);
    CurvedAnimation(parent: _controller, curve: Curves.linear);
    _controller.addListener(() {
      setState(() {});
    });
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _controller.repeat();
      }
    });
    fetchImages();
    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_state == WeatherDataState.init) {
      initParams();
    } else if (_state == WeatherDataState.finish) {
      return CustomPaint(
        painter: FlowerPainter(this),
      );
    }
    return Container();
  }
}

class FlowerPainter extends CustomPainter {
  _WeatherFlowerBgState _state;

  FlowerPainter(this._state);

  @override
  void paint(Canvas canvas, Size size) {
    if (WeatherUtil.isFlower(_state.widget.weatherType)) {
      drawFlower(canvas, size, _state._images[0], _state._flowers);
      drawFlower(canvas, size, _state._images[1], _state._flowersTwo);
    }
  }

  void move(FlowerParams params) {
    params.y += params.speed;

    if (params.y > params.height / params.scale) {
      params.y = -params.height * params.scale;
      if (WeatherUtil.isFlower(_state.widget.weatherType) &&
          _state._images.isNotEmpty) {
        params.y = -_state._images[0].height.toDouble();
      }
    }

    // 新代码（速度减半）
    double offsetX = params.direction *
        sin(params.y / (500 + 100 * params.alpha)) * // 加大分母降低频率
        (0.6 + 0.3 * params.alpha) * // 减小振幅系数
        params.widthRatio *
        0.5; // 整体速度减半

    params.x += offsetX;

    // Apply rotational motion during fall
    params.rotation += params.rotationSpeed;

    // 计算花瓣实际渲染高度
    final petalHeight = _state._images[0].height * params.scale;

    // 精确边界检测：当花瓣顶部超出屏幕底部时重置
    if (params.y - petalHeight > params.height) {
      // 当花瓣超出底部时，重置到靠近顶部的位置（而不是远离屏幕）
      params.reset();
      // 让重置后的花瓣更可能出现在屏幕顶部附近或轻微进入屏幕
      final chance = Random().nextDouble();
      if (chance < 0.7) {
        // 大部分情况，放在稍微在屏幕上方的位置，快速回到视图
        params.y = -Random().nextDouble() * (petalHeight * 0.5);
      } else if (chance < 0.95) {
        // 少数情况，从顶部的一小段区域内开始
        params.y = Random().nextDouble() * (params.height * 0.15);
      } else {
        // 极少数仍旧从更高处开始，保持随机性
        params.y = -Random().nextDouble() * params.height * 0.2;
      }
      // 随机微调 X 避免全部在一列
      params.x += (Random().nextDouble() - 0.5) * petalHeight;
    }

    // 保持原有边界检测逻辑
    // if (params.y > params.height / params.scale) {
    //   params.reset();
    // }
  }

  void drawFlower(Canvas canvas, Size size, ui.Image image,
      List<FlowerParams>? paramsList) {
    if ((paramsList ?? []).isNotEmpty) {
      paramsList?.forEach((element) {
        move(element);

        // 新增：计算缩放后的实际尺寸
        final scaledWidth = image.width * element.scale;
        final scaledHeight = image.height * element.scale;

        canvas.save();
        // 调整变换顺序
        canvas.translate(
            element.x + scaledWidth / 2, // 补偿旋转中心偏移
            element.y + scaledHeight / 2);
        canvas.rotate(element.rotation);
        canvas.translate(-scaledWidth / 2, -scaledHeight / 2); // 对齐中心
        canvas.scale(element.scale, element.scale);
        var identity = ColorFilter.matrix(<double>[
          1,
          0,
          0,
          0,
          0,
          0,
          1,
          0,
          0,
          0,
          0,
          0,
          1,
          0,
          0,
          0,
          0,
          0,
          element.alpha,
          0,
        ]);
        final paint = Paint()
          ..colorFilter = identity
          ..isAntiAlias = true;

        canvas.drawImage(image, Offset.zero, paint);
        canvas.restore();
      });
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) {
    return true;
  }
}

class FlowerParams {
  /// x 坐标
  late double x;

  /// y 坐标
  late double y;

  /// 下落速度
  late double speed;

  /// 绘制的缩放
  late double scale;

  /// 宽度
  double width;

  /// 高度
  double height;

  /// 透明度
  late double alpha;

  late double rotation;
  late double rotationSpeed; // 每帧旋转速度
  late int direction; // 新增方向控制：-1 向左，1 向右

  /// 天气类型
  WeatherType weatherType;

  late double widthRatio;
  late double heightRatio;

  FlowerParams(this.width, this.height, this.weatherType);

  void init(widthRatio, heightRatio) {
    this.widthRatio = widthRatio;
    this.heightRatio = max(heightRatio, 0.65);
    direction = Random().nextBool() ? 1 : -1;

    /// 雨 0.1 雪 0.5
    reset();
    // Distribute initial Y across the visible height to avoid stacking at top.
    // Use view height and scale to compute a reasonable range.
    final maxStart = (height / max(scale, 0.1)).toInt();
    y = Random().nextInt(max(1, maxStart)).toDouble();
  }

  void resetEarly() {
    // 保留原有随机参数
    double originalSpeed = speed;
    reset();

    // 保持当前速度（避免重置后速度突变）
    speed = originalSpeed;

    // 新位置：从屏幕顶部随机位置开始
    y = -Random().nextInt(200).toDouble(); // 顶部随机偏移
    // More robust X within bounds after scaling
    final maxX = max(1, (width / max(scale, 0.1)).toInt());
    x = (Random().nextInt(maxX).toDouble() - maxX * 0.1) * scale;
  }

  void reset() {
    double ratio = 1.0;

    if (weatherType == WeatherType.lightFlower) {
      ratio = 0.5;
    } else if (weatherType == WeatherType.middleFlower) {
      ratio = 0.75;
    } else if (weatherType == WeatherType.heavyFlower) {
      ratio = 1;
    }
    if (WeatherUtil.isRainy(weatherType)) {
      double random = 0.4 + 0.12 * Random().nextDouble() * 5;
      this.scale = random * 1;
      this.speed = 30 * random * ratio * heightRatio;
      this.alpha = random * 0.6;
      this.rotation = Random().nextDouble() * 2 * pi;
      x = Random().nextInt(width * 1.2 ~/ scale).toDouble() -
          width * 0.1 ~/ scale;
      // small rotation for rain like particles (slower)
      rotationSpeed = (Random().nextDouble() - 0.5) * 0.02;
    } else if (WeatherUtil.isFlower(weatherType)) {
      double random = 0.4 + 0.12 * Random().nextDouble() * 5;
      this.scale = random * 0.8 * heightRatio;
      this.speed = (8 * random * ratio * heightRatio) / 8;
      // this.speed = (8 * random * ratio * heightRatio) ;
      this.alpha = 1;

      this.rotation = Random().nextDouble() * 2 * pi;
      x = Random().nextInt(width * 1.2 ~/ scale).toDouble() -
          width * 0.1 ~/ scale;
      // flowers rotate a bit while falling (slower)
      rotationSpeed = (Random().nextDouble() - 0.5) * 0.03;
    }

    // final maxOffset = (width * 1.2 / scale).toInt();
    // x = Random().nextDouble() * maxOffset - (maxOffset * 0.1);
    //
    // // 根据旋转角度补偿初始位置
    // final rotationCompensation = cos(rotation) * width * scale / 2;
    // x += rotationCompensation;
    //
    //
    // Ensure X is within visible bounds
    if (x < 15 || x > width - 15) {
      final maxRange = max(1, (width - 30).toInt());
      x = Random().nextInt(maxRange).toDouble() + 15;
    }

    // Place y near top or slightly inside the view so petals reappear quickly
    final r = Random().nextDouble();
    if (r < 0.75) {
      // 75% 从屏幕顶部附近或稍上方开始
      y = -Random().nextDouble() * 20.0;
    } else if (r < 0.95) {
      // 20% 在屏幕顶部小范围内
      y = Random().nextDouble() * (height * 0.12);
    } else {
      // 少数情况仍保持较大偏移
      y = -Random().nextDouble() * height * 0.3;
    }
  }
}
