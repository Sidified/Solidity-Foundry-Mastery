// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {Counter} from "../src/Counter.sol";

contract CounterTest is Test {
    Counter counter;

    function setUp() external {
        counter = new Counter();
    }

    function testIncrement() public {
        counter.increment();
        assertEq(counter.readNumber(), 1);
    }

    function testSetNumber() public {
        counter.setNumber(123);
        assertEq(counter.readNumber(), 123);
    }
}
