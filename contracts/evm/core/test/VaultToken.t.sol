// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2024 PancakeSwap
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {VaultToken} from "../src/VaultToken.sol";
import {IVaultToken} from "../src/interfaces/IVaultToken.sol";
import {Currency} from "../src/types/Currency.sol";

contract MockVaultToken is VaultToken {
    function mint(address receiver, Currency currency, uint256 amount) external {
        _mint(receiver, currency, amount);
    }

    function burn(address sender, Currency currency, uint256 amount) external {
        _burn(sender, currency, amount);
    }
}

contract VaultTokenTest is Test {
    MockVaultToken token;

    function _toCurrency(uint256 id) internal pure returns (Currency) {
        // Test currency IDs intentionally mirror address-sized vault token IDs.
        // forge-lint: disable-next-line(unsafe-typecast)
        return Currency.wrap(address(uint160(id)));
    }

    function setUp() public {
        token = new MockVaultToken();
    }

    function testSupportsInterface() public view {
        assertTrue(token.supportsInterface(0x01ffc9a7));
        assertTrue(token.supportsInterface(0x0f632fb3));
        assertFalse(token.supportsInterface(0xffffffff));
    }

    function testMint() public {
        token.mint(address(0xBEEF), _toCurrency(1337), 100);
        assertEq(token.balanceOf(address(0xBEEF), _toCurrency(1337)), 100);
    }

    function testMintRevertsForZeroReceiver() public {
        vm.expectRevert(abi.encodeWithSelector(IVaultToken.InvalidReceiver.selector, address(0)));
        token.mint(address(0), _toCurrency(1337), 100);
    }

    function testBurn() public {
        token.mint(address(0xBEEF), _toCurrency(1337), 100);
        token.burn(address(0xBEEF), _toCurrency(1337), 70);
        assertEq(token.balanceOf(address(0xBEEF), _toCurrency(1337)), 30);
    }

    function testSetOperator() public {
        token.setOperator(address(0xBEEF), true);
        assertTrue(token.isOperator(address(this), address(0xBEEF)));
    }

    function testApprove() public {
        token.approve(address(0xBEEF), _toCurrency(1337), 100);
        assertEq(token.allowance(address(this), address(0xBEEF), _toCurrency(1337)), 100);
    }

    function testTransfer() public {
        address sender = address(0xABCD);

        token.mint(sender, _toCurrency(1337), 100);

        vm.prank(sender);
        token.transfer(address(0xBEEF), _toCurrency(1337), 70);

        assertEq(token.balanceOf(sender, _toCurrency(1337)), 30);
        assertEq(token.balanceOf(address(0xBEEF), _toCurrency(1337)), 70);
    }

    function testTransferRevertsForZeroReceiver() public {
        address sender = address(0xABCD);
        token.mint(sender, _toCurrency(1337), 100);

        vm.expectRevert(abi.encodeWithSelector(IVaultToken.InvalidReceiver.selector, address(0)));
        vm.prank(sender);
        token.transfer(address(0), _toCurrency(1337), 70);
    }

    function testTransferFromWithApproval() public {
        address sender = address(0xABCD);
        address receiver = address(0xBEEF);

        token.mint(sender, _toCurrency(1337), 100);

        vm.prank(sender);
        token.approve(address(this), _toCurrency(1337), 100);

        token.transferFrom(sender, receiver, _toCurrency(1337), 70);

        assertEq(token.allowance(sender, address(this), _toCurrency(1337)), 30);
        assertEq(token.balanceOf(sender, _toCurrency(1337)), 30);
        assertEq(token.balanceOf(receiver, _toCurrency(1337)), 70);
    }

    function testTransferFromWithInfiniteApproval() public {
        address sender = address(0xABCD);
        address receiver = address(0xBEEF);

        token.mint(sender, _toCurrency(1337), 100);

        vm.prank(sender);
        token.approve(address(this), _toCurrency(1337), type(uint256).max);

        token.transferFrom(sender, receiver, _toCurrency(1337), 70);

        assertEq(token.allowance(sender, address(this), _toCurrency(1337)), type(uint256).max);
        assertEq(token.balanceOf(sender, _toCurrency(1337)), 30);
        assertEq(token.balanceOf(receiver, _toCurrency(1337)), 70);
    }

    function testTransferFromAsOperator() public {
        address sender = address(0xABCD);
        address receiver = address(0xBEEF);

        token.mint(sender, _toCurrency(1337), 100);

        vm.prank(sender);
        token.setOperator(address(this), true);

        token.transferFrom(sender, receiver, _toCurrency(1337), 70);

        assertEq(token.balanceOf(sender, _toCurrency(1337)), 30);
        assertEq(token.balanceOf(receiver, _toCurrency(1337)), 70);
    }

    function testTransferFromRevertsWhenNotAuthorized() public {
        address sender = address(0xABCD);
        address receiver = address(0xBEEF);

        token.mint(sender, _toCurrency(1337), 100);

        vm.expectRevert();
        token.transferFrom(sender, receiver, _toCurrency(1337), 100);
    }

    function testFuzzMint(address receiver, Currency currency, uint256 amount) public {
        vm.assume(receiver != address(0));

        token.mint(receiver, currency, amount);
        assertEq(token.balanceOf(receiver, currency), amount);
    }

    function testFuzzTransfer(
        address sender,
        address receiver,
        Currency currency,
        uint256 mintAmount,
        uint256 transferAmount
    ) public {
        vm.assume(sender != address(0));
        vm.assume(receiver != address(0));
        transferAmount = bound(transferAmount, 0, mintAmount);

        token.mint(sender, currency, mintAmount);

        vm.prank(sender);
        token.transfer(receiver, currency, transferAmount);

        if (sender == receiver) {
            assertEq(token.balanceOf(sender, currency), mintAmount);
        } else {
            assertEq(token.balanceOf(sender, currency), mintAmount - transferAmount);
            assertEq(token.balanceOf(receiver, currency), transferAmount);
        }
    }
}
