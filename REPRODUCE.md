# Reproduce

Needs git, a Rust toolchain manager (rustup picks `nightly-2026-03-04` from ProveKit's `rust-toolchain.toml`),
Foundry's `forge` with solc 0.8.30, and Python 3.9 or newer (standard library only). About 1 GB of memory per proof
at 2^20 and a few GB of disk for the build.

```
bash scripts/run.sh                       # fetch ProveKit at the pin, probe, prove, EVM microbenchmark, tables
SKIP_PROVE=1 bash scripts/run.sh          # configs and the EVM microbenchmark only
PGB_REPS=10 PGB_PROVE_SIZES=16,20 bash scripts/run.sh
```

What `scripts/run.sh` does:

1. Clones `worldfnd/provekit` into `_ext/provekit` (or uses `PROVEKIT_DIR`), checks out
   `5ecf4c7987b35b33e9abd0f807b8e31804bbbc8f` and refuses a work tree with local edits.
2. Copies `probe/goldilocks_probe.rs` into `tooling/provekit-fixtures/tests/`, records its sha256 in
   `runs/logs/probe.sha256`, runs `pgb_configs` (`runs/logs/configs.log`) and `pgb_prove` (`runs/logs/prove.log`),
   then removes the copy. The prove step runs with `RAYON_NUM_THREADS=8` unless set otherwise, under
   `/usr/bin/time -v` when it is installed; `prove.log` starts with `uptime`, the thread settings, and ends with
   `uptime` and the peak resident memory.
3. Runs `forge test -vv` in `evm/` (`runs/logs/forge-test.log`): 5 tests in `FieldOps.t.sol` (gas and the first
   known answers) and 3 in `FieldOpsKat.t.sol` (distinct-coefficient known answers and a fuzz test against a
   reference product, 1,024 runs with the seed in `foundry.toml`).
4. Runs the parser known-answer tests (`analysis/test_analysis.py`), then prints the tables of RESULTS sections 2 to 4
   with `analysis/parse.py` and `analysis/fieldops.py` (`runs/logs/tables.md`, `runs/logs/fieldops.md`).

Timings move with the host's load; compare runs by the `uptime` lines and repeat a run on a quiet host for absolute
times.

Showing the tests can fail: `bash scripts/plant.sh` plants 9 mutants in `evm/src/FieldOps.sol` and 3 in the
parsers, one at a time. For each it runs the tests (expect red), restores the file and checks its sha256, and runs
again (expect green). It writes `runs/logs/plant-<name>-red.log`, `plant-<name>-green.log` and one summary line per
mutant to `runs/logs/plant-summary.log`, and exits non-zero if any mutant stays green.

The logs RESULTS cites are copies of `runs/logs/` from three runs, in `results/2026-12-14/run1` to `run3`, with
local paths shortened: the repository root reads `<work>`, the ProveKit checkout `<work>/_ext/provekit`, the cargo
target directory `<work>/target`, and the local job wrapper in a timed command line reads `<runner>`.
Each run ships the `PGB slots`, `PGB config` and `PGB blinding` lines of its `configs.log` as `configs-pgb.log`, in the
format the current probe prints (code-switch slots on the `PGB slots` line). The three runs used an earlier probe,
sha256 `18b0a3a1` in `run3/probe.sha256`, whose `PGB slots` line carried further whir plan fields and whose
`configs.log` also carried whir's `Debug` dump of each configuration; the shipped lines are trimmed to the current
format. `results/2026-12-14/recheck/` holds the output of `SKIP_PROVE=1 bash scripts/run.sh` with the current probe
(sha256 `5674690f`): its 36 `PGB` lines are byte-identical to each run's `configs-pgb.log`.

Each `prove.log` opens with compiler warnings that cargo replays for ProveKit's own crates at the pin (unused imports
and items upstream); they come from the build, before the probe runs.
