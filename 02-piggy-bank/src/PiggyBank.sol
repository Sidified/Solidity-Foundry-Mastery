// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

contract PiggyBank {
    address public immutable i_owner;

    constructor() {
        i_owner = msg.sender;
    }

    function deposit() public payable {
        require(msg.value > 0, "Deposit must be greater than 0");
    }

    function withdraw() public {
        require(msg.sender == i_owner, "Only owner can withdraw");
        require(address(this).balance > 0, "No funds to withdraw");

        (bool callSuccess, ) = payable(msg.sender).call{
            value: address(this).balance
        }("");
        require(callSuccess, "Call failed");
    }
}
