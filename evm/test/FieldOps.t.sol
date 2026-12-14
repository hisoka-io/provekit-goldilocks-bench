// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {FieldOps} from "../src/FieldOps.sol";

/// No forge-std. `forge test` prints each test's gas; per-multiplication gas is
/// (test_gas_X - test_gas_empty) / N, computed by `analysis/fieldops.py`.
contract FieldOpsTest {
    uint256 internal constant N = 1000;
    FieldOps internal f;

    function setUp() public {
        f = new FieldOps();
    }

    function test_knownAnswers() public view {
        uint256 r = 0x30644e72e131a029b85045b68181585d2833e84879b9709143e1f593f0000001;
        require(f.loopBn254(1, r - 1, r - 1) == 1, "bn254 (-1)(-1) = 1");
        uint256 p = 0xffffffff00000001;
        (uint256 c0, uint256 c1, uint256 c2) = f.loopGl3(1, [uint256(0), 1, 0], [uint256(0), 0, 1]);
        require(c0 == 2 && c1 == 0 && c2 == 0, "x * x^2 = x^3 = 2");
        (c0, c1, c2) = f.loopGl3(1, [p - 1, 0, 0], [p - 1, 0, 0]);
        require(c0 == 1 && c1 == 0 && c2 == 0, "(-1)(-1) = 1");
        (c0, c1, c2) = f.loopGl3(1, [p - 1, p - 1, p - 1], [p - 1, p - 1, p - 1]);
        require(c0 == 5 && c1 == 4 && c2 == 3, "(1+x+x^2)^2 = 5 + 4x + 3x^2");
        require(f.loopGl1(1, p - 1, p - 1) == 1, "gl (-1)(-1) = 1");
    }

        function test_gas_empty() public view { f.loopEmpty(N, 7); }
    function test_gas_bn254() public view { f.loopBn254(N, 7, 11); }
    function test_gas_gl3() public view { f.loopGl3(N, [uint256(7), 8, 9], [uint256(11), 12, 13]); }
    function test_gas_gl1() public view { f.loopGl1(N, 7, 11); }
}
