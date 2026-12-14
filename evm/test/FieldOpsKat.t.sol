// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {FieldOps} from "../src/FieldOps.sol";

/// Known answers for the Fp3 product with distinct coefficients, plus a fuzz test against a reference that
/// convolves first and reduces x^3 = 2, x^4 = 2x afterwards. Kept apart from FieldOpsTest so the gas tests'
/// dispatch cost is unchanged.
contract FieldOpsKatTest {
    uint256 internal constant P = 0xffffffff00000001;
    FieldOps internal f;

    function setUp() public {
        f = new FieldOps();
    }

    function reference3(uint256[3] memory a, uint256[3] memory b) internal pure returns (uint256[3] memory c) {
        uint256[5] memory d;
        for (uint256 i = 0; i < 3; i++) {
            for (uint256 j = 0; j < 3; j++) {
                d[i + j] = addmod(d[i + j], mulmod(a[i], b[j], P), P);
            }
        }
        c[0] = addmod(d[0], mulmod(2, d[3], P), P);
        c[1] = addmod(d[1], mulmod(2, d[4], P), P);
        c[2] = d[2];
    }

    /// (1 + 2x + 3x^2)(4 + 5x + 6x^2) = 4 + 13x + 28x^2 + 27x^3 + 18x^4 = 58 + 49x + 28x^2.
    function test_knownAnswerDistinctSmall() public view {
        (uint256 c0, uint256 c1, uint256 c2) = f.loopGl3(1, [uint256(1), 2, 3], [uint256(4), 5, 6]);
        require(c0 == 58, "small c0");
        require(c1 == 49, "small c1");
        require(c2 == 28, "small c2");
        (c0, c1, c2) = f.loopGl3(1, [uint256(4), 5, 6], [uint256(1), 2, 3]);
        require(c0 == 58 && c1 == 49 && c2 == 28, "small commuted");
    }

    /// Full-width coefficients; expected values computed independently in Python integers.
    function test_knownAnswerDistinctLarge() public view {
        (uint256 c0, uint256 c1, uint256 c2) = f.loopGl3(
            1,
            [uint256(0xfffffffeffffffff), 0x123456789abcdef0, 0xfffffffefffffffe],
            [uint256(0xfedcba9876543210), 0xfffffffefffffffc, 0x0f0e0d0c0b0a0908]
        );
        require(c0 == 0xc3875c3d70d8f2ae, "large c0");
        require(c1 == 0xa096aed72a3f84ae, "large c1");
        require(c2 == 0x8a4805bf813efd14, "large c2");
    }

    function testFuzz_matchesReference(uint256[3] memory a, uint256[3] memory b) public view {
        for (uint256 i = 0; i < 3; i++) {
            a[i] %= P;
            b[i] %= P;
        }
        (uint256 c0, uint256 c1, uint256 c2) = f.loopGl3(1, a, b);
        uint256[3] memory r = reference3(a, b);
        require(c0 == r[0], "fuzz c0");
        require(c1 == r[1], "fuzz c1");
        require(c2 == r[2], "fuzz c2");
    }
}
