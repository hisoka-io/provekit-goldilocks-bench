"""Per-multiplication gas from a `forge test -vv` log of evm/: `python3 -I analysis/fieldops.py <forge-test.log>`."""
import re
import sys

N = 1000
gas = {m[1]: int(m[2]) for m in re.finditer(r"\[PASS\] test_gas_(\w+)\(\) \(gas: (\d+)\)", open(sys.argv[1]).read())}
base = gas["empty"]
print("| operation | test gas | per multiplication, (test - empty) / 1000 |")
print("|---|---:|---:|")
for k, label in [("bn254", "BN254 Fr mulmod"), ("gl1", "Goldilocks Fp mulmod"), ("gl3", "Goldilocks Fp3 mul (schoolbook, x^3 = 2)")]:
    print(f"| {label} | {gas[k]:,} | {(gas[k] - base) / N:.2f} |")
print(f"| empty loop | {base:,} | |")
print(f"\nFp3 / BN254 ratio: {(gas['gl3'] - base) / (gas['bn254'] - base):.2f}")
