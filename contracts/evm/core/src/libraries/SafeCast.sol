// SPDX-License-Identifier: MIT
// Modified from OpenZeppelin Contracts (utils/math/SafeCast.sol)
pragma solidity ^0.8.20;

/// @title Safe casting methods
/// @notice Contains methods for safely casting between integer types.
library SafeCast {
    error SafeCastOverflowedUintDowncast(uint8 bits, uint256 value);
    error SafeCastOverflowedIntToUint(int256 value);
    error SafeCastOverflowedIntDowncast(uint8 bits, int256 value);
    error SafeCastOverflowedUintToInt(uint256 value);

    function toUint160(uint256 value) internal pure returns (uint160) {
        if (value > type(uint160).max) {
            revert SafeCastOverflowedUintDowncast(160, value);
        }
        // The range check above guarantees the value fits in 160 bits.
        // forge-lint: disable-next-line(unsafe-typecast)
        return uint160(value);
    }

    function toInt128(int256 value) internal pure returns (int128 downcasted) {
        // The equality check below verifies the downcast preserved the value.
        // forge-lint: disable-next-line(unsafe-typecast)
        downcasted = int128(value);
        if (downcasted != value) {
            revert SafeCastOverflowedIntDowncast(128, value);
        }
    }

    function toInt256(uint256 value) internal pure returns (int256) {
        if (value > uint256(type(int256).max)) {
            revert SafeCastOverflowedUintToInt(value);
        }
        // The range check above guarantees the value fits in int256.
        // forge-lint: disable-next-line(unsafe-typecast)
        return int256(value);
    }

    function toUint256(int256 value) internal pure returns (uint256) {
        if (value < 0) {
            revert SafeCastOverflowedIntToUint(value);
        }
        // The sign check above guarantees the value is non-negative.
        // forge-lint: disable-next-line(unsafe-typecast)
        return uint256(value);
    }

    function toInt128(uint256 value) internal pure returns (int128) {
        if (value > uint256(uint128(type(int128).max))) {
            revert SafeCastOverflowedUintToInt(value);
        }
        // The range check above guarantees the value fits in int128.
        // forge-lint: disable-next-line(unsafe-typecast)
        return int128(int256(value));
    }
}
