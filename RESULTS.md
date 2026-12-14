# Results

Every number carries a tag: **MEASURED** (run here; command and log named), **DERIVED** (arithmetic on measured
numbers, formula shown), **READ** (from a cited source, read 2026-12-14) or **INFERRED** (reasoning). Logs are
written by `scripts/run.sh` under `runs/logs/`. The three runs cited here are shipped in
[`results/2026-12-14/`](results/2026-12-14/) as `run1`, `run2` and `run3` (run 2 is an independent re-run from a
fresh clone; local paths are shortened as REPRODUCE describes). The configuration output is identical in 3 of 3 runs;
each run carries its `PGB` summary lines as `configs-pgb.log`, and `results/2026-12-14/recheck/` holds the same lines
from a configs-only run of the current probe (byte-identical, REPRODUCE describes the format).

Setup: ProveKit `5ecf4c7987b35b33e9abd0f807b8e31804bbbc8f` (main head, committed 2026-12-10), whir `d2b16529`,
toolchain `nightly-2026-03-04` from ProveKit's `rust-toolchain.toml`, release build, x86-64, 16 hardware threads.
`scripts/run.sh` sets `RAYON_NUM_THREADS=8` (overridable) and wraps the prove step in `/usr/bin/time -v`; run 3's
`prove.log` records both. Runs 1 and 2 used earlier revisions of the script: run 1's `prove.log` records the
`/usr/bin/time -v` block, and run 2's records `nproc`, the prove lines and `uptime`.

Proof fields as ProveKit names them: `GoldilocksField` (witness committed in the 64-bit base field, challenges in
the cubic extension `Field64_3`), `GoldilocksEfField` (everything in `Field64_3`, used by ProveKit for circuits
whose witness holds challenge values, such as LogUp lookups) and `Bn254Field`. ProveKit's stock commitment profile
for all three: target 128 bits per slot, Johnson regime, starting rate 1/4, folding 3,
proof of work at most 10 bits per slot, zero-knowledge witness mode, SHA-256 Merkle hashing in the fixtures.

## 1. Does a Noir program prove over Goldilocks at this commit? (READ)

The Goldilocks backend proves and verifies R1CS that is built directly in Rust. The Noir frontend is wired to BN254
end to end, so a Noir program over Goldilocks is the next milestone upstream. Coverage: 4 of 4 layers checked.

| Layer | What the code does at `5ecf4c7` | Where |
|---|---|---|
| Noir field | ACIR's `FieldElement` is BN254's scalar field, or BLS12-381's with the crate feature `bls12_381`; these are the two fields it offers | noir `v1.0.0-beta.26` `acvm-repo/acir_field/Cargo.toml` (`[features] bn254, bls12_381`), `src/lib.rs:28-51` |
| ACIR to R1CS | builds `R1CS<provekit_backend_bn254::FieldElement>` and imports the BN254 witness builders | `provekit/r1cs-compiler/src/noir_to_r1cs.rs:32-38`, `noir_proof_scheme.rs:18,28,169` |
| Backend glue | `NoirElement = acir::FieldElement`, `FieldElement = ark_bn254::Fr` | `provekit/backend/bn254/src/lib.rs:24-26` |
| CLI | `prepare` and `verify` take `Bn254Field` types | `tooling/cli/src/cmd/prepare.rs:13,331-332`, `verify.rs:5,31` |

What does work over Goldilocks (MEASURED here and READ): the field-generic prover and verifier (ProveKit pull
requests 458, 459, 460 and 470) prove synthetic R1CS fixtures over both Goldilocks fields, and ProveKit's own
roundtrip and soundness suites run over both. Open upstream items on the way to a Noir path: field-generic Mavros
proving (issue 526), LogUp challenges drawn in the base field (issues 473, 474, 477), and gadgets that assume a
field above 2^64, such as the spread-based SHA-256 (issue 285; Goldilocks' p is just below 2^64).

A Noir program can still reach a small field by emulating BN254 arithmetic inside it. An issue we filed (ProveKit
issue 527) records one such experimental route of ours over KoalaBear: a withdrawal circuit grew from 45,763 BN254
constraints to 59,012,745 rows (READ there). That route is our own experiment, separate from stock ProveKit.

**Reported ProveKit v2 features.** "ProveKit v2 adds Noir multi-field support and a BLS12-381 on-chain backend" is
**UNVERIFIED** as of 2026-12-14 and waits on code or a release: the four releases (v1.0.0 to v1.0.3), the 219
remote branches and a search of issues and pull requests carry the Goldilocks work listed above, and the branch
named `v2` is an ancestor of main (0 commits ahead, 302 behind). (READ)

## 2. Planner per-slot accounting, stock profile (MEASURED, `results/2026-12-14/run{1,2,3}/configs-pgb.log`, `PGB config` and `PGB slots` lines; identical in 3 of 3 runs)

Each code-switch slot is the planner's analytic bits plus its proof-of-work bits, Johnson regime, with the query
count in brackets. Sumcheck slots carry no proof of work. These values describe the slots whir's planner sizes
against its target; a protocol-level figure composes the slots and is a separate analysis.

| Proof field | Witness 2^nv | Rounds | Code-switch slots: analytic + PoW = total (queries) | Lowest sumcheck slot | ZK privacy bits |
|---|---:|---:|---|---:|---:|
| Goldilocks (base) | 14 | 3 | 118.40 + 9.60 (134); 118.06 + 9.94 (127); 118.55 + 9.45 (79), each 128.00 | 159.02 | 190.41 |
| BN254 | 14 | 3 | 118.40 + 9.60 (134); 118.26 + 9.74 (104); 118.55 + 9.45 (79), each 128.00 | 216.76 | 252.01 |
| Goldilocks (base) | 16 | 4 | 118.45 + 9.55 (129); 118.61 + 9.39 (142); 118.99 + 9.01 (76); 118.00 + 10.00 (57), each 128.00 | 155.73 | 190.00 |
| BN254 | 16 | 4 | 118.45 + 9.55 (129); 118.61 + 9.39 (142); 118.99 + 9.01 (76); 118.44 + 9.56 (52), each 128.00 | 216.29 | 251.60 |
| Goldilocks (base) | 18 | 5 | 118.63 + 9.37 (128); 118.78 + 9.22 (131); 118.04 + 9.96 (90); 118.12 + 9.88 (47); 120.03 + 7.97 (48), each 128.00 | 154.09 | 189.68 |
| BN254 | 18 | 5 | 118.63 + 9.37 (128); 118.78 + 9.22 (131); 119.74 + 8.26 (65); 118.12 + 9.88 (47); 120.03 + 7.97 (48), each 128.00 | 217.23 | 251.27 |
| Goldilocks (base) | 20 | 5 | 118.90 + 9.10 (128); 118.27 + 9.73 (128); 118.99 + 9.01 (85); 118.97 + 9.03 (46); 118.46 + 9.54 (38), each 128.00 | 150.79 | 189.68 |
| BN254 | 20 | 5 | 118.90 + 9.10 (128); 118.27 + 9.73 (128); 118.99 + 9.01 (85); 118.09 + 9.91 (52); 119.70 + 8.30 (36), each 128.00 | 211.35 | 251.27 |

- The Goldilocks extension-leaf field (`GoldilocksEfField`) prints the same values as the base-leaf field on 4 of 4
  sizes (MEASURED).
- 12 of 12 configs pass whir's own `validate()` (MEASURED, `valid=true`), and the blinding commitment reads 128.00
  on 12 of 12 (MEASURED, `PGB blinding`).
- The code-switch slots are set by the code rate, so both fields close them at 128.00 with nearly the same query
  counts (equal on 12 of 17 slots, MEASURED). Field size shows in the sumcheck slots (about 151 to 159 bits over the
  roughly 192-bit `Field64_3` against 211 to 217 over BN254) and in the zero-knowledge privacy term (about 190
  against 252); every one of them is above the 128 target (MEASURED).
- Digest: the fixtures use SHA-256 (256-bit digests) for both fields.

## 3. Proving (MEASURED, `results/2026-12-14/run{1,2,3}/prove.log`, `PGB prove` lines; 5 proofs per cell per run)

Synthetic R1CS: a squaring chain with 2^nv witnesses and one constraint per witness (ProveKit's own profiling
fixture). Prove time covers commit plus prove, setup excluded, as in ProveKit's `profile.rs`. Every proof verified
(60 of 60 per run, 180 of 180 in all). The host was shared with other jobs: load average 14 to 37 (run 1), 29 to 40
(run 2) and 30 to 38 (run 3) on 16 threads, one-minute averages from the `uptime` lines in each log. Times are listed per run as
run 1 / run 2 / run 3; proof sizes are over all 15 proofs of a cell.

| Proof field | Witness 2^nv | Prove ms, median per run | Prove ms, min per run | Verify ms, median per run | Proof bytes, min / max of 15 | of which NARG |
|---|---:|---|---|---|---|---:|
| Goldilocks (base) | 14 | 60.5 / 188.3 / 79.2 | 59.1 / 115.3 / 44.8 | 13.5 / 52.0 / 19.9 | 230,696 / 234,856 | 22,320 |
| Goldilocks (ext) | 14 | 64.1 / 219.2 / 147.1 | 63.4 / 202.8 / 117.9 | 13.3 / 48.2 / 41.3 | 248,328 / 250,344 | 22,320 |
| BN254 | 14 | 67.7 / 240.2 / 246.5 | 63.6 / 167.5 / 206.5 | 12.8 / 32.4 / 41.3 | 294,128 / 298,384 | 29,192 |
| Goldilocks (base) | 16 | 95.6 / 273.6 / 604.4 | 94.5 / 93.6 / 342.7 | 20.7 / 48.9 / 86.9 | 286,376 / 289,896 | 24,104 |
| Goldilocks (ext) | 16 | 114.1 / 379.1 / 472.5 | 107.5 / 144.4 / 445.8 | 21.7 / 40.6 / 92.2 | 303,176 / 306,760 | 24,104 |
| BN254 | 16 | 106.4 / 110.8 / 521.3 | 93.8 / 100.3 / 366.6 | 17.8 / 21.6 / 56.1 | 364,336 / 367,696 | 31,952 |
| Goldilocks (base) | 18 | 177.0 / 178.2 / 807.4 | 166.8 / 148.1 / 261.4 | 43.8 / 53.0 / 136.3 | 342,744 / 345,112 | 26,272 |
| Goldilocks (ext) | 18 | 220.6 / 557.3 / 1,593.7 | 212.7 / 275.6 / 1,171.6 | 44.6 / 204.4 / 236.3 | 358,872 / 362,616 | 26,272 |
| BN254 | 18 | 466.3 / 1,593.8 / 1,504.4 | 211.7 / 1,100.6 / 1,224.2 | 62.3 / 184.1 / 199.1 | 422,160 / 425,840 | 35,064 |
| Goldilocks (base) | 20 | 1,043.1 / 2,406.9 / 2,160.8 | 934.3 / 1,282.6 / 1,905.8 | 200.7 / 549.6 / 427.5 | 365,400 / 368,376 | 26,992 |
| Goldilocks (ext) | 20 | 3,818.8 / 3,752.7 / 2,681.0 | 2,719.4 / 3,119.4 / 1,180.6 | 631.0 / 725.2 / 480.9 | 381,432 / 385,336 | 26,992 |
| BN254 | 20 | 2,252.7 / 3,848.6 / 3,161.0 | 1,650.1 / 3,201.3 / 1,233.3 | 306.9 / 432.2 / 356.4 | 450,512 / 454,192 | 35,768 |

- Proof size: Goldilocks (base) proofs are 21.0% to 21.2% smaller than BN254 at 2^16 and 18.5% to 19.0% smaller at
  2^20, per run by maxima (DERIVED: 1 - 289,832 / 367,696, 1 - 289,896 / 367,152 and 1 - 288,520 / 366,064 at
  2^16; 1 - 368,376 / 452,240, 1 - 367,992 / 454,032 and 1 - 368,312 / 454,192 at 2^20). The NARG part is fixed per
  cell; the hint part varies from proof to proof, which moves the totals by up to about 1%.
- Prove time: medians moved by 1.4x to 7.2x for the same cell between runs (DERIVED: largest over smallest median
  per cell), so these are load-bound readings. Goldilocks (base) had the lower median than BN254 at 2^14, 2^18 and
  2^20 in 3 of 3 runs, and at 2^16 in 1 of 3 (MEASURED). At 2^20 the base-field median ratio was 0.46, 0.63 and 0.68
  (DERIVED: median over median per run). By minimum the base field led at 2^20 in 2 of 3 runs (0.57, 0.40, 1.55).
  The extension-leaf field's 2^20 median sat above BN254's in 1 of 3 runs. A quiet-host run is the next milestone
  for absolute times and for the extension-leaf ordering.
- Peak resident memory of the largest process of a run, all cells: 965,172 KB (run 1) and 907,568 KB (run 3)
  (MEASURED, `/usr/bin/time -v`, `Maximum resident set size` in `prove.log`; 2 of 3 runs carry the block).
- The extension-leaf field is the one a Noir circuit with lookups would need at this commit (section 1, issues 473, 474),
  so its row is the relevant one for such circuits (INFERRED).

## 4. EVM verifier cost model

A Solidity verifier for Goldilocks proofs is the next milestone (READ: ProveKit's on-chain path at this commit is
its gnark export, which takes `Bn254Field` schemes, `tooling/provekit-gnark/src/gnark_config.rs:3,172`). The rows
below measure the field arithmetic such a verifier would run and price the proof as calldata.

Field arithmetic (MEASURED, `results/2026-12-14/run{1,2,3}/forge-test.log`, identical gas in 3 of 3 runs, `evm/`, solc 0.8.30, EVM `prague`, optimizer 20,000 runs; 1,000
dependent multiplications per test; per-operation DERIVED as (test gas - empty-loop gas) / 1,000):

| Operation | Test gas | Gas per multiplication |
|---|---:|---:|
| BN254 scalar field, `mulmod` | 76,580 | 16.12 |
| Goldilocks base field, `mulmod` | 76,502 | 16.04 |
| Goldilocks cubic extension `Field64_3`, schoolbook with one reduction per coefficient | 261,707 | 201.25 |
| empty loop | 60,460 | |

The Fp3 product is pinned on every coefficient. `test_knownAnswers` checks x times x^2 = 2, (-1)(-1) = 1 and
(1 + x + x^2)^2 = 5 + 4x + 3x^2. `FieldOpsKat.t.sol` adds products with distinct coefficients,
(1 + 2x + 3x^2)(4 + 5x + 6x^2) = 58 + 49x + 28x^2 and a full-width pair whose expected value was computed
independently in Python integers, plus a fuzz test (1,024 runs, fixed seed) against a reference that convolves
first and reduces x^3 = 2 and x^4 = 2x afterwards. `scripts/plant.sh` plants 9 mutants in `FieldOps.sol` (both
doubling shifts, 6 index swaps spread over c0, c1 and c2, and the base-field modulus) and 3
in the parsers: 12 of 12 turned the tests red, each file was restored by sha256 and the tests turned green
(MEASURED, `results/2026-12-14/run3/plant-summary.log`, logs in `run3/plants/`). The 12 include index swaps in c1 and c2
that only distinct coefficients detect.

- The EVM word is 256 bits, so a 64-bit field gains nothing per base multiplication (16.04 against 16.12), and one
  extension multiplication costs 12.48 BN254 multiplications (DERIVED: 201.25 / 16.12).
- Calldata, if every byte is non-zero (DERIVED: bytes x 40 under the EIP-7623 floor, bytes x 64 under EIP-7976):
  at 2^16, the largest Goldilocks (base) proof of the three runs, 289,896 bytes = 11.6M / 18.6M gas, and the largest
  BN254 proof, 367,696 bytes = 14.7M / 23.5M gas. Both stock proofs are above 131,072 bytes, the largest transaction
  geth's transaction pool accepts by default (a client policy rather than a consensus rule; READ: go-ethereum
  `core/txpool/legacypool/legacypool.go` `txMaxSize = 4 * txSlotSize`, 32 KiB slots, at `0942d71`), so an on-chain
  verifier uses a profile tuned for the EVM (section 5).
- INFERRED: in a WHIR-R1CS verifier, the challenge-side work (sumchecks, out-of-domain
  checks and the R1CS matrix evaluation at challenge points) runs in the extension field. On the EVM that work would
  cost more over Goldilocks than over BN254 (between 3x for base-by-extension and 12.5x for extension-by-extension
  products), while Merkle hashing and calldata shrink with the smaller proof. A gas figure needs a Goldilocks
  verifier; that build is the next milestone.

## 5. Next milestone: an EVM-tuned profile on real circuits

The stock profile above targets 128 bits per slot at rate 1/4 with SHA-256 digests. An on-chain verifier trades
these for a lower rate, more proof of work per slot and shorter digests, which shrinks the proof and the calldata.
Measuring Goldilocks and BN254 side by side at such a profile, on the same real circuit, follows the Noir path over
Goldilocks (section 1): that path lets one R1CS run over both fields, so prove time, proof size and verifier cost
compare row by row (INFERRED).
