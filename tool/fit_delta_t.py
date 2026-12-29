"""Print the 2012–2050 rows of delta_t.dart using Skyfield's bundled data.

Run with Python 3, numpy and skyfield==1.51. No ephemeris download is needed.
"""

import numpy as np
import skyfield
from skyfield.api import load


def main():
    if skyfield.__version__ != '1.51':
        raise SystemExit('Use skyfield==1.51 to preserve the original knots.')
    ts = load.timescale(builtin=True)
    years = [*range(2012, 2050, 4), 2050]
    # From 2016 the knots are Jan 1 TT values rounded to 0.0001 seconds.
    knots = ts.tt(years, 1, 1)
    values = np.round(knots.delta_t, 4)
    values[0] = 66.8  # Preserve the endpoint of the original 2005–2012 row.
    for i, year in enumerate(years[:-1]):
        start, end = knots.tt[i:i + 2]
        days = np.arange(start, end)
        u = (days - start) / (end - start)
        a, b = values[i:i + 2]
        # Fit daily residuals to the line between the two fixed endpoints.
        # Both basis functions vanish at u=0 and u=1.
        residual = ts.tt_jd(days).delta_t - (a + (b - a) * u)
        basis = np.column_stack((u - u**3, u**2 - u**3))
        p, q = np.linalg.lstsq(basis, residual, rcond=None)[0]
        if year == 2012:
            # The fixed 66.8 s knot is high. Avoid an artificial dip by
            # constraining the initial slope to zero and refitting q.
            p = a - b
            q = np.linalg.lstsq(basis[:, 1:], residual - p * basis[:, 0],
                                rcond=None)[0][0]
        # dtCalc uses t=10u. Round first, then derive the cubic term so that
        # the printed coefficients still give exactly b at t=10 in decimal.
        c1 = round((b - a + p) / 10, 9)
        c2 = round(q / 100, 10)
        c3 = (b - a - 10 * c1 - 100 * c2) / 1000
        print(f'  {year}, {a:.4f}, {c1:.9f}, {c2:.10f}, {c3:.11f},')


if __name__ == '__main__':
    main()
