// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2024 PancakeSwap
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Vault} from "../../src/Vault.sol";
import {IVault} from "../../src/interfaces/IVault.sol";
import {Currency, CurrencyLibrary} from "../../src/types/Currency.sol";
import {TokenFixture} from "../helpers/TokenFixture.sol";
import {NativeERC20} from "../helpers/NativeERC20.sol";

contract VaultSyncTest is Test, TokenFixture {
    Vault public vault;

    function setUp() public {
        initializeTokens();
        vault = new Vault();
    }

    function testSyncBalanceIsZero() public {
        vault.lock(abi.encodeCall(VaultSyncTest._syncBalanceIsZero, ()));
    }

    function _syncBalanceIsZero() external {
        vault.sync(currency0);

        (Currency currency, uint256 amount) = vault.getVaultReserve();
        assertEq(Currency.unwrap(currency), Currency.unwrap(currency0));
        assertEq(amount, 0);
    }

    function testSyncBalanceIsNonZero() public {
        vault.lock(abi.encodeCall(VaultSyncTest._syncBalanceIsNonZero, ()));
    }

    function _syncBalanceIsNonZero() external {
        currency0.transfer(address(vault), 10 ether);
        vault.sync(currency0);

        (Currency currency, uint256 amount) = vault.getVaultReserve();
        assertEq(Currency.unwrap(currency), Currency.unwrap(currency0));
        assertEq(amount, 10 ether);
    }

    function testSettleStartWithZeroBalance() public {
        vault.lock(abi.encodeCall(VaultSyncTest._settleStartWithZeroBalance, ()));
    }

    function _settleStartWithZeroBalance() external {
        vault.sync(currency0);
        currency0.transfer(address(vault), 10 ether);
        vault.settle();

        (Currency currency, uint256 amount) = vault.getVaultReserve();
        assertEq(Currency.unwrap(currency), Currency.unwrap(CurrencyLibrary.NATIVE));
        assertEq(amount, 0);

        vault.mint(address(this), currency0, 10 ether);
        assertEq(vault.balanceOf(address(this), currency0), 10 ether);
    }

    function testSettleForStartWithZeroBalance() public {
        vault.lock(abi.encodeCall(VaultSyncTest._settleForStartWithZeroBalance, ()));
    }

    function _settleForStartWithZeroBalance() external {
        vault.sync(currency0);
        currency0.transfer(address(vault), 10 ether);
        vault.settleFor(address(this));
        vault.mint(address(this), currency0, 10 ether);

        assertEq(vault.balanceOf(address(this), currency0), 10 ether);
    }

    function testSyncCanBeCalledWithoutLock() public {
        vault.sync(currency0);
    }

    function testSettleNativeTokenWithFund() public {
        vault.lock(abi.encodeCall(VaultSyncTest._settleNativeTokenWithFund, ()));
    }

    function _settleNativeTokenWithFund() external {
        vault.settle{value: 1 ether}();
        assertEq(vault.currencyDelta(address(this), CurrencyLibrary.NATIVE), 1 ether);

        vault.take(CurrencyLibrary.NATIVE, makeAddr("receiver"), 1 ether);
    }

    function testSettleForNativeTokenWithFund() public {
        vault.lock(abi.encodeCall(VaultSyncTest._settleForNativeTokenWithFund, ()));
    }

    function _settleForNativeTokenWithFund() external {
        vault.settleFor{value: 1 ether}(address(this));
        assertEq(vault.currencyDelta(address(this), CurrencyLibrary.NATIVE), 1 ether);

        vault.take(CurrencyLibrary.NATIVE, makeAddr("receiver"), 1 ether);
    }

    function testSettleERC20TokenWithValueReverts() public {
        vault.lock(abi.encodeCall(VaultSyncTest._settleERC20TokenWithValueReverts, ()));
    }

    function _settleERC20TokenWithValueReverts() external {
        vault.sync(currency0);
        vm.expectRevert(IVault.SettleNonNativeCurrencyWithValue.selector);
        vault.settle{value: 1 ether}();
    }

    function testSettleTransferBeforeSyncOnlyCreditsDeltaAfterSync() public {
        vault.lock(abi.encodeCall(VaultSyncTest._settleTransferBeforeSyncOnlyCreditsDeltaAfterSync, ()));
    }

    function _settleTransferBeforeSyncOnlyCreditsDeltaAfterSync() external {
        currency0.transfer(address(vault), 10 ether);
        vault.sync(currency0);
        currency0.transfer(address(vault), 10 ether);

        vault.settle();
        assertEq(vault.currencyDelta(address(this), currency0), 10 ether);

        vault.mint(address(this), currency0, 10 ether);
        assertEq(currency0.balanceOf(address(vault)), 20 ether);
        assertEq(vault.balanceOf(address(this), currency0), 10 ether);
    }

    function testSettleNativeERC20() public {
        vault.lock(abi.encodeCall(VaultSyncTest._settleNativeERC20, ()));
    }

    function _settleNativeERC20() external {
        Currency currency = Currency.wrap(address(new NativeERC20()));
        vault.sync(currency);

        vm.expectRevert(IVault.SettleNonNativeCurrencyWithValue.selector);
        vault.settle{value: 1 ether}();

        currency.transfer(address(vault), 1 ether);
        vault.settle();

        vault.settle{value: 1 ether}();

        vault.mint(address(this), currency, 1 ether);
        vault.mint(address(this), CurrencyLibrary.NATIVE, 1 ether);

        assertEq(address(vault).balance, 2 ether);
        assertEq(currency.balanceOf(address(vault)), 2 ether);
    }

    function lockAcquired(bytes calldata data) external returns (bytes memory result) {
        (bool success, bytes memory returnData) = address(this).call(data);
        if (!success) {
            assembly ("memory-safe") {
                revert(add(returnData, 0x20), mload(returnData))
            }
        }
        return returnData;
    }
}
