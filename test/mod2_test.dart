import 'dart:math' as math;

import 'package:sxwnl_spa_dart/src/astro_date_time.dart';
import 'package:sxwnl_spa_dart/src/location.dart';
import 'package:sxwnl_spa_dart/src/sxwnl/math_utils.dart' show mod2;
import 'package:sxwnl_spa_dart/src/sxwnl/szj.dart';
import 'package:sxwnl_spa_dart/src/sxwnl/true_solar_time.dart';
import 'package:test/test.dart';

void main() {
  test('mod2 returns the signed distance to the nearest multiple', () {
    expect(mod2(-1.75, 1), 0.25);
    expect(mod2(-17, 6), closeTo(1, 1e-12));
    expect(mod2(-12, 6), 0);
    expect(mod2(1.75, 1), -0.25);
  });

  test('mod2 keeps the positive half-period on ties', () {
    for (final a in [-9.0, -3.0, 3.0, 9.0]) {
      expect(mod2(a, 6), 3);
    }
  });

  test('Shanghai solar events and true solar time stay on January 1, 1999', () {
    final noon = AstroDateTime(1999, 1, 1, 12);
    final result = calcTrueSolarTime(
      noon,
      const Location(121.47, 31.23),
      timezone: 8,
      method: SolarCalcMethod.sxwnl,
    );
    for (final event in [
      result.sunrise!,
      result.solarNoon,
      result.sunset!,
      result.trueSolarTime,
    ]) {
      expect((event.year, event.month, event.day), (1999, 1, 1));
    }
    expect(result.solarNoon.hour, 11);
    expect(result.solarNoon.minute, 57);
  });

  test('Beijing lunar events use the correct cycle before J2000', () {
    final szj = SZJ()
      ..L = 116.4 * math.pi / 180
      ..fa = 39.9 * math.pi / 180;
    final noon = AstroDateTime(1999, 1, 5, 12).toJ2000() - 8 / 24;
    final moon = szj.mt(noon);
    // 上游寿星 SZJ.Mt 的 UT 日数，容差为 1 秒。
    expect(moon.s, closeTo(-362.01931715, 1 / 86400));
    expect(moon.z, closeTo(-361.72127928, 1 / 86400));
    expect(moon.j, closeTo(-361.42804510, 1 / 86400));
  });
}
