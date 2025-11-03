// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "../src/AllowList.sol";
import {Test, console} from "forge-std/Test.sol";

contract AllowListTest is Test {
    AllowList allowList;

    function setUp() external {
        allowList = new AllowList();
    }

    function testOnlyOwnerCanAddUserToAllowList() public {
        // vm.prank(address(this));
        allowList.addToAllowList(address(this));
        assertEq(allowList.getIsOnAllowList(address(this)), true);

        address user1 = makeAddr("user");
        vm.expectRevert(AllowList.AllowList__NotOwner.selector);
        vm.prank(user1);
        allowList.addToAllowList(user1);
    }

    function testMintFailsIfNotOnAllowList() public {
        address user1 = makeAddr("user");
        vm.expectRevert(AllowList.AllowList__NotOnAllowList.selector);
        vm.prank(user1);
        allowList.mint();
    }

    function testMintFailsWithIncorrectPayment() public {
        address user1 = makeAddr("user");
        vm.deal(user1, 1 ether);
        allowList.addToAllowList(user1);
        vm.expectRevert(AllowList.AllowList__IncorrectPayment.selector);
        vm.prank(user1);
        allowList.mint{value: 1 ether}();
    }

    function testMintFailsIfAlreadyMinted() public {
        address user1 = makeAddr("user");
        vm.deal(user1, 1 ether);
        allowList.addToAllowList(user1);
        vm.prank(user1);
        allowList.mint{value: 0.1 ether}();
        vm.expectRevert(AllowList.AllowList__AlreadyMinted.selector);
        vm.prank(user1);
        allowList.mint{value: 0.1 ether}();
    }

    function testMintSucceeds() public {
        address user1 = makeAddr("user");
        vm.deal(user1, 1 ether);
        allowList.addToAllowList(user1);
        vm.prank(user1);
        allowList.mint{value: 0.1 ether}();
        assertEq(allowList.getHasMinted(user1), true);
        assertEq(allowList.getTotalSupply(), 1);
    }

    function testMintFailsWhenSoldOut() public {
        uint256 basePrivateKey = 1;

        for (uint256 i = 0; i < 10; i++) {
            // Get a new user address for each private key
            address user = vm.addr(basePrivateKey + i); //this is a new cheat code to get a new address (vm.addr)

            vm.deal(user, 1 ether);
            allowList.addToAllowList(user);

            vm.prank(user);
            allowList.mint{value: 0.1 ether}();
        }

        address userA = makeAddr("userA");
        vm.deal(userA, 1 ether);
        allowList.addToAllowList(userA);

        vm.expectRevert(AllowList.AllowList__SoldOut.selector);
        vm.prank(userA);
        allowList.mint{value: 0.1 ether}();
    }

    function testOwnerCanWithdraw() public {
        uint256 ownerStartingBalance = address(allowList.i_owner()).balance;
        console.log(ownerStartingBalance);
        address userA = makeAddr("userA");
        vm.deal(userA, 1 ether);
        allowList.addToAllowList(userA);

        vm.prank(userA);
        allowList.mint{value: 0.1 ether}();

        uint256 allowListBalance = address(allowList).balance;
        console.log(allowListBalance);

        vm.prank(address(this));
        allowList.withdraw();

        assertEq(
            address(allowList.i_owner()).balance,
            ownerStartingBalance + allowListBalance
        );
    }

    receive() external payable {}
}
