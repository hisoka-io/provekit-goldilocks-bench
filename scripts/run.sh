#!/usr/bin/env bash
# Fetch ProveKit at the pinned commit, add the probe test, print the WHIR configs per proof field, time proofs,
# run the EVM field-arithmetic microbenchmark and print the tables. Logs go to runs/logs/.
#   PROVEKIT_DIR   existing ProveKit checkout to use (default: _ext/provekit, cloned here)
#   PGB_REPS       proofs per (field, size) cell (default 5)
#   PGB_PROVE_SIZES / PGB_CONFIG_SIZES   comma-separated log2 witness sizes (default 14,16,18,20)
#   SKIP_PROVE=1   configs and EVM microbenchmark only
#   RAYON_NUM_THREADS   prover threads (default 8)
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
pin=5ecf4c7987b35b33e9abd0f807b8e31804bbbc8f
pk=${PROVEKIT_DIR:-$here/_ext/provekit}
logs=$here/runs/logs
mkdir -p "$logs"

if [ ! -d "$pk/.git" ]; then
  git clone --filter=blob:none https://github.com/worldfnd/provekit.git "$pk"
fi
git -C "$pk" fetch -q origin "$pin" 2>/dev/null || true
git -C "$pk" checkout -q "$pin"
[ "$(git -C "$pk" rev-parse HEAD)" = "$pin" ] || { echo "ProveKit is not at $pin" >&2; exit 1; }
[ -z "$(git -C "$pk" status --porcelain --untracked-files=no)" ] || { echo "ProveKit work tree has local edits" >&2; exit 1; }

dst=$pk/tooling/provekit-fixtures/tests/goldilocks_probe.rs
cp "$here/probe/goldilocks_probe.rs" "$dst"
cmp -s "$here/probe/goldilocks_probe.rs" "$dst"
sha256sum "$here/probe/goldilocks_probe.rs" | tee "$logs/probe.sha256"

export CARGO_TARGET_DIR=${CARGO_TARGET_DIR:-$here/target}
export RAYON_NUM_THREADS=${RAYON_NUM_THREADS:-8}
timer=()
[ -x /usr/bin/time ] && timer=(/usr/bin/time -v)
cd "$pk"
cargo test -p provekit-fixtures --release --test goldilocks_probe pgb_configs -- --ignored --nocapture \
  2>&1 | tee "$logs/configs.log"
if [ "${SKIP_PROVE:-0}" != 1 ]; then
  { uptime; echo "nproc $(nproc) RAYON_NUM_THREADS=$RAYON_NUM_THREADS"; } > "$logs/prove.log"
  "${timer[@]}" cargo test -p provekit-fixtures --release --test goldilocks_probe pgb_prove -- --ignored --nocapture \
    2>&1 | tee -a "$logs/prove.log"
  uptime >> "$logs/prove.log"
fi
rm -f "$dst"

cd "$here/evm"
forge test -vv 2>&1 | tee "$logs/forge-test.log"

cd "$here"
python3 -I analysis/test_analysis.py
python3 -I analysis/parse.py "$logs/configs.log" "$logs/prove.log" | tee "$logs/tables.md"
python3 -I analysis/fieldops.py "$logs/forge-test.log" | tee "$logs/fieldops.md"
