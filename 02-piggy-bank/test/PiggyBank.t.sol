// SPDX-License-Identifier:MITS
pragma solidity ^0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {PiggyBank} from "../src/PiggyBank.sol";

contract PiggyBankTest is Test {
    PiggyBank piggyBank;

    function setUp() external {
        piggyBank = new PiggyBank();
    }

    function testOwnerIsSetOnDeployment() public view {
        console.log(piggyBank.i_owner());
        console.log(address(this));
        console.log(msg.sender);
        console.log(address(piggyBank));
        assertEq(piggyBank.i_owner(), address(this));
    }

    function testDeposit() public {
        address user = makeAddr("user");
        vm.deal(user, 1 ether);
        vm.prank(user);
        piggyBank.deposit{value: 1 ether}();
        assertEq(address(piggyBank).balance, 1 ether);
    }

    function testWithdrawFailsIfNotOwner() public {
        address user1 = makeAddr("user");
        vm.deal(user1, 1 ether);
        vm.prank(user1);
        piggyBank.deposit{value: 1 ether}();

        address attacker = makeAddr("attacker");
        vm.prank(attacker);
        vm.expectRevert();
        piggyBank.withdraw();
    }

    function testWithdrawSucceedsIfOwner() public {
        uint256 ownerStartingBalance = address(piggyBank.i_owner()).balance;
        console.log(ownerStartingBalance);

        address user2 = makeAddr("user");
        vm.deal(user2, 1 ether);
        vm.prank(user2);
        piggyBank.deposit{value: 1 ether}();

        uint256 piggyBankBalance = address(piggyBank).balance;
        console.log(piggyBankBalance);

        vm.prank(piggyBank.i_owner());
        piggyBank.withdraw();

        assertEq(
            address(piggyBank.i_owner()).balance,
            ownerStartingBalance + piggyBankBalance
        );
    }

    receive() external payable {}
}
