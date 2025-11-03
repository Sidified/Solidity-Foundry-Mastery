// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

contract FunderRegistry {
    address public immutable i_owner;
    mapping(address => uint256) private s_addressToAmountFunded;
    address[] private s_funders;

    constructor() {
        i_owner = msg.sender;
    }

    function fund() public payable {
        require(msg.value > 0, "Amount must be greater than 0");

        if (s_addressToAmountFunded[msg.sender] == 0) {
            s_funders.push(msg.sender);
        }
        s_addressToAmountFunded[msg.sender] += msg.value;
    }

    function withdraw() public {
        require(msg.sender == i_owner, "Only the owner can withdraw funds");

        for (uint256 i = 0; i < s_funders.length; i++) {
            address funder = s_funders[i];
            s_addressToAmountFunded[funder] = 0;
        }

        s_funders = new address[](0);

        (bool callSuccess, ) = msg.sender.call{value: address(this).balance}(
            ""
        );
        require(callSuccess, "Failed to send funds to owner");
    }

    function getAmountFunded(address _funder) public view returns (uint256) {
        return s_addressToAmountFunded[_funder];
    }

    function getFunders(uint256 _index) public view returns (address) {
        return s_funders[_index];
    }

    function getFundersArrayLength() public view returns (uint256) {
        return s_funders.length;
    }
}
