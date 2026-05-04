// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {IERC20Minimal} from "../interfaces/IERC20Minimal.sol";
import {CustomRevert} from "../libraries/CustomRevert.sol";

type Currency is address;

using {greaterThan as >, lessThan as <, greaterThanOrEqualTo as >=, equals as ==} for Currency global;
using CurrencyLibrary for Currency global;

function equals(Currency a, Currency b) pure returns (bool) {
    return Currency.unwrap(a) == Currency.unwrap(b);
}

function greaterThan(Currency a, Currency b) pure returns (bool) {
    return Currency.unwrap(a) > Currency.unwrap(b);
}

function lessThan(Currency a, Currency b) pure returns (bool) {
    return Currency.unwrap(a) < Currency.unwrap(b);
}

function greaterThanOrEqualTo(Currency a, Currency b) pure returns (bool) {
    return Currency.unwrap(a) >= Currency.unwrap(b);
}

/// @title CurrencyLibrary
/// @dev This library allows for transferring and holding native tokens and ERC20 tokens
library CurrencyLibrary {
    using CurrencyLibrary for Currency;

    /// @notice Additional context for ERC-7751 wrapped error when a native transfer fails
    error NativeTransferFailed();

    /// @notice Additional context for ERC-7751 wrapped error when an ERC20 transfer fails
    error ERC20TransferFailed();

    /// @notice A constant to represent the native currency
    Currency public constant NATIVE = Currency.wrap(address(0));

    function transfer(Currency currency, address to, uint256 amount) internal {
        bool success;

        if (currency.isNative()) {
            assembly ("memory-safe") {
                // Transfer the native token and revert if it fails
                success := call(gas(), to, amount, 0, 0, 0, 0)
            }

            // Revert with NativeTransferFailed, containing the bubbled-up error as an argument.
            if (!success) CustomRevert.bubbleUpAndRevertWith(to, bytes4(0), NativeTransferFailed.selector);
        } else {
            assembly ("memory-safe") {
                // Pointer to some free memory
                let fmp := mload(0x40)

                // We write abi-encoded calldata into memory, starting with the function selector
                mstore(fmp, 0xa9059cbb00000000000000000000000000000000000000000000000000000000)
                mstore(add(fmp, 4), and(to, 0xffffffffffffffffffffffffffffffffffffffff)) // recipient (20 bytes). Masked "to" argument
                mstore(add(fmp, 36), amount) // amount argument

                success := and(
                    // Success if return data is either empty or exactly 32 bytes with the value 1
                    or(and(eq(mload(0), 1), gt(returndatasize(), 31)), iszero(returndatasize())),
                    // 68 is used because calldata is 4 bytes for the selector plus 32 bytes each for recipient and amount.
                    // 0 and 32 are used to copy up to 32 bytes of return data, which is the maximum size of return data we expect from an ERC20 transfer (some tokens don't return any data, and some return a boolean)
                    // This call must be second inside the and() call or else returndatasize() will be zero during computation
                    call(gas(), currency, 0, fmp, 68, 0, 32)
                )

                // Clean the used memory
                mstore(fmp, 0)
                mstore(add(fmp, 0x20), 0)
                mstore(add(fmp, 0x40), 0)
            }

            // Revert with ERC20TransferFailed, containing the bubbled up error as an argument
            if (!success) {
                CustomRevert.bubbleUpAndRevertWith(
                    Currency.unwrap(currency), IERC20Minimal.transfer.selector, ERC20TransferFailed.selector
                );
            }
        }
    }

    function balanceOfSelf(Currency currency) internal view returns (uint256) {
        if (currency.isNative()) {
            return address(this).balance;
        }

        return IERC20Minimal(Currency.unwrap(currency)).balanceOf(address(this));
    }

    function balanceOf(Currency currency, address owner) internal view returns (uint256) {
        if (currency.isNative()) {
            return owner.balance;
        }

        return IERC20Minimal(Currency.unwrap(currency)).balanceOf(owner);
    }

    function isNative(Currency currency) internal pure returns (bool) {
        return Currency.unwrap(currency) == Currency.unwrap(NATIVE);
    }

    function toId(Currency currency) internal pure returns (uint256) {
        return uint160(Currency.unwrap(currency));
    }

    function fromId(uint256 id) internal pure returns (Currency) {
        // Currency IDs are address-sized; higher bits are intentionally discarded to recover the address value.
        // forge-lint: disable-next-line(unsafe-typecast)
        return Currency.wrap(address(uint160(id)));
    }
}
