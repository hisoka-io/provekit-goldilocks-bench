#!/usr/bin/env bash
# Show the EVM and analysis tests can fail: plant each mutant, run the tests (expect red), restore the file by
# sha256, run again (expect green). Logs go to runs/logs/plant-*.log; a summary line per mutant to plant-summary.log.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
logs=$here/runs/logs
mkdir -p "$logs"
summary=$logs/plant-summary.log
: > "$summary"

plant() { # <file> <old> <new>
  python3 -I - "$1" "$2" "$3" <<'PY'
import sys
path, old, new = sys.argv[1:4]
s = open(path, encoding="utf-8").read()
if s.count(old) != 1:
    sys.exit(f"plant: expected exactly one '{old}' in {path}, found {s.count(old)}")
open(path, "w", encoding="utf-8").write(s.replace(old, new))
PY
}

run_case() { # <name> <file> <test-cmd-dir> <old> <new> <cmd...>
  local name=$1 file=$2 dir=$3 old=$4 new=$5; shift 5
  local sum; sum=$(sha256sum "$file" | cut -d' ' -f1)
  cp "$file" "$file.orig"
  plant "$file" "$old" "$new"
  local red=0
  (cd "$dir" && "$@") > "$logs/plant-$name-red.log" 2>&1 || red=1
  mv "$file.orig" "$file"
  [ "$(sha256sum "$file" | cut -d' ' -f1)" = "$sum" ] || { echo "plant $name: restore failed" >&2; exit 1; }
  local green=1
  (cd "$dir" && "$@") > "$logs/plant-$name-green.log" 2>&1 || green=0
  echo "$name red=$red green=$green sha256=$sum" | tee -a "$summary"
  [ "$red" = 1 ] && [ "$green" = 1 ] || { echo "plant $name: expected red then green" >&2; exit 1; }
}

sol=$here/evm/src/FieldOps.sol
forge_t=(forge test)
run_case c0-shl   "$sol" "$here/evm" 'shl(1, add(mul(a1, b2)' 'shl(2, add(mul(a1, b2)' "${forge_t[@]}"
run_case c1-shl   "$sol" "$here/evm" 'shl(1, mul(a2, b2))' 'shl(2, mul(a2, b2))' "${forge_t[@]}"
run_case c0-idx   "$sol" "$here/evm" 'mod(add(mul(a0, b0)' 'mod(add(mul(a0, b1)' "${forge_t[@]}"
run_case c1-idx-a "$sol" "$here/evm" 'add(add(mul(a0, b1), mul(a1, b0))' 'add(add(mul(a0, b2), mul(a1, b0))' "${forge_t[@]}"
run_case c1-idx-b "$sol" "$here/evm" 'mul(a1, b0)), shl' 'mul(a1, b1)), shl' "${forge_t[@]}"
run_case c2-idx-a "$sol" "$here/evm" 'add(add(mul(a0, b2), mul(a1, b1))' 'add(add(mul(a0, b0), mul(a1, b1))' "${forge_t[@]}"
run_case c2-idx-b "$sol" "$here/evm" 'mul(a1, b1)), mul(a2, b0))' 'mul(a1, b2)), mul(a2, b0))' "${forge_t[@]}"
run_case c2-idx-c "$sol" "$here/evm" 'mul(a2, b0)), P)' 'mul(a2, b1)), P)' "${forge_t[@]}"
run_case gl1-mod  "$sol" "$here/evm" 'mulmod(acc, b, P)' 'mulmod(acc, b, R)' "${forge_t[@]}"

py_t=(python3 -I analysis/test_analysis.py)
run_case parse-min "$here/analysis/parse.py" "$here" 'min(sc)' 'max(sc)' "${py_t[@]}"
run_case parse-med "$here/analysis/parse.py" "$here" 'statistics.median(p)' 'statistics.mean(p)' "${py_t[@]}"
run_case fieldops-base "$here/analysis/fieldops.py" "$here" '(gas[k] - base) / N' '(gas[k]) / N' "${py_t[@]}"
