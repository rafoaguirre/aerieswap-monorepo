// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {SafeCast} from "../../src/libraries/SafeCast.sol";

contract SafeCastHarness {
    function toUint160(uint256 value) external pure returns (uint160) {
        return SafeCast.toUint160(value);
    }

    function toInt128(int256 value) external pure returns (int128) {
        return SafeCast.toInt128(value);
    }

    function toInt256(uint256 value) external pure returns (int256) {
        return SafeCast.toInt256(value);
    }

    function toUint256(int256 value) external pure returns (uint256) {
        return SafeCast.toUint256(value);
    }

    function toInt128(uint256 value) external pure returns (int128) {
        return SafeCast.toInt128(value);
    }
}

contract SafeCastTest is Test {
    SafeCastHarness private safeCast;

    function setUp() public {
        safeCast = new SafeCastHarness();
    }

    function testToUint160(uint256 value) public {
        if (value <= type(uint160).max) {
            assertEq(uint256(safeCast.toUint160(value)), value);
        } else {
            vm.expectRevert(abi.encodeWithSelector(SafeCast.SafeCastOverflowedUintDowncast.selector, 160, value));
            safeCast.toUint160(value);
        }
    }

    function testToInt128(int256 value) public {
        if (value <= type(int128).max && value >= type(int128).min) {
            assertEq(int256(safeCast.toInt128(value)), value);
        } else {
            vm.expectRevert(abi.encodeWithSelector(SafeCast.SafeCastOverflowedIntDowncast.selector, 128, value));
            safeCast.toInt128(value);
        }
    }

    function testToInt256(uint256 value) public {
        if (value <= uint256(type(int256).max)) {
            assertEq(uint256(safeCast.toInt256(value)), value);
        } else {
            vm.expectRevert(abi.encodeWithSelector(SafeCast.SafeCastOverflowedUintToInt.selector, value));
            safeCast.toInt256(value);
        }
    }

    function testToUint256(int256 value) public {
        if (value >= 0) {
            assertEq(int256(safeCast.toUint256(value)), value);
        } else {
            vm.expectRevert(abi.encodeWithSelector(SafeCast.SafeCastOverflowedIntToUint.selector, value));
            safeCast.toUint256(value);
        }
    }

    function testToInt128FromUint256(uint256 value) public {
        if (value <= uint256(uint128(type(int128).max))) {
            assertEq(uint256(uint128(safeCast.toInt128(value))), value);
        } else {
            vm.expectRevert(abi.encodeWithSelector(SafeCast.SafeCastOverflowedUintToInt.selector, value));
            safeCast.toInt128(value);
        }
    }
}
