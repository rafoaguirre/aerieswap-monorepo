// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Vault} from "../../src/Vault.sol";
import {IVault} from "../../src/interfaces/IVault.sol";
import {Currency, CurrencyLibrary} from "../../src/types/Currency.sol";
import {toBalanceDelta} from "../../src/types/BalanceDelta.sol";
import {TokenFixture} from "../helpers/TokenFixture.sol";

contract ExtraDebitERC20 {
    string public constant name = "Extra Debit Token";
    string public constant symbol = "XDEBIT";
    uint8 public constant decimals = 18;

    uint256 public totalSupply;
    uint256 public extraDebit;
    mapping(address => uint256) public balanceOf;

    event Transfer(address indexed from, address indexed to, uint256 amount);

    function mint(address to, uint256 amount) external {
        totalSupply += amount;
        balanceOf[to] += amount;
        emit Transfer(address(0), to, amount);
    }

    function setExtraDebit(uint256 extraDebit_) external {
        extraDebit = extraDebit_;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        uint256 debit = amount + extraDebit;
        balanceOf[msg.sender] -= debit;
        balanceOf[to] += amount;
        totalSupply -= extraDebit;

        emit Transfer(msg.sender, to, amount);
        if (extraDebit != 0) emit Transfer(msg.sender, address(0), extraDebit);

        return true;
    }
}

contract NoOpTransferERC20 {
    string public constant name = "No Op Token";
    string public constant symbol = "NOOP";
    uint8 public constant decimals = 18;

    uint256 public totalSupply;
    bool public transfersDisabled;
    mapping(address => uint256) public balanceOf;

    event Transfer(address indexed from, address indexed to, uint256 amount);

    function mint(address to, uint256 amount) external {
        totalSupply += amount;
        balanceOf[to] += amount;
        emit Transfer(address(0), to, amount);
    }

    function setTransfersDisabled(bool transfersDisabled_) external {
        transfersDisabled = transfersDisabled_;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        if (transfersDisabled) return true;

        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        emit Transfer(msg.sender, to, amount);

        return true;
    }
}

contract NativeReenteringReceiver {
    Vault public immutable vault;
    bool public reentered;

    constructor(Vault vault_) {
        vault = vault_;
    }

    receive() external payable {
        reentered = true;
        vault.sync(CurrencyLibrary.NATIVE);
        vault.settle{value: 0}();
    }
}

contract CrossAppAccountingCaller {
    function accountDelta(Vault vault, Currency currency) external {
        vault.accountAppBalanceDelta(currency, -int128(1), address(this));
    }
}

contract VaultAdversarialTest is Test, TokenFixture {
    Vault public vault;
    ExtraDebitERC20 public extraDebitToken;
    NoOpTransferERC20 public noOpToken;
    CrossAppAccountingCaller public crossAppAccountingCaller;

    Currency public extraDebitCurrency;
    Currency public noOpCurrency;

    function setUp() public {
        initializeTokens();
        vault = new Vault();

        extraDebitToken = new ExtraDebitERC20();
        noOpToken = new NoOpTransferERC20();
        crossAppAccountingCaller = new CrossAppAccountingCaller();
        extraDebitCurrency = Currency.wrap(address(extraDebitToken));
        noOpCurrency = Currency.wrap(address(noOpToken));
    }

    function testTakeRejectsTokenThatDebitsMoreThanAmount() public {
        vm.expectRevert(
            abi.encodeWithSelector(IVault.CurrencyBalanceChangedUnexpectedly.selector, extraDebitCurrency, 1, 0)
        );
        vault.lock(abi.encodeCall(VaultAdversarialTest._takeExtraDebitToken, ()));
    }

    function testTakeRejectsTokenThatReportsSuccessWithoutDebitingVault() public {
        vm.expectRevert(
            abi.encodeWithSelector(IVault.CurrencyBalanceChangedUnexpectedly.selector, noOpCurrency, 0, 1 ether)
        );
        vault.lock(abi.encodeCall(VaultAdversarialTest._takeNoOpTransferToken, ()));
    }

    function testCollectFeeRejectsTokenThatDebitsMoreThanAmount() public {
        vault.registerApp(address(this));
        vault.lock(abi.encodeCall(VaultAdversarialTest._createExtraDebitAppReserve, ()));

        extraDebitToken.setExtraDebit(1);

        vm.expectRevert(
            abi.encodeWithSelector(IVault.CurrencyBalanceChangedUnexpectedly.selector, extraDebitCurrency, 1, 0)
        );
        vault.collectFee(extraDebitCurrency, 1 ether, makeAddr("feeRecipient"));
    }

    function testCollectFeeRevertsWhenCalledDuringActiveLock() public {
        vault.registerApp(address(this));

        vm.expectRevert(abi.encodeWithSelector(IVault.CollectFeeDuringLock.selector, address(this)));
        vault.lock(abi.encodeCall(VaultAdversarialTest._collectFeeDuringLock, ()));
    }

    function testRegisteredAppCannotAccountWhenNotLocker() public {
        vault.registerApp(address(this));
        vault.registerApp(address(crossAppAccountingCaller));

        vm.expectRevert(
            abi.encodeWithSelector(IVault.CallerIsNotLocker.selector, address(crossAppAccountingCaller), address(this))
        );
        vault.lock(abi.encodeCall(VaultAdversarialTest._accountFromNonLockerRegisteredApp, ()));
    }

    function testNativeReceiverCanReenterNonLockFunctionsDuringTake() public {
        NativeReenteringReceiver receiver = new NativeReenteringReceiver(vault);

        vault.lock(abi.encodeCall(VaultAdversarialTest._takeNativeToReenteringReceiver, (receiver)));

        assertTrue(receiver.reentered());
        assertEq(address(receiver).balance, 1 ether);
    }

    function testVaultAssetsCoverTrackedReservesAndSurplus() public {
        vault.registerApp(address(this));

        vault.lock(abi.encodeCall(VaultAdversarialTest._createAppReserveAndSurplus, ()));

        uint256 appReserve = vault.reservesOfApp(address(this), currency0);
        uint256 surplus = vault.balanceOf(address(this), currency0);
        assertEq(appReserve, 1 ether);
        assertEq(surplus, 1 ether);
        assertGe(currency0.balanceOf(address(vault)), appReserve + surplus);
    }

    function _takeExtraDebitToken() external {
        extraDebitToken.mint(address(this), 1 ether + 1);

        vault.sync(extraDebitCurrency);
        assertTrue(extraDebitToken.transfer(address(vault), 1 ether + 1));
        vault.settle();
        vault.mint(address(this), extraDebitCurrency, 1 ether);
        vault.clear(extraDebitCurrency, 1);

        extraDebitToken.setExtraDebit(1);
        vault.burn(address(this), extraDebitCurrency, 1 ether);
        vault.take(extraDebitCurrency, makeAddr("receiver"), 1 ether);
    }

    function _takeNoOpTransferToken() external {
        noOpToken.mint(address(this), 1 ether);

        vault.sync(noOpCurrency);
        assertTrue(noOpToken.transfer(address(vault), 1 ether));
        vault.settle();
        vault.mint(address(this), noOpCurrency, 1 ether);

        noOpToken.setTransfersDisabled(true);
        vault.burn(address(this), noOpCurrency, 1 ether);
        vault.take(noOpCurrency, makeAddr("receiver"), 1 ether);
    }

    function _createExtraDebitAppReserve() external {
        extraDebitToken.mint(address(this), 1 ether + 1);

        vault.accountAppBalanceDelta(extraDebitCurrency, -int128(1 ether), address(this));
        vault.sync(extraDebitCurrency);
        assertTrue(extraDebitToken.transfer(address(vault), 1 ether + 1));
        vault.settle();
        vault.clear(extraDebitCurrency, 1);
    }

    function _collectFeeDuringLock() external {
        vault.collectFee(currency0, 0, address(this));
    }

    function _accountFromNonLockerRegisteredApp() external {
        crossAppAccountingCaller.accountDelta(vault, currency0);
    }

    function _takeNativeToReenteringReceiver(NativeReenteringReceiver receiver) external {
        vault.settle{value: 1 ether}();
        vault.take(CurrencyLibrary.NATIVE, address(receiver), 1 ether);
    }

    function _createAppReserveAndSurplus() external {
        vault.accountAppBalanceDelta(currency0, currency1, toBalanceDelta(-1 ether, 0), address(this));

        vault.sync(currency0);
        currency0.transfer(address(vault), 2 ether);
        vault.settle();
        vault.mint(address(this), currency0, 1 ether);
    }

    function lockAcquired(bytes calldata data) external returns (bytes memory result) {
        (bool success, bytes memory returnData) = address(this).call(data);
        if (!success) {
            assembly ("memory-safe") {
                revert(add(returnData, 0x20), mload(returnData))
            }
        }
        return returnData;
    }
}
