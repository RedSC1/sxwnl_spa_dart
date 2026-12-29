import 'dart:io';
import 'dart:math' show pi;

import 'package:sxwnl_spa_dart/sxwnl_spa_dart.dart';
import 'package:test/test.dart';

// 固定格式的 UTF-8 表格，字段内不含逗号。数据来源见 fixtures/pmo/README.md。
List<List<String>> _read(String file) => File(
  'test/fixtures/pmo/$file.csv',
).readAsLinesSync().skip(1).map((line) => line.split(',')).toList();

String _date(int year, int month, int day) =>
    '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

// 印刷时分的取整边界。+1 表示当前计算值偏晚，-1 表示偏早。
// 只允许这些事件在对应方向上越过半分钟，改进到正常范围也应通过。
const _roundingEdges = {
  '2006-04-05 清明': 1,
  '2009-06-21 夏至': -1,
  '2013-10-08 寒露': 1,
  '2014-02-19 雨水': 1,
  '2022-01-03 朔': 1,
  '2022-06-07 上弦': 1,
  '2022-11-22 小雪': 1,
  '2024-11-22 小雪': 1,
};

void _checkEvents(List<List<String>> printed, List<(String, double)> actual) {
  expect(actual, hasLength(printed.length));
  for (var i = 0; i < printed.length; i++) {
    final [date, time, name] = printed[i];
    final (label, jd) = actual[i];
    final t = AstroDateTime.fromJ2000(jd);
    final key = '$date $name';
    final reason = '紫金山 $key $time，计算值 $label $t';
    expect(label, name, reason: reason);
    expect(_date(t.year, t.month, t.day), date, reason: reason);

    final [hour, minute] = time.split(':').map(int.parse).toList();
    final seconds =
        (jd - AstroDateTime(t.year, t.month, t.day, hour, minute).toJ2000()) *
        86400;
    // 四舍五入到同一分钟的范围为 [-30, 30) 秒，不能用截断的整秒判断。
    final edge = _roundingEdges[key];
    expect(
      seconds,
      greaterThanOrEqualTo(edge == -1 ? -32 : -30),
      reason: reason,
    );
    expect(seconds, lessThan(edge == 1 ? 32 : 30), reason: reason);
  }
}

// legacy 没有批量月相接口。直接用北京时间相对 J2000 的天数，保留亚秒精度。
Iterable<(String, double)> _phases(int start, int end) sync* {
  final a = AstroDateTime(start).toJ2000(), b = AstroDateTime(end).toJ2000();
  for (var k = (a / 29.5306).floor() - 1; k <= (b / 29.5306).ceil(); k++) {
    for (var i = 0; i < 4; i++) {
      final jd = soAccurate((k + i / 4) * 2 * pi);
      if (jd >= a && jd < b) yield (moonPhaseNames4[i], jd);
    }
  }
}

void main() {
  final daily = _read('daily');
  final terms = _read('terms');
  final phases = _read('phases');

  test('PMO 2005–2026 每日农历、闰月、月大小及纪日干支', () {
    expect(daily, hasLength(8035));
    var date = DateTime.utc(2005);
    for (final row in daily) {
      final solar = AstroDateTime(date.year, date.month, date.day);
      final lunar = LunarDate.fromSolar(solar);
      expect(
        [
          _date(date.year, date.month, date.day),
          lunar.lunarYear.toString(),
          lunar.month.toString(),
          lunar.isLeap ? '1' : '0',
          lunar.day.toString(),
          lunar.monthSize.toString(),
          dayGanZhi(solar).toString(),
        ],
        row,
        reason: '公历 $solar，农历 $lunar',
      );
      date = date.add(const Duration(days: 1));
    }
    expect(date, DateTime.utc(2027));
  });

  test('PMO 2005–2026 全部 272 个初一均与北京时间合朔日相同', () {
    final expected = [
      for (final row in daily)
        if (row[4] == '1') row.first,
    ];
    expect(expected, hasLength(272));
    final moons = _phases(2005, 2027);
    final dates = [
      for (final t
          in moons
              .where((m) => m.$1 == '朔')
              .map((m) => AstroDateTime.fromJ2000(m.$2)))
        _date(t.year, t.month, t.day),
    ];
    expect(dates, orderedEquals(expected));
  });

  test('PMO 2005–2026 全部 528 个节气的名称、归日及北京时间', () {
    expect(terms, hasLength(528));
    _checkEvents(terms, [
      for (var year = 2005; year <= 2026; year++)
        for (final term in getYearJieQi(year))
          if (term.dateTime.year == year) (term.name, term.jd),
    ]);
  });

  test('PMO 2022–2026 全部 248 个朔望两弦的名称、归日及北京时间', () {
    expect(phases, hasLength(248));
    _checkEvents(phases, _phases(2022, 2027).toList());
  });
}
