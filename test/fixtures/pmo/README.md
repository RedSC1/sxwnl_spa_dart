# 紫金山天文台历表回归数据

数据来自中国科学院紫金山天文台的[历书查询](https://pmo.cas.cn/xwdt2019/kpdt2019/202203/t20220309_6386774.html)。运行 `dart test test/pmo_calendar_test.dart` 只读取仓库内的 UTF-8 CSV，不需要联网、Python 或 PDF。

| 文件 | 覆盖范围 | 来源 |
| --- | --- | --- |
| `daily.csv` | 2005–2026 年逐日农历、月大小、纪日干支，共 8,035 天 | [《1821–2026 年日历》](https://pmo.cas.cn/xwdt2019/kpdt2019/202203/P020261214739793493358.pdf#page=555)第 555–620 页 |
| `terms.csv` | 同期 528 个节气的北京时间 | 同上，每页下方的节气表 |
| `phases.csv` | 2022–2026 年 248 次朔、上弦、望、下弦的北京时间 | [2022](https://pmo.cas.cn/xwdt2019/kpdt2019/202203/P020240201504886742716.pdf#page=7)、[2023](https://pmo.cas.cn/xwdt2019/kpdt2019/202203/P020240201504887882408.pdf#page=7)、[2024](https://pmo.cas.cn/xwdt2019/kpdt2019/202203/P020240201504888053250.pdf#page=7)、[2025](https://pmo.cas.cn/xwdt2019/kpdt2019/202203/P020241223526694003756.pdf#page=7)、[2026](https://pmo.cas.cn/xwdt2019/kpdt2019/202203/P020251230620718707826.pdf#page=7) 年《日历资料》第 7 页 |

## 核对规则

- `daily.csv` 用公历日期索引。农历年从正月初一起算，`leap=1` 表示闰月。月大小取下一次初一前一天的农历日序。末月取自 [2026 年《日历资料》第 5 页](https://pmo.cas.cn/xwdt2019/kpdt2019/202203/P020251230620718707826.pdf#page=5)的十一月大。
- 22 年的 272 个初一逐一与北京时间合朔日核对。2005–2021 年缺少完整的官方月相时分，未用本库计算值填补。
- 节气和主月相必须名称、日期和时区完全相符。官方时刻只印到分钟，默认允许计算值与印刷时分相差 −30 秒（含）到 +30 秒（不含）。[测试中的八个已知边界](../../pmo_calendar_test.dart)仅在已知偏差方向上放宽至 −32 秒（含）或 +32 秒（不含）。官方时分保持原值。新增的跨分钟偏差会使测试失败。

## 重新提取

下载上表六份 PDF，将多年日历命名为 `calendar.pdf`，各年资料命名为 `2022.pdf` 至 `2026.pdf`，放在同一目录。在项目根目录运行以下命令。提取脚本使用 Python 3 标准库和 Poppler 的 `pdftotext -layout`，已用 Poppler 26.04.0 验证。

```sh
python3 tool/extract_pmo.py /path/to/pdfs
dart test test/pmo_calendar_test.dart
```
