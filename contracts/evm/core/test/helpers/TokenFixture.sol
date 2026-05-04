// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Currency} from "../../src/types/Currency.sol";
import {MockERC20} from "./MockERC20.sol";

contract TokenFixture {
    Currency internal currency0;
    Currency internal currency1;

    function initializeTokens() internal {
        MockERC20 tokenA = new MockERC20("TestA", "A", 18);
        MockERC20 tokenB = new MockERC20("TestB", "B", 18);

        tokenA.mint(address(this), 1000 ether);
        tokenB.mint(address(this), 1000 ether);

        (currency0, currency1) = address(tokenA) < address(tokenB)
            ? (Currency.wrap(address(tokenA)), Currency.wrap(address(tokenB)))
            : (Currency.wrap(address(tokenB)), Currency.wrap(address(tokenA)));
    }
}
