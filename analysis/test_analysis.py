"""Known-answer tests for the log parsers: `python3 -I analysis/test_analysis.py` (exit 0 when all pass).
Expected rows are worked out by hand from the fixtures in analysis/fixtures/."""
import os
import subprocess
import sys

here = os.path.dirname(os.path.abspath(__file__))
fx = os.path.join(here, "fixtures")


def run(script, *args):
    out = subprocess.run([sys.executable, "-I", os.path.join(here, script), *args], capture_output=True, text=True)
    if out.returncode != 0:
        raise SystemExit(f"{script} exited {out.returncode}: {out.stderr}")
    return out.stdout.splitlines()


def expect(lines, row):
    if row not in lines:
        raise SystemExit("missing row:\n  " + row + "\ngot:\n  " + "\n  ".join(lines))


tables = run("parse.py", os.path.join(fx, "configs.log"), os.path.join(fx, "prove.log"))
# slots: 118.50 + 9.50 and 118.00 + 10.00; lowest sumcheck = min(160, 155.5, basecase 170) = 155.50
expect(tables, "| f | 10 | 2 | 118.50 + 9.50 = 128.00 (100); 118.00 + 10.00 = 128.00 (90) | 155.50 | 190.42 |")
# prove 10, 30, 11 -> min 10, median 11, max 30; verify median 2; totals 100..200
expect(tables, "| f | 10 | 3 | 10.0 / 11.0 / 30.0 | 2.0 | 100 / 200 (NARG 50) |")

ops = run("fieldops.py", os.path.join(fx, "forge-test.log"))
# (3000 - 1000) / 1000 = 2.00; (2000 - 1000) / 1000 = 1.00; (26000 - 1000) / 1000 = 25.00; ratio 25 / 2 = 12.50
expect(ops, "| BN254 Fr mulmod | 3,000 | 2.00 |")
expect(ops, "| Goldilocks Fp mulmod | 2,000 | 1.00 |")
expect(ops, "| Goldilocks Fp3 mul (schoolbook, x^3 = 2) | 26,000 | 25.00 |")
expect(ops, "Fp3 / BN254 ratio: 12.50")
print("analysis tests: 6 of 6 rows match")
