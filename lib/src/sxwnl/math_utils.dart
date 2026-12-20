/// sxwnl 天文数学工具函数和常量。
///
/// 移植自寿星万年历 (sxwnl) eph0.js 的基础数学工具部分。
/// 原作者：许剑伟
library;

import 'dart:math' as math;

// ==================== 天文常量 ====================

/// J2000.0 历元的儒略日 (2000-01-01 12:00 TT)
const double j2000 = 2451545.0;

/// 2π
const double pi2 = math.pi * 2;

/// π/2
const double piHalf = math.pi / 2;

/// 每弧度的角秒数 (206264.806...)
/// 用法：角秒值 / rad → 弧度值
final double rad = 180 * 3600 / math.pi;

/// 每弧度的度数 (57.2957...)
final double radd = 180 / math.pi;

// ==================== 天文物理常量 ====================

/// 地球赤道半径 (千米)
const double csREar = 6378.1366;

/// 地球平均半径 (千米)
const double csREarA = 0.99834 * csREar;

/// 地球极赤半径比
const double csBa = 0.99664719;

/// 地球极赤半径比的平方
const double csBa2 = csBa * csBa;

/// 天文单位长度 (千米)
const double csAU = 1.49597870691e8;

/// sin(太阳视差)
final double csSinP = csREar / csAU;

/// 光速 (千米/秒)
const double csGS = 299792.458;

/// 每天文单位的光行时间 (儒略世纪)
final double csAgx = csAU / csGS / 86400 / 36525;

// ==================== 数学工具函数 ====================

/// 取整数部分（向下取整），对应 JS 的 Math.floor()。
///
/// 原函数名：int2(v)
int int2(double v) => v.floor();

/// 模拟 JavaScript 的 `%` 运算符。
///
/// JS 的 `%` 对负数是向零截断 (truncate)，
/// 而 Dart 的 `%` 是向负无穷取整 (floor)，两者对负数行为不同。
/// 例如：JS: `-1.7 % 1 = -0.7`，Dart: `-1.7 % 1 = 0.3`。
double jsMod(double a, double b) {
  return a - b * (a / b).truncateToDouble();
}

/// 模拟 JavaScript 的 `mod2(v,n) = (v%n+n)%n`，保证返回 `[0, n)` 正余数。
///
/// 原函数名：mod2(v, n)  — eph0.js 第 42 行的版本。
/// 使用 [jsMod] 模拟 JS `%` 以确保对负数行为一致。
double jsMod2(double v, double n) {
  return jsMod(jsMod(v, n) + n, n);
}

/// 寿星原版临界余数：a 到最近的 b 的整数倍的有符号偏差。
///
/// 当 b > 0 时，结果在 (-b/2, b/2] 内。用 floor 保证 J2000 之前的
/// 负数也从非负的小数部分开始计算，恰好半周期时取正值。
double mod2(double a, double b) {
  var c = a / b;
  c -= c.floorToDouble();
  if (c > 0.5) c -= 1;
  return c * b;
}
// 这个函数tm谁在 JS 里改了啊
// 这么专业的归一化+再映射回去的操作你敢动啊
// 害得我现在还得给下游发紧急修复
// 问题是大家都在用我的老版本
// 卧槽这难受了😅
// 我服了啊
// 也怪我当年移植的时候没跟SPA 算法好好对比一下
// 😭

/// 将角度归一化到 [0, 2π) 范围。
///
/// 原函数名：rad2mrad(v)
double rad2mrad(double v) {
  v = jsMod(v, pi2);
  if (v < 0) v += pi2;
  return v;
}

/// 将角度归一化到 (-π, π] 范围。
///
/// 原函数名：rad2rrad(v)
double rad2rrad(double v) {
  v = jsMod(v, pi2);
  if (v <= -math.pi) v += pi2;
  if (v > math.pi) v -= pi2;
  return v;
}

// ==================== 坐标转换 ====================

/// 黄道赤道坐标变换
///
/// [z] 为 [经度, 纬度, 距离] 形式的数组，距离不参与变换。
/// [e] 是对应时刻的黄赤交角或赤道所在的球面参考坐标系的倾角。
/// 返回从黄道转换到赤道（或赤道转换到地平）的新 [经度, 纬度, 距离]。
///
/// 原函数名：llrConv(z, E)
List<double> llrConv(List<double> z, double e) {
  final jj = z[0];
  final w = z[1];
  final sinE = math.sin(e);
  final cosE = math.cos(e);
  final sinW = math.sin(w);
  final cosW = math.cos(w);

  final j = math.atan2(math.sin(jj) * cosE - sinW / cosW * sinE, math.cos(jj));
  var W = math.asin(sinW * cosE + cosW * math.sin(e) * math.sin(jj));
  return [rad2mrad(j), W, if (z.length > 2) z[2] else 0.0];
}

// ==================== 恒星时计算 ====================

/// 平恒星时计算 (适用于J2000平春分点)
///
/// [jd] 为 UT 世界时，[dt] 为 TD - UT。
/// 或者两者相加 jd+dt=TD。返回值为平恒星时 (弧度)。
/// 精度比原版稍高，直接采用 IAU1982 标准公式。
///
/// 返回格林尼治平恒星时(不含赤经章动及非多项式部分),即格林尼治子午圈的平春风点起算的赤经
/// 传入[jd]是2000年首起算的日数(UT), [dt]是deltatT(日)
/// 原函数名：pGST(T, dt)
double pGst(double jd, double dt) {
  final t = (jd + dt) / 36525.0; // 世纪数
  final t2 = t * t;
  final t3 = t2 * t;
  final t4 = t3 * t;

  double v =
      pi2 * (0.7790572732640 + 1.00273781191135448 * jd) +
      (0.014506 +
              4612.15739966 * t +
              1.39667721 * t2 -
              0.00009344 * t3 +
              0.00001882 * t4) /
          rad;

  return rad2mrad(v);
}
