// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Script, console} from "forge-std/Script.sol";
import {DevOpsTools} from "lib/foundry-devops/src/DevOpsTools.sol";
import {SimpleDAO} from "../src/SimpleDAO.sol";

contract CreateProposal is Script {
    // Make these configurable
    address constant RECIPIENT = address(0); // or use makeAddr in tests
    uint256 constant VALUE = 10 ether;
    string constant REASON = "test proposal";

    function createProposal(address mostRecentlyDeployed) public {
        vm.startBroadcast();

        // Cast address to SimpleDAO type
        SimpleDAO simpleDAO = SimpleDAO(payable(mostRecentlyDeployed));
        simpleDAO.createProposal(RECIPIENT, VALUE, REASON);

        vm.stopBroadcast();

        console.log("Proposal created!");
        console.log("Recipient:", RECIPIENT);
        console.log("Value:", VALUE);
        console.log("Reason:", REASON);
    }

    function run() external {
        address mostRecentlyDeployed = DevOpsTools.get_most_recent_deployment(
            "SimpleDAO",
            block.chainid
        );

        console.log("Using deployed DAO at:", mostRecentlyDeployed);
        createProposal(mostRecentlyDeployed);
    }
}

contract VoteOnProposal is Script {
    uint256 constant PROPOSAL_ID = 0; // The proposal to vote on

    function voteOnProposal(
        address mostRecentlyDeployed,
        uint256 proposalId
    ) public {
        vm.startBroadcast();

        // Cast address to SimpleDAO type
        SimpleDAO simpleDAO = SimpleDAO(payable(mostRecentlyDeployed));
        simpleDAO.vote(proposalId);

        vm.stopBroadcast();

        console.log("Voted on proposal:", proposalId);
    }

    function run() external {
        address mostRecentlyDeployed = DevOpsTools.get_most_recent_deployment(
            "SimpleDAO",
            block.chainid
        );

        console.log("Using deployed DAO at:", mostRecentlyDeployed);
        voteOnProposal(mostRecentlyDeployed, PROPOSAL_ID);
    }
}
