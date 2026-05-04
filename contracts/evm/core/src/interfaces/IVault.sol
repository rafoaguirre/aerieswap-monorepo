// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Currency} from "../types/Currency.sol";
import {BalanceDelta} from "../types/BalanceDelta.sol";
import {IVaultToken} from "./IVaultToken.sol";

interface IVault is IVaultToken {
    event AppRegistered(address indexed app);
    event AppRegistrationSet(address indexed app, bool registered);

    /// @notice Thrown when app has not been registered
    error AppUnregistered();

    /// @notice Thrown when the app address is zero
    error AppAddressZero();

    /// @notice Thrown when currency is not settled after a lock
    error CurrencyNotSettled();

    /// @notice Thrown when there is already a locker
    /// @param locker The address of the current locker
    error LockerAlreadySet(address locker);

    /// @notice Thrown when passing in msg.value for non-native currency
    error SettleNonNativeCurrencyWithValue();

    /// @notice Thrown when `clear` is called with an amount that doesn't match open currency delta
    error MustClearExactPositiveDelta();

    /// @notice Thrown when there is no locker
    error NoLocker();

    /// @notice Thrown when collectFee is attempted on a token that is synced
    error FeeCurrencySynced();

    /// @notice Thrown when the caller is not the active locker while lock-scoped accounting is in progress
    /// @param caller The caller that attempted the operation
    /// @param locker The active locker address
    error CallerIsNotLocker(address caller, address locker);

    /// @notice Thrown when fee collection is attempted while a lock is active
    /// @param locker The active locker address
    error CollectFeeDuringLock(address locker);

    /// @notice Thrown when an outbound ERC20 transfer changes the vault balance by an unexpected amount
    /// @param currency The currency that was transferred
    /// @param expectedBalance The expected vault balance after transfer
    /// @param actualBalance The actual vault balance after transfer
    error CurrencyBalanceChangedUnexpectedly(Currency currency, uint256 expectedBalance, uint256 actualBalance);

    /// @notice Returns whether an app is registered
    /// @param app The address of the app
    /// @return True if the app is registered, false otherwise
    function isAppRegistered(address app) external view returns (bool);

    /// @notice Returns the reserves for a given pool type and currency
    /// @param app The address of the app
    /// @param currency The currency for which to get the reserves
    /// @return The reserves for the given app and currency
    function reservesOfApp(address app, Currency currency) external view returns (uint256);

    /// @notice Registers an app to interact with the vault
    /// @param app The address of the app to register
    function registerApp(address app) external;

    /// @notice Enables or disables an app's ability to perform vault accounting
    /// @param app The address of the app to update
    /// @param registered True to enable the app, false to disable it
    function setAppRegistered(address app, bool registered) external;

    /// @notice Pauses app accounting, fee collection, and new surplus minting
    function pause() external;

    /// @notice Unpauses app accounting, fee collection, and new surplus minting
    function unpause() external;

    /// @notice Returns true when scoped vault operations are paused
    function paused() external view returns (bool);

    /// @notice Returns the locker who is locking the vault
    function getLocker() external view returns (address locker);

    /// @notice Returns the reserve and its amount that is currently being stored in the transient store
    function getVaultReserve() external view returns (Currency, uint256);

    /// @notice Returns lock data
    function getUnsettledDeltasCount() external view returns (uint256 count);

    /// @notice Get the current delta for a locker in the given currency
    /// @param currency The currency for which to lookup the delta
    function currencyDelta(address settler, Currency currency) external view returns (int256);

    /// @notice We lock when conducting all operations
    /// @param data Any data to pass to the callback, via 'ILockCallback(msg.sender).lockCallback(data)'
    /// @return The data returned by the call to `ILockCallback(msg.sender).lockCallback(data)`
    function lock(bytes calldata data) external returns (bytes memory);

    /// @notice Called by registered app to account for pool balance change
    /// useful for AMM pool manager, typically after modifyLiquidity, swap or donate
    /// include the case where hookDelta is involved
    /// @param currency0 The first currency of the pool
    /// @param currency1 The second currency of the pool
    /// @param delta The balance delta of the pool, can be positive or negative
    /// @param settler The address of who is responsible for the settlement, typically the pool
    /// @param hookDelta The balance delta caused by the hook, can be positive or negative
    /// @param hook The address whose hookDelta will be updated
    function accountAppBalanceDelta(
        Currency currency0,
        Currency currency1,
        BalanceDelta delta,
        address settler,
        BalanceDelta hookDelta,
        address hook
    ) external;

    /// @notice Called by registered app to account for pool balance change
    /// convenient for AMM pool manager, typically after modifyLiquidity, swap or donate
    /// @param currency0 The first currency of the pool
    /// @param currency1 The second currency of the pool
    /// @param delta The balance delta of the pool, can be positive or negative
    /// @param settler The address of who is responsible for the settlement, typically the pool
    function accountAppBalanceDelta(Currency currency0, Currency currency1, BalanceDelta delta, address settler)
        external;

    /// @notice General accounting mechanism for non-dex app
    /// @param currency The currency to update
    /// @param delta The balance change
    /// @param settler The address whose delta will be updated
    function accountAppBalanceDelta(Currency currency, int128 delta, address settler) external;

    /// @notice Called by the user to net out some value owed to the user
    /// @dev Will revert if the requested amount is unavailable, consider using `mint` instead
    /// @dev Can also be used as a mechanism for free flash loans
    /// @dev ERC20 currencies must debit exactly `amount` from the vault on transfer.
    function take(Currency currency, address to, uint256 amount) external;

    /// @notice Writes the current ERC20 balance of the specified currency to the transient storage
    /// This is used to checkpoint balances for the manager and derive deltas for the caller
    /// @dev MUST be called before any ERC20 tokens are sent to the contract,
    /// but can be skipped for native tokens because the amount to settle is determined by the sent value.
    /// However, if an ERC20 token has been synced and not settled, and the caller instead wants to settle native tokens, then
    /// this function can be called with the native currency to then be able to settle the native currency
    function sync(Currency token0) external;

    /// @notice Called by the user to pay what is owed
    /// @return paid The amount that was settled in the currency
    function settle() external payable returns (uint256 paid);

    /// @notice Called by user to pay on behalf of another address
    /// @param recipient The address to credit for the payment
    /// @return paid The amount that was settled in the currency
    function settleFor(address recipient) external payable returns (uint256 paid);

    /// @notice WARNING - Any currency that is cleared will be non-retrievable, and locked in the contract forever.
    /// A call to clear will zero out a positive balance WITHOUT corresponding transfer.
    /// @dev This could be used to clear a balance that is considered dust
    /// Additionally, the amount must be the exact positive balance. This is to enforce that the caller is aware of the amount being cleared
    function clear(Currency currency, uint256 amount) external;

    /// @notice Called by a registered app to collect its accrued fees
    /// @dev Reverts by underflow if the app attempts to collect more than its reserve
    /// @dev ERC20 currencies must debit exactly `amount` from the vault on transfer.
    function collectFee(Currency currency, uint256 amount, address recipient) external;

    /// @notice called by the user to store surplus tokens in the vault
    function mint(address to, Currency currency, uint256 amount) external;

    /// @notice Called by the user to use surplus tokens for payment settlement
    function burn(address from, Currency currency, uint256 amount) external;
}
