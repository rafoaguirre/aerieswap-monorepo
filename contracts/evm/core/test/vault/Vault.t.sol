// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2024 PancakeSwap
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Pausable} from "@openzeppelin/contracts/utils/Pausable.sol";
import {Vault} from "../../src/Vault.sol";
import {IVault} from "../../src/interfaces/IVault.sol";
import {Currency} from "../../src/types/Currency.sol";
import {BalanceDelta, toBalanceDelta} from "../../src/types/BalanceDelta.sol";
import {TokenFixture} from "../helpers/TokenFixture.sol";

contract VaultTest is Test, TokenFixture {
    error CallbackFailed();

    Vault public vault;

    function setUp() public {
        initializeTokens();
        vault = new Vault();
    }

    function testRegisterApp() public {
        address app = address(0xBEEF);

        vm.expectEmit(true, true, true, true);
        emit IVault.AppRegistered(app);

        vault.registerApp(app);
        assertTrue(vault.isAppRegistered(app));
    }

    function testSetAppRegisteredCanDisableApp() public {
        address app = address(0xBEEF);

        vm.expectEmit(true, true, true, true);
        emit IVault.AppRegistrationSet(app, true);

        vault.setAppRegistered(app, true);
        assertTrue(vault.isAppRegistered(app));

        vm.expectEmit(true, true, true, true);
        emit IVault.AppRegistrationSet(app, false);

        vault.setAppRegistered(app, false);
        assertFalse(vault.isAppRegistered(app));
    }

    function testDisabledAppCannotAccount() public {
        vault.setAppRegistered(address(this), true);
        vault.setAppRegistered(address(this), false);

        vm.expectRevert(IVault.AppUnregistered.selector);
        vault.lock(abi.encodeCall(VaultTest._accountAppBalanceDelta, ()));
    }

    function testSetAppRegisteredRevertsForZeroAddress() public {
        vm.expectRevert(IVault.AppAddressZero.selector);
        vault.setAppRegistered(address(0), true);
    }

    function testRegisterAppOnlyOwner() public {
        vm.expectRevert();
        vm.prank(address(0xBEEF));
        vault.registerApp(address(0xCAFE));
    }

    function testAccountAppBalanceDeltaRevertsWhenUnlocked() public {
        vm.expectRevert(IVault.NoLocker.selector);
        vault.accountAppBalanceDelta(currency0, currency1, toBalanceDelta(1, 0), address(this));
    }

    function testAccountAppBalanceDeltaRevertsForUnregisteredApp() public {
        vm.expectRevert(IVault.AppUnregistered.selector);
        vault.lock(abi.encodeCall(VaultTest._accountAppBalanceDelta, ()));
    }

    function testAccountAppBalanceDeltaFromRegisteredApp() public {
        vault.registerApp(address(this));

        vault.lock(abi.encodeCall(VaultTest._accountAppBalanceDeltaAndSettle, ()));

        assertEq(vault.reservesOfApp(address(this), currency0), 1 ether);
        assertEq(vault.reservesOfApp(address(this), currency1), 0);
    }

    function testLockRevertsOnNestedLock() public {
        vm.expectRevert(abi.encodeWithSelector(IVault.LockerAlreadySet.selector, address(this)));
        vault.lock(abi.encodeCall(VaultTest._nestedLock, ()));

        assertEq(vault.getLocker(), address(0));
    }

    function testLockerClearsAfterCallbackRevert() public {
        vm.expectRevert(CallbackFailed.selector);
        vault.lock(abi.encodeCall(VaultTest._revertInCallback, ()));

        assertEq(vault.getLocker(), address(0));
    }

    function testLockRevertsWhenCallbackLeavesUnsettledDelta() public {
        vault.registerApp(address(this));

        vm.expectRevert(IVault.CurrencyNotSettled.selector);
        vault.lock(abi.encodeCall(VaultTest._accountAppBalanceDelta, ()));

        assertEq(vault.getLocker(), address(0));
        assertEq(vault.reservesOfApp(address(this), currency0), 0);
    }

    function testPauseOnlyOwner() public {
        vm.expectRevert();
        vm.prank(address(0xBEEF));
        vault.pause();
    }

    function testPauseBlocksAppAccounting() public {
        vault.registerApp(address(this));
        vault.pause();

        vm.expectRevert(Pausable.EnforcedPause.selector);
        vault.lock(abi.encodeCall(VaultTest._accountAppBalanceDeltaAndSettle, ()));
    }

    function testPauseBlocksNewSurplusMinting() public {
        vault.pause();

        vm.expectRevert(Pausable.EnforcedPause.selector);
        vault.lock(abi.encodeCall(VaultTest._mintCurrency0, ()));
    }

    function testPauseBlocksCollectFee() public {
        vault.registerApp(address(this));
        vault.lock(abi.encodeCall(VaultTest._accountAppBalanceDeltaAndSettle, ()));
        vault.pause();

        vm.expectRevert(Pausable.EnforcedPause.selector);
        vault.collectFee(currency0, 1 ether, address(this));
    }

    function testPauseStillAllowsBurnAndTakeForExistingSurplus() public {
        vault.lock(abi.encodeCall(VaultTest._settleAndMintCurrency0, ()));
        assertEq(vault.balanceOf(address(this), currency0), 1 ether);

        vault.pause();
        vault.lock(abi.encodeCall(VaultTest._burnAndTakeCurrency0, ()));

        assertEq(vault.balanceOf(address(this), currency0), 0);
    }

    function _nestedLock() external {
        vault.lock("");
    }

    function _revertInCallback() external pure {
        revert CallbackFailed();
    }

    function _accountAppBalanceDelta() external {
        vault.accountAppBalanceDelta(currency0, currency1, toBalanceDelta(-1 ether, 0), address(this));
    }

    function _accountAppBalanceDeltaAndSettle() external {
        vault.accountAppBalanceDelta(currency0, currency1, toBalanceDelta(-1 ether, 0), address(this));
        vault.sync(currency0);
        currency0.transfer(address(vault), 1 ether);
        vault.settle();
    }

    function _settleAndMintCurrency0() external {
        vault.sync(currency0);
        currency0.transfer(address(vault), 1 ether);
        vault.settle();
        vault.mint(address(this), currency0, 1 ether);
    }

    function _mintCurrency0() external {
        vault.mint(address(this), currency0, 1 ether);
    }

    function _burnAndTakeCurrency0() external {
        vault.burn(address(this), currency0, 1 ether);
        vault.take(currency0, address(this), 1 ether);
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
