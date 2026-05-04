// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/// @notice Interface for hook contracts that declare which vault callbacks they support.
interface IHooks {
    /// @notice Returns a bitmap describing the callbacks registered by the hook.
    function getHooksRegistrationBitmap() external view returns (uint16);
}
