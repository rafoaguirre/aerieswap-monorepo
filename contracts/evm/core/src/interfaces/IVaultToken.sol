// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Currency} from "../types/Currency.sol";

interface IVaultToken {
    /// @notice Thrown when tokens are transferred or minted to the zero address.
    error InvalidReceiver(address receiver);

    event OperatorSet(address indexed owner, address indexed operator, bool approved);

    event Approval(address indexed owner, address indexed spender, Currency indexed currency, uint256 amount);

    event Transfer(address caller, address indexed from, address indexed to, Currency indexed currency, uint256 amount);

    /// @notice Returns whether an operator is approved to manage all of the assets of an owner.
    /// @param owner The address of the token owner.
    /// @param operator The address of the operator.
    /// @return bool Whether the operator is approved to manage all of the assets of the owner.
    function isOperator(address owner, address operator) external view returns (bool);

    /// @notice Returns the owner's surplus token balance in the vault.
    /// @param owner The address to query.
    /// @param currency The currency to query.
    /// @return balance The owner's balance for the specified currency.
    function balanceOf(address owner, Currency currency) external view returns (uint256 balance);

    /// @notice Returns the amount that an owner has authorized a spender to use.
    /// @param owner The address that owns the tokens.
    /// @param spender The address allowed to spend the tokens.
    /// @param currency The currency the spender is allowed to spend.
    /// @return amount The amount the spender is allowed to transfer.
    function allowance(address owner, address spender, Currency currency) external view returns (uint256 amount);

    /// @notice Sets or unsets an operator for msg.sender.
    /// @param operator The address to set or unset as an operator.
    /// @param approved Whether the operator is approved or not.
    /// @return bool Whether the operator was successfully set or unset.
    function setOperator(address operator, bool approved) external returns (bool);

    /// @notice Approves a spender to use msg.sender's tokens.
    /// @param spender The address msg.sender is approving to spend tokens.
    /// @param currency The currency the spender is allowed to spend.
    /// @param amount The amount the spender is allowed to spend.
    /// @return bool Whether the approval succeeded.
    function approve(address spender, Currency currency, uint256 amount) external returns (bool);

    /// @notice Transfers msg.sender's tokens to another address.
    /// @param to The address to transfer tokens to.
    /// @param currency The currency to transfer.
    /// @param amount The amount to transfer.
    /// @return bool Whether the transfer succeeded.
    function transfer(address to, Currency currency, uint256 amount) external returns (bool);

    /// @notice Transfers tokens from one address to another using an allowance.
    /// @param from The address to transfer tokens from.
    /// @param to The address to transfer tokens to.
    /// @param currency The currency to transfer.
    /// @param amount The amount to transfer.
    /// @return bool Whether the transfer succeeded.
    function transferFrom(address from, address to, Currency currency, uint256 amount) external returns (bool);
}
