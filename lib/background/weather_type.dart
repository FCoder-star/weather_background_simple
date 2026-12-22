import 'dart:ui';

/// WeatherType
///
/// 列举应用中使用到的天气类型，包括雨/雪/雷/晴/多云等，以及花瓣相关的类型。
/// 注意：枚举中的值用于驱动不同子组件的显示与参数配置。
enum WeatherType {
  heavyRainy,
  heavySnow,
  middleSnow,
  thunder,
  lightRainy,
  lightSnow,
  sunnyNight,
  sunny,
  cloudy,
  cloudyNight,
  middleRainy,
  overcast,
  hazy,
  foggy,
  dusty,
  lightFlower,
  middleFlower,
  heavyFlower,
}

/// 数据加载状态
///
/// 用于组件内部跟踪资源加载与参数初始化状态（init/loading/finish）
enum WeatherDataState {
  /// 初始化
  init,

  /// 正在加载
  loading,

  /// 加载结束
  finish,
}

/// 天气的相关工具类
class WeatherUtil {
  static bool isSnowRain(WeatherType weatherType) {
    return isRainy(weatherType) || isSnow(weatherType);
  }

  /// 判断是否下雨，小中大包括雷暴，都是属于雨的类型
  static bool isRainy(WeatherType weatherType) {
    return weatherType == WeatherType.lightRainy ||
        weatherType == WeatherType.middleRainy ||
        weatherType == WeatherType.heavyRainy ||
        weatherType == WeatherType.thunder;
  }

  /// 判断是否为花瓣类型
  static bool isFlower(WeatherType weatherType) {
    return weatherType == WeatherType.lightFlower ||
        weatherType == WeatherType.middleFlower ||
        weatherType == WeatherType.heavyFlower;
  }

  /// 判断是否下雪
  static bool isSnow(WeatherType weatherType) {
    return weatherType == WeatherType.lightSnow ||
        weatherType == WeatherType.middleSnow ||
        weatherType == WeatherType.heavySnow;
  }

  /// 根据天气类型获取背景的颜色值
  static List<Color> getColor(WeatherType weatherType) {
    return switch (weatherType) {
      WeatherType.sunny => const [Color(0xFF0071D1), Color(0xFF6DA6E4)],
      WeatherType.sunnyNight => const [Color(0xFF061E74), Color(0xFF275E9A)],
      WeatherType.cloudy => const [Color(0xFF5C82C1), Color(0xFF95B1DB)],
      WeatherType.cloudyNight => const [Color(0xFF2C3A60), Color(0xFF4B6685)],
      WeatherType.overcast => const [Color(0xFF8FA3C0), Color(0xFF8C9FB1)],
      WeatherType.lightRainy => const [Color(0xFF556782), Color(0xFF7C8B99)],
      WeatherType.middleRainy => const [Color(0xFF3A4B65), Color(0xFF495764)],
      WeatherType.heavyRainy ||
      WeatherType.thunder =>
        const [Color(0xFF3B434E), Color(0xFF565D66)],
      WeatherType.hazy => const [Color(0xFF989898), Color(0xFF4B4B4B)],
      WeatherType.foggy => const [Color(0xFFA6B3C2), Color(0xFF737F88)],
      WeatherType.lightSnow => const [Color(0xFF6989BA), Color(0xFF9DB0CE)],
      WeatherType.middleSnow => const [Color(0xFF8595AD), Color(0xFF95A4BF)],
      WeatherType.heavySnow => const [Color(0xFF98A2BC), Color(0xFFA7ADBF)],
      WeatherType.dusty => const [Color(0xFFB99D79), Color(0xFF6C5635)],
      WeatherType.lightFlower ||
      WeatherType.middleFlower ||
      WeatherType.heavyFlower =>
        const [Color(0xFFE8B4BC), Color(0xFFF6D5DB)],
    };
  }

  /// 根据天气类型获取天气的描述信息
  static String getWeatherDesc(WeatherType weatherType) {
    return switch (weatherType) {
      WeatherType.sunny || WeatherType.sunnyNight => '晴',
      WeatherType.cloudy || WeatherType.cloudyNight => '多云',
      WeatherType.overcast => '阴',
      WeatherType.lightRainy => '小雨',
      WeatherType.middleRainy => '中雨',
      WeatherType.heavyRainy => '大雨',
      WeatherType.thunder => '雷阵雨',
      WeatherType.hazy => '霾',
      WeatherType.foggy => '雾',
      WeatherType.lightSnow => '小雪',
      WeatherType.middleSnow => '中雪',
      WeatherType.heavySnow => '大雪',
      WeatherType.dusty => '浮尘',
      WeatherType.lightFlower => '落花',
      WeatherType.middleFlower => '飞花',
      WeatherType.heavyFlower => '繁花',
    };
  }
}
