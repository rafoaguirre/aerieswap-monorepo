// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2024 PancakeSwap
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {VaultReserve} from "../../src/libraries/VaultReserve.sol";
import {Currency, CurrencyLibrary} from "../../src/types/Currency.sol";

contract VaultReserveTest is Test {
    function testSlotCorrectness() public pure {
        assertEq(uint256(keccak256("reserveType")) - 1, VaultReserve.RESERVE_TYPE_SLOT);
        assertEq(uint256(keccak256("reserveAmount")) - 1, VaultReserve.RESERVE_AMOUNT_SLOT);
    }

    function testFuzzGetSet(Currency currency, uint256 amount) public {
        (Currency currencyBefore, uint256 amountBefore) = VaultReserve.getVaultReserve();
        assertEq(Currency.unwrap(currencyBefore), Currency.unwrap(CurrencyLibrary.NATIVE));
        assertEq(amountBefore, 0);

        VaultReserve.setVaultReserve(currency, amount);
        (Currency currencyAfter, uint256 amountAfter) = VaultReserve.getVaultReserve();
        assertEq(Currency.unwrap(currencyAfter), Currency.unwrap(currency));
        assertEq(amountAfter, amount);
    }
}
