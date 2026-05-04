// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2024 PancakeSwap
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {SettlementGuard} from "../../src/libraries/SettlementGuard.sol";
import {IVault} from "../../src/interfaces/IVault.sol";
import {Currency} from "../../src/types/Currency.sol";

contract SettlementGuardHarness {
    function setLocker(address newLocker) external {
        SettlementGuard.setLocker(newLocker);
    }

    function getLocker() external view returns (address) {
        return SettlementGuard.getLocker();
    }

    function getUnsettledDeltasCount() external view returns (uint256) {
        return SettlementGuard.getUnsettledDeltasCount();
    }

    function accountDelta(address settler, Currency currency, int256 newlyAddedDelta) external {
        SettlementGuard.accountDelta(settler, currency, newlyAddedDelta);
    }

    function getCurrencyDelta(address settler, Currency currency) external view returns (int256) {
        return SettlementGuard.getCurrencyDelta(settler, currency);
    }
}

contract SettlementGuardTest is Test {
    SettlementGuardHarness private settlementGuard;

    function setUp() public {
        settlementGuard = new SettlementGuardHarness();
    }

    function testSetLocker(address newLocker, address anotherNewLocker) public {
        vm.assume(newLocker != address(0));
        vm.assume(anotherNewLocker != address(0));
        vm.assume(newLocker != anotherNewLocker);

        assertEq(settlementGuard.getLocker(), address(0));

        settlementGuard.setLocker(newLocker);
        assertEq(settlementGuard.getLocker(), newLocker);

        vm.expectRevert(abi.encodeWithSelector(IVault.LockerAlreadySet.selector, newLocker));
        settlementGuard.setLocker(anotherNewLocker);

        settlementGuard.setLocker(address(0));
        settlementGuard.setLocker(anotherNewLocker);
        assertEq(settlementGuard.getLocker(), anotherNewLocker);
    }

    function testAccountDelta(address settler, Currency currency, int256 addedDelta, int256 anotherAddedDelta) public {
        assertEq(settlementGuard.getUnsettledDeltasCount(), 0);
        assertEq(settlementGuard.getCurrencyDelta(settler, currency), 0);

        settlementGuard.accountDelta(settler, currency, addedDelta);
        assertEq(settlementGuard.getUnsettledDeltasCount(), addedDelta == 0 ? 0 : 1);
        assertEq(settlementGuard.getCurrencyDelta(settler, currency), addedDelta);

        bool expectRevert = (addedDelta > 0 && type(int256).max - addedDelta < anotherAddedDelta)
            || (addedDelta < 0 && type(int256).min - addedDelta > anotherAddedDelta);

        if (expectRevert) vm.expectRevert();

        settlementGuard.accountDelta(settler, currency, anotherAddedDelta);

        if (!expectRevert) {
            int256 nextDelta = addedDelta + anotherAddedDelta;
            assertEq(settlementGuard.getUnsettledDeltasCount(), nextDelta == 0 ? 0 : 1);
            assertEq(settlementGuard.getCurrencyDelta(settler, currency), nextDelta);
        }
    }
}
