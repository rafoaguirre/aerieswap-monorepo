// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (c) 2026 AerieSwap

pragma solidity ^0.8.0;

import {Currency} from "./types/Currency.sol";
import {IVaultToken} from "./interfaces/IVaultToken.sol";

/// @dev This contract is a modified version of the ERC6909 implementation:
/// Events defined in IVaultToken interface
/// id is replaced by currency in events and function parameters
/// @author Solmate (https://github.com/transmissions11/solmate/blob/main/src/tokens/ERC6909.sol)

/// @notice Users are allowed to store their surplus tokens, and they will be able to withdraw them or use them
/// to settle future transactions. VaultToken keeps track surplus tokens for users and allows them to approve others to spend their tokens
abstract contract VaultToken is IVaultToken {
    mapping(address => mapping(address => bool)) public isOperator;
    mapping(address => mapping(Currency currency => uint256 balance)) public balanceOf;
    mapping(address => mapping(address => mapping(Currency currency => uint256 balance))) public allowance;

    function transfer(address receiver, Currency currency, uint256 amount) public virtual returns (bool) {
        if (receiver == address(0)) revert InvalidReceiver(receiver);

        balanceOf[msg.sender][currency] -= amount;
        balanceOf[receiver][currency] += amount;

        emit Transfer(msg.sender, msg.sender, receiver, currency, amount);

        return true;
    }

    function transferFrom(address sender, address receiver, Currency currency, uint256 amount)
        public
        virtual
        returns (bool)
    {
        if (receiver == address(0)) revert InvalidReceiver(receiver);

        if (msg.sender != sender && !isOperator[sender][msg.sender]) {
            uint256 allowed = allowance[sender][msg.sender][currency];

            if (allowed != type(uint256).max) allowance[sender][msg.sender][currency] -= amount;
        }

        balanceOf[sender][currency] -= amount;
        balanceOf[receiver][currency] += amount;

        emit Transfer(msg.sender, sender, receiver, currency, amount);

        return true;
    }

    function approve(address spender, Currency currency, uint256 amount) public virtual returns (bool) {
        allowance[msg.sender][spender][currency] = amount;

        emit Approval(msg.sender, spender, currency, amount);

        return true;
    }

    function setOperator(address operator, bool approved) public virtual returns (bool) {
        isOperator[msg.sender][operator] = approved;

        emit OperatorSet(msg.sender, operator, approved);

        return true;
    }

    function supportsInterface(bytes4 interfaceId) public view virtual returns (bool) {
        return interfaceId == 0x01ffc9a7 // ERC165 interface ID
            || interfaceId == 0x0f632fb3; // ERC6909 interface ID
    }

    function _mint(address receiver, Currency currency, uint256 amount) internal virtual {
        if (receiver == address(0)) revert InvalidReceiver(receiver);

        balanceOf[receiver][currency] += amount;

        emit Transfer(msg.sender, address(0), receiver, currency, amount);
    }

    function _burn(address sender, Currency currency, uint256 amount) internal virtual {
        balanceOf[sender][currency] -= amount;

        emit Transfer(msg.sender, sender, address(0), currency, amount);
    }

    function _burnFrom(address from, Currency currency, uint256 amount) internal virtual {
        if (msg.sender != from && !isOperator[from][msg.sender]) {
            uint256 allowed = allowance[from][msg.sender][currency];
            if (allowed != type(uint256).max) allowance[from][msg.sender][currency] -= amount;
        }

        _burn(from, currency, amount);
    }
}
