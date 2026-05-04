// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2024 PancakeSwap
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {BalanceDelta, toBalanceDelta} from "../../src/types/BalanceDelta.sol";

contract BalanceDeltaHarness {
    function add(BalanceDelta a, BalanceDelta b) external pure returns (BalanceDelta) {
        return a + b;
    }

    function sub(BalanceDelta a, BalanceDelta b) external pure returns (BalanceDelta) {
        return a - b;
    }
}

contract BalanceDeltaTest is Test {
    BalanceDeltaHarness private balanceDeltaHarness;

    function setUp() public {
        balanceDeltaHarness = new BalanceDeltaHarness();
    }

    function testToBalanceDelta() public pure {
        BalanceDelta balanceDelta = toBalanceDelta(0, 0);
        assertEq(balanceDelta.amount0(), 0);
        assertEq(balanceDelta.amount1(), 0);

        balanceDelta = toBalanceDelta(type(int128).max, type(int128).min);
        assertEq(balanceDelta.amount0(), type(int128).max);
        assertEq(balanceDelta.amount1(), type(int128).min);
    }

    function testFuzzAmount0Amount1(int128 amount0, int128 amount1) public pure {
        BalanceDelta balanceDelta = toBalanceDelta(amount0, amount1);
        assertEq(balanceDelta.amount0(), amount0);
        assertEq(balanceDelta.amount1(), amount1);
    }

    function testAdd() public view {
        BalanceDelta balanceDelta = balanceDeltaHarness.add(toBalanceDelta(-1000, 1000), toBalanceDelta(1000, -1000));
        assertEq(balanceDelta.amount0(), 0);
        assertEq(balanceDelta.amount1(), 0);
    }

    function testAddRevertsOnOverflow() public {
        vm.expectRevert();
        balanceDeltaHarness.add(toBalanceDelta(type(int128).max, 0), toBalanceDelta(1, 0));

        vm.expectRevert();
        balanceDeltaHarness.add(toBalanceDelta(0, type(int128).max), toBalanceDelta(0, 1));
    }

    function testSub() public view {
        BalanceDelta balanceDelta = balanceDeltaHarness.sub(toBalanceDelta(-1000, 1000), toBalanceDelta(1000, -1000));
        assertEq(balanceDelta.amount0(), -2000);
        assertEq(balanceDelta.amount1(), 2000);
    }

    function testSubRevertsOnUnderflow() public {
        vm.expectRevert();
        balanceDeltaHarness.sub(toBalanceDelta(type(int128).min, 0), toBalanceDelta(1, 0));

        vm.expectRevert();
        balanceDeltaHarness.sub(toBalanceDelta(0, type(int128).min), toBalanceDelta(0, 1));
    }

    function testFuzzEq(int128 a, int128 b, int128 c, int128 d) public pure {
        bool isEqual = toBalanceDelta(a, b) == toBalanceDelta(c, d);
        assertEq(isEqual, a == c && b == d);
    }

    function testFuzzNeq(int128 a, int128 b, int128 c, int128 d) public pure {
        bool isNotEqual = toBalanceDelta(a, b) != toBalanceDelta(c, d);
        assertEq(isNotEqual, a != c || b != d);
    }
}
