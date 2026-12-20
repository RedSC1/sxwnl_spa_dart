// ignore_for_file: non_constant_identifier_names

/// sxwnl 天文数学工具函数和常量。
///
/// 移植自寿星万年历 (sxwnl) eph0.js 的基础数学工具部分。
/// 原作者：许剑伟
library;

import 'dart:math' as math;

import 'delta_t.dart';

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

/// 月球平均赤道视半径常数（弧度 × 千米）。
///
/// 原常量名：cs_sMoon。
final double csSMoon = 0.2725076 * csREar * 1.0000036 * rad;

/// 月球本影计算用的视半径常数（弧度 × 千米）。
///
/// 原常量名：cs_sMoon2。`rsPL.nasa_r` 启用时须以它与 [csSMoon]
/// 的比值修正月球视半径，而不是使用原源码注释中的近似小数。
final double csSMoon2 = 0.2722810 * csREar * 1.0000036 * rad;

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

/// 球面坐标转直角坐标 `[经度, 纬度, 距离] -> [x, y, z]`。
List<double> llr2xyz(List<double> z) {
  final r = z[2];
  final cosW = math.cos(z[1]);
  return [
    r * cosW * math.cos(z[0]),
    r * cosW * math.sin(z[0]),
    r * math.sin(z[1]),
  ];
}

/// 直角坐标转球面坐标 `[x, y, z] -> [经度, 纬度, 距离]`。
List<double> xyz2llr(List<double> xyz) {
  final r = math.sqrt(xyz[0] * xyz[0] + xyz[1] * xyz[1] + xyz[2] * xyz[2]);
  return [rad2mrad(math.atan2(xyz[1], xyz[0])), math.asin(xyz[2] / r), r];
}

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

/// 赤道坐标转地平坐标。
///
/// 原函数名：`CD2DP(z, L, fa, gst)`。输入经纬度和恒星时均为弧度，
/// 返回 `[方位角, 高度角, 距离]`；不包含大气折射。
List<double> cD2DP(List<double> z, double L, double fa, double gst) {
  final result = List<double>.from(z);
  result[0] += piHalf - gst - L;
  final horizon = llrConv(result, piHalf - fa);
  horizon[0] = rad2mrad(-piHalf - horizon[0]);
  return horizon;
}

/// 原始大小写命名的兼容别名。
List<double> CD2DP(List<double> z, double L, double fa, double gst) =>
    cD2DP(z, L, fa, gst);

/// 两个球面坐标的角距离。
///
/// 原函数名：`j1_j2(J1, W1, J2, W2)`。
double j1J2(double j1, double w1, double j2, double w2) {
  var dJ = rad2rrad(j1 - j2);
  final dW = w1 - w2;
  if (dJ.abs() < 1 / 1000 && dW.abs() < 1 / 1000) {
    dJ *= math.cos((w1 + w2) / 2);
    return math.sqrt(dJ * dJ + dW * dW);
  }
  return math.acos(
    math.sin(w1) * math.sin(w2) + math.cos(w1) * math.cos(w2) * math.cos(dJ),
  );
}

/// 原始下划线命名的兼容别名。
double j1_j2(double j1, double w1, double j2, double w2) =>
    j1J2(j1, w1, j2, w2);

/// 平均大气折射修正（真高度角转视高度角）。
///
/// 原函数名：`MQC(h)`；仅适用于地平线以上的真高度角。
double MQC(double h) => .0002967 / math.tan(h + .003138 / (h + .08919));

/// 反向平均大气折射修正（视高度角转真高度角）。
///
/// 原函数名：`MQC2(ho)`。
double MQC2(double ho) => -0.0002909 / math.tan(ho + .002227 / (ho + .07679));

/// 传入力学时 J2000 日数，返回平恒星时。
///
/// 原函数名：`pGST2(jd)`。
double pGST2(double jd) {
  final dt = dtT(jd);
  return pGst(jd - dt, dt);
}

/// 地平视差修正。
///
/// 原函数名：`parallax(z, H, fa, high)`。输入坐标的距离可以是 AU 或
/// 千米；小于 500 的距离按 AU 处理，返回值直接写回 [z]。
void parallax(List<double> z, double hourAngle, double latitude, double high) {
  final distanceScale = z[2] < 500 ? csAU : 1.0;
  z[2] *= distanceScale;
  final u = math.atan(csBa * math.tan(latitude));
  final g = z[0] + hourAngle;
  final r0 = csREar * math.cos(u) + high * math.cos(latitude);
  final z0 = csREar * math.sin(u) * csBa + high * math.sin(latitude);
  final observer = [r0 * math.cos(g), r0 * math.sin(g), z0];
  final body = llr2xyz(z);
  final corrected = xyz2llr([
    body[0] - observer[0],
    body[1] - observer[1],
    body[2] - observer[2],
  ]);
  z
    ..[0] = corrected[0]
    ..[1] = corrected[1]
    ..[2] = corrected[2] / distanceScale;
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
