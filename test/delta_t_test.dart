import 'package:sxwnl_spa_dart/src/sxwnl/delta_t.dart';
import 'package:test/test.dart';

void main() {
  test('ΔT retains the original knots and joins continuously', () {
    const knots = <int, double>{
      2012: 66.8,
      2016: 68.1024,
      2020: 69.3612,
      2024: 69.1752,
      2028: 69.0206,
      2032: 68.9981,
      2036: 69.1498,
      2040: 69.4751,
      2044: 69.9737,
      2048: 70.6451,
      2050: 71.0457,
    };
    knots.forEach((year, seconds) {
      expect(dtCalc(year.toDouble()), closeTo(seconds, 1e-12), reason: '$year');
      for (final offset in [-1e-9, 1e-9]) {
        expect(dtCalc(year + offset), closeTo(seconds, 1e-8), reason: '$year');
      }
    });
  });

  test(
    'ΔT follows Skyfield 1.51 between knots, including the two-year tail',
    () {
      // Jan 1 TT samples from load.timescale(builtin=True).tt(year).delta_t.
      // Historical observations vary more than the long-term prediction.
      const samples = <int, double>{
        2014: 67.28103740,
        2018: 68.96764159,
        2022: 69.29449874,
        2026: 69.09550794,
        2030: 68.98755108,
        2034: 69.05225234,
        2038: 69.29086166,
        2042: 69.70293700,
        2046: 70.28803633,
        2049: 70.84027894,
      };
      samples.forEach((year, seconds) {
        final tolerance = year < 2028 ? 0.04 : 0.001;
        expect(
          dtCalc(year.toDouble()),
          closeTo(seconds, tolerance),
          reason: '$year',
        );
      });
    },
  );

  test('ΔT keeps the earlier historical table and post-2050 extrapolation', () {
    expect(dtCalc(2011.5), closeTo(66.65, 1e-12));
    expect(dtCalc(2057), closeTo(86.285701, 1e-12));
    expect(dtCalc(2097), closeTo(179.199421, 1e-12));
    expect(dtCalc(2200), closeTo(427.64, 1e-12));
  });
}
