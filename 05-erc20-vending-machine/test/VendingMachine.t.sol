// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {VendingMachine} from "../src/VendingMachine.sol";
import {Test, console} from "forge-std/Test.sol";
import {MockERC20} from "../test/mocks/MockERC20.sol";
import {IERC20} from "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";

contract VendingMachineTest is Test {
    MockERC20 token;
    VendingMachine vendingMachine;

    function setUp() public {
        token = new MockERC20();
        vendingMachine = new VendingMachine(address(token));
    }

    function test_PurchaseFailsWithoutApproval() public {
        address user = makeAddr("user");
        vm.expectRevert();
        vm.prank(user);
        vendingMachine.purchaseItem();
    }

    function test_PurchaseSucceedsWithApproval() public {
        address user = makeAddr("user");
        token.mint(user, 1 ether);

        uint256 userStartingBalance = token.balanceOf(user);
        uint256 machineStartingBalance = token.balanceOf(
            address(vendingMachine)
        );

        vm.prank(user);
        token.approve(address(vendingMachine), 1 ether);
        vm.prank(user);
        vendingMachine.purchaseItem();

        assertEq(vendingMachine.getItemsSold(), 1);

        assertEq(
            token.balanceOf(address(vendingMachine)),
            machineStartingBalance + 1 ether
        );
        assertEq(token.balanceOf(user), userStartingBalance - 1 ether);
    }

    function test_WithdrawFailsIfNotOwner() public {
        // Arrange: Fund the machine first
        address user = makeAddr("user");
        token.mint(user, 1 ether);
        vm.startPrank(user);
        token.approve(address(vendingMachine), 1 ether);
        vendingMachine.purchaseItem();
        vm.stopPrank();

        // Act & Assert: Non-owner tries to withdraw
        vm.expectRevert(VendingMachine.VendingMachine__NotOwner.selector);
        vm.prank(user); // Prank as the non-owner user
        vendingMachine.withdraw();
    }

    function testWithdrawSucceeds() public {
        address user = makeAddr("user");
        token.mint(user, 1 ether);
        vm.prank(user);
        token.approve(address(vendingMachine), 1 ether);
        vm.prank(user);
        vendingMachine.purchaseItem();

        uint256 ownerStartingBalance = token.balanceOf(address(this));
        uint256 machineStartingBalance = token.balanceOf(
            address(vendingMachine)
        );

        vm.prank(address(this));
        vendingMachine.withdraw();
        uint256 ownerEndingBalance = token.balanceOf(address(this));
        assertEq(token.balanceOf(address(vendingMachine)), 0); // Machine is empty
        assertEq(
            ownerEndingBalance,
            ownerStartingBalance + machineStartingBalance
        ); // Owner got the tokens
    }
}
