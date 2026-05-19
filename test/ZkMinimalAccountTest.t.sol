// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Test} from "forge-std/Test.sol";
import {ZkMinimalAccount} from "../src/ZkMinimalAccount.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {Transaction, MemoryTransactionHelper} from "@foundry-era-contracts/libraries/MemoryTransactionHelper.sol";
import {NONCE_HOLDER_SYSTEM_CONTRACT, BOOTLOADER_FORMAL_ADDRESS} from "@foundry-era-contracts/Constants.sol";
import {INonceHolder} from "@foundry-era-contracts/interfaces/INonceHolder.sol";
import {ACCOUNT_VALIDATION_SUCCESS_MAGIC} from "@foundry-era-contracts/interfaces/IAccount.sol";

contract ZkMinimalAccountTest is Test {
    ZkMinimalAccount zkMinimalAccount;
    ERC20Mock usdc;

    address randomUser;
    uint256 randomUserKey;
    uint256 constant AMOUNT = 1e18;
    bytes32 constant EMPTY_BYTES = bytes32(0);
    address constant ANVIL_DEFAULT_ACCOUNT = 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266;

    function setUp() public {
        zkMinimalAccount = new ZkMinimalAccount();
        zkMinimalAccount.transferOwnership(ANVIL_DEFAULT_ACCOUNT);
        vm.deal(address(zkMinimalAccount), AMOUNT);
        usdc = new ERC20Mock();

        (randomUser, randomUserKey) = makeAddrAndKey("randomUser");
    }

    function testZkOwnerCanExecuteCommands() public {
        // Arrange
        address dest = address(usdc);
        uint256 value = 0;
        bytes memory functionData = abi.encodeWithSelector(ERC20Mock.mint.selector, address(zkMinimalAccount), AMOUNT);

        Transaction memory transaction =
            _createUnsignedTransaction(113, zkMinimalAccount.owner(), dest, value, functionData);

        // Act
        vm.prank(zkMinimalAccount.owner());
        zkMinimalAccount.executeTransaction(EMPTY_BYTES, EMPTY_BYTES, transaction);

        // Assert
        assertEq(usdc.balanceOf(address(zkMinimalAccount)), AMOUNT);
    }

    function testZkNonOwnerCannotExecuteCommands() public {
        // Arrange
        address dest = address(usdc);
        uint256 value = 0;
        bytes memory functionData = abi.encodeWithSelector(ERC20Mock.mint.selector, address(zkMinimalAccount), AMOUNT);

        Transaction memory transaction =
            _createUnsignedTransaction(113, zkMinimalAccount.owner(), dest, value, functionData);

        // Act
        vm.expectRevert(ZkMinimalAccount.ZkMinimalAccount__NotFromBootLoaderOrOwner.selector);
        vm.prank(randomUser);
        zkMinimalAccount.executeTransaction(EMPTY_BYTES, EMPTY_BYTES, transaction);
    }

    function testZkValidateTransaction() public {
        // Arrange
        address dest = address(usdc);
        uint256 value = 0;
        bytes memory functionData = abi.encodeWithSelector(ERC20Mock.mint.selector, address(zkMinimalAccount), AMOUNT);
        Transaction memory transaction =
            _createUnsignedTransaction(113, zkMinimalAccount.owner(), dest, value, functionData);
        transaction = _signTransaction(transaction);

        // Act
        vm.prank(BOOTLOADER_FORMAL_ADDRESS);
        bytes4 magic = zkMinimalAccount.validateTransaction(EMPTY_BYTES, EMPTY_BYTES, transaction);

        // Assert
        assertEq(magic, ACCOUNT_VALIDATION_SUCCESS_MAGIC);
    }

    function testZkOnlyBootLoaderCanValidateTransaction() public {
        // Arrange
        address dest = address(usdc);
        uint256 value = 0;
        bytes memory functionData = abi.encodeWithSelector(ERC20Mock.mint.selector, address(zkMinimalAccount), AMOUNT);
        Transaction memory transaction =
            _createUnsignedTransaction(113, zkMinimalAccount.owner(), dest, value, functionData);
        transaction = _signTransaction(transaction);

        // Act
        vm.prank(zkMinimalAccount.owner());
        vm.expectRevert(ZkMinimalAccount.ZkMinimalAccount__NotFromBootLoader.selector);
        zkMinimalAccount.validateTransaction(EMPTY_BYTES, EMPTY_BYTES, transaction);
    }

    function testZkOnlyOwnerSignaturIsValid() public {
        // Arrange
        address dest = address(usdc);
        uint256 value = 0;
        bytes memory functionData = abi.encodeWithSelector(ERC20Mock.mint.selector, address(zkMinimalAccount), AMOUNT);

        Transaction memory transaction =
            _createUnsignedTransaction(113, zkMinimalAccount.owner(), dest, value, functionData);
        bytes32 unsignedTransactionHash = MemoryTransactionHelper.encodeHash(transaction);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(randomUserKey, unsignedTransactionHash);
        transaction.signature = abi.encodePacked(r, s, v);

        // Act
        vm.prank(BOOTLOADER_FORMAL_ADDRESS);
        bytes4 magic = zkMinimalAccount.validateTransaction(EMPTY_BYTES, EMPTY_BYTES, transaction);

        // Assert
        assertEq(magic, bytes4(0));
    }

    function testZkExecuteTransactionFromOutside() public {
        // Arrange
        address dest = address(usdc);
        uint256 value = 0;
        bytes memory functionData = abi.encodeWithSelector(ERC20Mock.mint.selector, address(zkMinimalAccount), AMOUNT);
        Transaction memory transaction =
            _createUnsignedTransaction(113, zkMinimalAccount.owner(), dest, value, functionData);
        transaction = _signTransaction(transaction);

        vm.prank(randomUser);
        zkMinimalAccount.executeTransactionFromOutside(transaction);

        // Assert
        assertEq(usdc.balanceOf(address(zkMinimalAccount)), AMOUNT);
    }

    /*//////////////////////////////////////////////////////////////
                                HELPERS
    //////////////////////////////////////////////////////////////*/
    function _signTransaction(Transaction memory transaction) internal view returns (Transaction memory) {
        bytes32 unsignedTransactionHash = MemoryTransactionHelper.encodeHash(transaction);

        uint8 v;
        bytes32 r;
        bytes32 s;
        uint256 ANVIL_DEFAULT_KEY = 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;
        (v, r, s) = vm.sign(ANVIL_DEFAULT_KEY, unsignedTransactionHash);
        Transaction memory signedTransaction = transaction;
        signedTransaction.signature = abi.encodePacked(r, s, v);
        return signedTransaction;
    }

    function _createUnsignedTransaction(
        uint256 transactionType,
        address from,
        address to,
        uint256 value,
        bytes memory data
    ) internal view returns (Transaction memory) {
        uint256 nonce = INonceHolder(address(NONCE_HOLDER_SYSTEM_CONTRACT)).getMinNonce(address(zkMinimalAccount));
        bytes32[] memory factoryDeps = new bytes32[](0);

        return Transaction({
            txType: transactionType, // type 113 (0x71)
            from: uint256(uint160(from)),
            to: uint256(uint160(to)),
            gasLimit: 16777216,
            gasPerPubdataByteLimit: 16777216,
            maxFeePerGas: 16777216,
            maxPriorityFeePerGas: 16777216,
            paymaster: 0,
            nonce: nonce,
            value: value,
            reserved: [uint256(0), uint256(0), uint256(0), uint256(0)],
            data: data,
            signature: hex"",
            factoryDeps: factoryDeps,
            paymasterInput: hex"",
            reservedDynamic: hex""
        });
    }
}
