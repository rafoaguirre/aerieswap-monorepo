//SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/// @title Minimal ERC20 interface for AerieSwap
/// @notice Contains a subset of the full ERC20 interface that is used other V3 contracts
interface IERC20Minimal {
    /// @notice Returns the balance of a token
    /// @param account The address of the account to query
    /// @return The balance (number of tokens in wei) of the account
    function balanceOf(address account) external view returns (uint256);

    /// @notice Transfers tokens from the caller to a recipient
    /// @param recipient The address of the recipient
    /// @param amount The amount of tokens to transfer (in wei)
    /// @return A boolean value indicating whether the operation succeeded
    function transfer(address recipient, uint256 amount) external returns (bool);

    /// @notice Returns the remaining number of tokens that a spender is allowed to transfer on behalf of an owner
    /// @param owner The address of the token owner
    /// @param spender The address of the spender
    /// @return The remaining allowance (in wei) that the spender is allowed to transfer on behalf of the owner
    function allowance(address owner, address spender) external view returns (uint256);

    /// @notice Approves a spender to transfer tokens on behalf of the caller
    /// @param spender The address of the spender
    /// @param amount The amount of tokens the spender is allowed to transfer (in wei)
    /// @return A boolean value indicating whether the operation succeeded
    function approve(address spender, uint256 amount) external returns (bool);

    /// @notice Transfers tokens from a sender to a recipient using an allowance
    /// @param sender The address of the sender
    /// @param recipient The address of the recipient
    /// @param amount The amount of tokens to transfer (in wei)
    /// @return A boolean value indicating whether the operation succeeded
    function transferFrom(address sender, address recipient, uint256 amount) external returns (bool);

    /// @notice Emitted when tokens are transferred, including zero value transfers, from either `#transfer` or `#transferFrom`. Note that `value` may be zero.
    /// @param from The address of the sender of tokens
    /// @param to The address of the recipient of tokens
    /// @param value The amount of tokens transferred (in wei)
    event Transfer(address indexed from, address indexed to, uint256 value);

    /// @notice Emitted when the allowance of a spender for an owner is set by a call to approve. value is the new allowance.
    /// @param owner The address of the token owner
    /// @param spender The address of the spender
    /// @param value The new allowance (in wei) that the spender is allowed to transfer on behalf of the owner
    event Approval(address indexed owner, address indexed spender, uint256 value);
}
