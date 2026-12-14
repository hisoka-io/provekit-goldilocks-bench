| operation | test gas | per multiplication, (test - empty) / 1000 |
|---|---:|---:|
| BN254 Fr mulmod | 76,580 | 16.12 |
| Goldilocks Fp mulmod | 76,502 | 16.04 |
| Goldilocks Fp3 mul (schoolbook, x^3 = 2) | 261,707 | 201.25 |
| empty loop | 60,460 | |

Fp3 / BN254 ratio: 12.48
