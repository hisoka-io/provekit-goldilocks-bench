# provekit-goldilocks-bench

Can a Noir program be proved over the Goldilocks field at a pinned ProveKit commit, and how do Goldilocks proofs
compare with BN254 proofs on prover time, proof size, verifier cost and per-slot soundness accounting?

At ProveKit `5ecf4c7` (main, 2026-12-10) the Goldilocks backend proves and verifies R1CS built in Rust, with the
same per-slot planner accounting as BN254 and proofs about 19 to 21% smaller at 2^16 to 2^20 witnesses. The Noir
path runs over BN254: Noir's field type, ProveKit's ACIR-to-R1CS compiler and its CLI are all BN254 at this commit,
so a Noir circuit over Goldilocks is the next milestone upstream (field-generic frontend and Mavros proving,
base-field LogUp challenges).

**Status: experimental.** Numbers are MEASURED on one shared, loaded host (three runs), synthetic R1CS, ProveKit's
stock profile.

| Headline (ProveKit stock profile: planner target 128, Johnson, rate 1/4) | Goldilocks (base-field commit) | BN254 |
|---|---:|---:|
| Noir program proves end to end at this commit (READ) | next milestone | yes |
| Proof size at 2^16 witnesses, observed range over 15 proofs of 3 runs (MEASURED) | 286,376 to 289,896 B | 364,336 to 367,696 B |
| Proof size at 2^20 witnesses, observed range over 15 proofs of 3 runs (MEASURED) | 365,400 to 368,376 B | 450,512 to 454,192 B |
| Prove at 2^20, median of 5, per run (MEASURED, host load 14 to 40 on 16 threads) | 1,043 / 2,407 / 2,161 ms | 2,253 / 3,849 / 3,161 ms |
| Code-switch slots, planner accounting, analytic + PoW (MEASURED, 4 of 4 code-switch slots at 2^16) | 128.00 | 128.00 |
| Lowest sumcheck slot at 2^16 (MEASURED) | 155.73 | 216.29 |
| One field multiplication on the EVM, base / challenge field (MEASURED, forge) | 16.04 / 201.25 gas | 16.12 / 16.12 gas |

The bit values describe the whir planner's per-slot targets (Johnson regime, SHA-256 digests); a protocol-level figure
composes the slots and is a separate analysis. Proof sizes vary by up to about 1% from proof to proof (the hint part),
so a re-run can land a few hundred bytes outside the observed ranges. Prove-time medians moved by 1.4x to 7.2x between
runs with the host's load. Goldilocks (base) had the lower median at 2^14, 2^18 and 2^20 in 3 of 3 runs, and at
2^16 in 1 of 3; a quiet-host timing run is the next milestone. Full tables, the 2^14 to 2^20 sweep, the
extension-field variant and the EVM cost model are in [RESULTS.md](RESULTS.md); the logs of all three runs are in
[results/2026-12-14/](results/2026-12-14/).

## Run it

```
bash scripts/run.sh                 # fetch ProveKit at the pin, add the probe, configs + proofs + EVM microbenchmark
SKIP_PROVE=1 bash scripts/run.sh    # configs and EVM microbenchmark only
cd evm && forge test -vv            # the EVM field-arithmetic microbenchmark and its known-answer tests
bash scripts/plant.sh               # show the EVM and parser tests can fail (plant, red, restore, green)
```

Requirements and outputs: [REPRODUCE.md](REPRODUCE.md).

## What is here

- `probe/goldilocks_probe.rs`: a test file copied into ProveKit's fixture crate. It prints the derived WHIR witness
  and blinding configurations per proof field and size, and times prove and verify of ProveKit's squaring-chain
  fixture per field.
- `evm/`: a forge microbenchmark of one BN254 multiplication, one Goldilocks multiplication and one multiplication in
  Goldilocks' cubic extension, with known-answer tests and a fuzz test against a reference product.
- `analysis/`: log parsers that print the RESULTS tables, with known-answer tests on small fixtures.
- `results/2026-12-14/`: the logs of the three runs RESULTS cites (local paths shortened).

## Builds on

ProveKit (World Foundation, MIT), whir (Arnon, Chiesa, Fenzi, Yogev and contributors, MIT OR Apache-2.0), Noir
(MIT OR Apache-2.0, read for its field features). Credits and pins in [NOTICE](NOTICE); every source in
[SOURCES.md](SOURCES.md).

## Licence

MIT OR Apache-2.0, at your option (LICENSE, LICENSE-MIT, LICENSE-APACHE).
