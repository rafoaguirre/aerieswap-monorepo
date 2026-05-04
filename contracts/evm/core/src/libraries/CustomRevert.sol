// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/// @title Library for reverting with custom errors
/// @notice Contains functions for reverting with custom errors with different argument types
/// @dev The functions may tamper with the free memory pointer,  but the context of the revert will be lost anyway, so this is not an issue
library CustomRevert {
    uint256 internal constant MAX_REVERT_REASON_SIZE = 4096;

    /// @dev ERC-7751 error for wrapping bubbled up reverts
    error WrappedError(address target, bytes4 selector, bytes reason, bytes details);

    /// @notice bubble up a revert from a call to a target contract, wrapping it in an ERC-7751 error
    /// @dev Revert data is capped at MAX_REVERT_REASON_SIZE to limit revert data bomb risk.
    /// @param revertingContract the address of the contract that reverted
    /// @param revertingFunctionSelector the function selector of the function that reverted
    /// @param additionalContext additional context to include in the revert error
    function bubbleUpAndRevertWith(
        address revertingContract,
        bytes4 revertingFunctionSelector,
        bytes4 additionalContext
    ) internal pure {
        bytes4 wrappedErrorSelector = WrappedError.selector;

        // Copy the Solidity constant into a local so it can be referenced from assembly.
        uint256 maxRevertReasonSize = MAX_REVERT_REASON_SIZE;

        assembly ("memory-safe") {
            let revertReasonSize := returndatasize()

            // If the revert reason is larger than the maximum size, truncate it to avoid out-of-gas errors when encoding the revert data
            if gt(revertReasonSize, maxRevertReasonSize) {
                revertReasonSize := maxRevertReasonSize
            }

            // Size of the revert data must be a multiple of 32 bytes
            let encodedDataSize := mul(div(add(revertReasonSize, 31), 32), 32)

            let fmp := mload(0x40) // free memory pointer

            // Encode data
            mstore(fmp, wrappedErrorSelector) // function selector
            mstore(add(fmp, 0x04), and(revertingContract, 0xffffffffffffffffffffffffffffffffffffffff)) // target address (20 bytes)
            mstore(
                add(fmp, 0x24),
                and(revertingFunctionSelector, 0xffffffff00000000000000000000000000000000000000000000000000000000)
            ) // function selector (4 bytes)
            mstore(add(fmp, 0x44), 0x80) // offset revert reason (32 bytes)
            mstore(add(fmp, 0x64), add(0xa0, encodedDataSize)) // offset details
            mstore(add(fmp, 0x84), revertReasonSize) // size revert reason
            returndatacopy(add(fmp, 0xa4), 0, revertReasonSize) // revert reason
            mstore(add(fmp, add(0xa4, encodedDataSize)), 0x04) // size of details
            mstore(
                add(fmp, add(0xc4, encodedDataSize)),
                and(additionalContext, 0xffffffff00000000000000000000000000000000000000000000000000000000)
            )

            revert(fmp, add(0xe4, encodedDataSize))
        }
    }
}
