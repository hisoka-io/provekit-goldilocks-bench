// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

/// Gas microbenchmark for the field arithmetic a WHIR verifier spends most of its non-hash gas on:
/// one BN254 scalar-field multiplication against one multiplication in Goldilocks' cubic extension
/// Fp3 = Fp[x] / (x^3 - 2), p = 2^64 - 2^32 + 1 (the extension whir's `Field64_3` uses).
/// Each loop runs `n` dependent multiplications; the empty loop measures the loop overhead.
contract FieldOps {
    uint256 internal constant R = 0x30644e72e131a029b85045b68181585d2833e84879b9709143e1f593f0000001;
    uint256 internal constant P = 0xffffffff00000001;

    function loopEmpty(uint256 n, uint256 a) external pure returns (uint256 acc) {
        assembly {
            acc := a
            for { let i := 0 } lt(i, n) { i := add(i, 1) } { acc := xor(acc, i) }
        }
    }

    function loopBn254(uint256 n, uint256 a, uint256 b) external pure returns (uint256 acc) {
        assembly {
            acc := a
            for { let i := 0 } lt(i, n) { i := add(i, 1) } { acc := xor(mulmod(acc, b, R), i) }
        }
    }

    /// (a0 + a1 x + a2 x^2)(b0 + b1 x + b2 x^2) mod (x^3 - 2): schoolbook, one reduction per coefficient.
    /// Every partial product is below 2^128 and every coefficient sum below 2^131, so no overflow.
    function loopGl3(uint256 n, uint256[3] calldata a, uint256[3] calldata b)
        external
        pure
        returns (uint256 c0, uint256 c1, uint256 c2)
    {
        assembly {
            let a0 := calldataload(a)
            let a1 := calldataload(add(a, 0x20))
            let a2 := calldataload(add(a, 0x40))
            let b0 := calldataload(b)
            let b1 := calldataload(add(b, 0x20))
            let b2 := calldataload(add(b, 0x40))
            for { let i := 0 } lt(i, n) { i := add(i, 1) } {
                c0 := mod(add(mul(a0, b0), shl(1, add(mul(a1, b2), mul(a2, b1)))), P)
                c1 := mod(add(add(mul(a0, b1), mul(a1, b0)), shl(1, mul(a2, b2))), P)
                c2 := mod(add(add(mul(a0, b2), mul(a1, b1)), mul(a2, b0)), P)
                a0 := xor(c0, and(i, 1))
                a1 := c1
                a2 := c2
            }
        }
    }

    /// One Goldilocks base-field multiplication, for the base-field half of a base-committed opening.
    function loopGl1(uint256 n, uint256 a, uint256 b) external pure returns (uint256 acc) {
        assembly {
            acc := a
            for { let i := 0 } lt(i, n) { i := add(i, 1) } { acc := xor(mulmod(acc, b, P), i) }
        }
    }
}
