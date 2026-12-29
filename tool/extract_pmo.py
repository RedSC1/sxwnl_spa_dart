"""Extract the PMO regression fixtures from local PDFs (see test/fixtures/pmo)."""

import calendar
import csv
import re
import subprocess
import sys
import unicodedata
from datetime import date, datetime, timedelta
from pathlib import Path

OUTPUT = Path(__file__).resolve().parents[1] / 'test/fixtures/pmo'
MONTHS = '正 二 三 四 五 六 七 八 九 十 十一 十二'.split()
DAYS = ('初一 初二 初三 初四 初五 初六 初七 初八 初九 初十 '
        '十一 十二 十三 十四 十五 十六 十七 十八 十九 二十 '
        '廿一 廿二 廿三 廿四 廿五 廿六 廿七 廿八 廿九 三十').split()
CELL = re.compile(r'(闰?[正一二三四五六七八九十]+月)?(..)'
                  r'([甲乙丙丁戊己庚辛壬癸][子丑寅卯辰巳午未申酉戌亥])([日一二三四五六])')


def pages(pdf, first, last):
    text = subprocess.check_output(
        ['pdftotext', '-layout', '-f', str(first), '-l', str(last), str(pdf), '-'],
        encoding='utf-8',
    )
    return unicodedata.normalize('NFKC', text).split('\f')[:last - first + 1]


def calendar_tables(pdf):
    cells, terms = {}, []
    for i, page in enumerate(pages(pdf, 555, 620)):
        year, start = 2005 + i // 3, 1 + 4 * (i % 3)
        assert str(year) in page.splitlines()[0]
        # Each page has four Gregorian months; skip the month headings.
        rows = re.findall(r'^ *(\d{1,2}) +(.+)$', page, re.M)[1:]
        assert len(rows) == 31
        for day, (label, row) in enumerate(rows, 1):
            months = [m for m in range(start, start + 4)
                      if day <= calendar.monthrange(year, m)[1]]
            text = row.replace(' ', '')
            values = CELL.findall(text)
            assert int(label) == day and len(values) == len(months)
            assert ''.join(''.join(v) for v in values) == text
            for month, (name, lunar_day, gz, weekday) in zip(months, values):
                d = date(year, month, day)
                assert weekday == '一二三四五六日'[d.weekday()]
                cells[d] = name, DAYS.index(lunar_day) + 1, gz
        entries = re.findall(r'([一-鿿]{2})\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)', page)
        assert len(entries) == 8
        for name, *parts in entries:
            terms.append((datetime(year, *map(int, parts)), name))
    return cells, sorted(terms)


def daily_rows(cells):
    # The final month (十一月大) is identified on p. 5 of the 2026 almanac.
    sizes = {}
    for d in sorted(cells, reverse=True):
        day = cells[d][1]
        if d == date(2026, 12, 31):
            size = 30
        elif cells[d + timedelta(days=1)][1] == 1:
            size = day
        else:
            assert cells[d + timedelta(days=1)][1] == day + 1
        assert size in (29, 30)
        sizes[d] = size

    lunar_year = 2004
    for d, (name, day, gz) in sorted(cells.items()):
        # The month label is printed on Gregorian and lunar month starts.
        if d == date(2005, 1, 1) or day == 1:
            leap = int(name.startswith('闰'))
            month = MONTHS.index(name.lstrip('闰')[:-1]) + 1
            if month == 1 and not leap:
                lunar_year = d.year
        elif name:
            assert name == '闰' * leap + MONTHS[month - 1] + '月'
        yield d, lunar_year, month, leap, day, sizes[d], gz


def moon_phases(pdf, year):
    page, = pages(pdf, 7, 7)
    labels = page.splitlines()[2].split()[1:]
    # Page 7 also includes the first two months of the following year.
    rows = re.findall(r'^ *([一二三四五六七八九十]+月) +(.+)$', page, re.M)[:12]
    assert len(rows) == 12
    for month, (label, row) in enumerate(rows, 1):
        assert label == ('一' if month == 1 else MONTHS[month - 1]) + '月'
        # Poppler can join two-digit day and hour fields, e.g. 2521 41.
        fields = re.findall(r'\d{1,2}|-', row)
        assert len(fields) == 3 * len(labels)
        for i, name in enumerate(labels):
            parts = fields[3*i:3*i+3]
            if parts != ['-'] * 3:
                yield datetime(year, month, *map(int, parts)), name


def write_csv(filename, header, rows):
    with (OUTPUT / filename).open('w', encoding='utf-8', newline='') as f:
        writer = csv.writer(f, lineterminator='\n')
        writer.writerow(header.split())
        writer.writerows(rows)


def main(source):
    cells, terms = calendar_tables(source / 'calendar.pdf')
    daily = list(daily_rows(cells))
    phases = [event for y in range(2022, 2027)
              for event in moon_phases(source / f'{y}.pdf', y)]
    assert (len(daily), len(terms), len(phases)) == (8035, 528, 248)
    assert {t.date() for t, name in phases if name == '朔'} == {
        d for d, _, _, _, day, _, _ in daily if d.year >= 2022 and day == 1
    }
    write_csv('daily.csv', 'date lunar_year month leap day month_size ganzhi', daily)
    for filename, events in [('terms.csv', terms), ('phases.csv', phases)]:
        write_csv(filename, 'date time name',
                  ((t.date(), t.strftime('%H:%M'), name) for t, name in events))


if __name__ == '__main__':
    main(Path(sys.argv[1]))
