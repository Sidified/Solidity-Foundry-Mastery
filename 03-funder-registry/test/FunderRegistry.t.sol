// SPDX=License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {FunderRegistry} from "../src/FunderRegistry.sol";

contract FunderRegistryTest is Test {
    FunderRegistry public funderRegistry;

    function setUp() public {
        funderRegistry = new FunderRegistry();
    }

    function testFundUpdatesMapping() public {
        vm.prank(msg.sender);
        funderRegistry.fund{value: 100}();
        assert(funderRegistry.getAmountFunded(msg.sender) == 100);
    }

    function testFundAddsFunderOnlyOnce() public {
        address funder1 = makeAddr("funder1");
        vm.deal(funder1, 200);
        vm.startPrank(funder1);
        funderRegistry.fund{value: 100}();
        funderRegistry.fund{value: 100}();
        vm.stopPrank();
        assert(funderRegistry.getFundersArrayLength() == 1);
        assert(funderRegistry.getAmountFunded(funder1) == 200);
    }

    function testWithdrawResetsData() public {
        address funder1 = makeAddr("funder1");
        vm.deal(funder1, 200);
        vm.prank(funder1);
        funderRegistry.fund{value: 100}();
        address funder2 = makeAddr("funder2");
        vm.deal(funder2, 100);
        vm.prank(funder2);
        funderRegistry.fund{value: 100}();

        vm.prank(address(this));
        funderRegistry.withdraw();
        assert(funderRegistry.getFundersArrayLength() == 0);
        assert(funderRegistry.getAmountFunded(funder1) == 0);
        assert(funderRegistry.getAmountFunded(funder2) == 0);
    }

    receive() external payable {}
}
