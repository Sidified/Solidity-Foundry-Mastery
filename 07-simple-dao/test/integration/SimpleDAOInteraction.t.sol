// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {SimpleDAO} from "../../src/SimpleDAO.sol";
import {DeploySimpleDAO} from "../../script/DeploySimpleDAO.s.sol";
import {CreateProposal, VoteOnProposal} from "../../script/SimpleDAOInteractions.s.sol";

contract InteractionsTest is Test {
    SimpleDAO public dao;
    DeploySimpleDAO public deployer;
    CreateProposal public createProposalScript;
    VoteOnProposal public voteScript;

    // Test 1: Deploy the DAO using the deployment script
    function test_Deployment() public {
        // Arrange & Act
        deployer = new DeploySimpleDAO();
        dao = deployer.run();

        // Assert: Verify DAO was deployed with a valid owner
        address owner = dao.i_owner();
        assertTrue(owner != address(0), "Owner should not be zero address");
        console.log("DAO deployed successfully");
        console.log("Owner:", owner);
    }

    // Test 2: Create a proposal using the CreateProposal script
    function test_ProposalCreationScript() public {
        // Arrange: Deploy DAO first
        deployer = new DeploySimpleDAO();
        dao = deployer.run();

        // Create the CreateProposal script
        createProposalScript = new CreateProposal();

        // Act: Run the create proposal script
        createProposalScript.createProposal(address(dao));

        // Assert: Check that the proposal was created correctly
        SimpleDAO.Proposal memory proposal = dao.getProposal(0);
        assertEq(proposal.reason, "test proposal");
        assertEq(proposal.value, 10 ether);
        assertEq(proposal.to, address(0));
        assertEq(proposal.executed, false);
        assertEq(proposal.votes, 0);
        console.log("Proposal created successfully via script");
    }

    // Test 3: Vote on a proposal using the VoteOnProposal script
    function test_VotingScript() public {
        // Arrange: Deploy DAO
        deployer = new DeploySimpleDAO();
        dao = deployer.run();

        // Create a proposal first
        createProposalScript = new CreateProposal();
        createProposalScript.createProposal(address(dao));

        // Create the voting script
        voteScript = new VoteOnProposal();

        // Act: Run the voting script
        voteScript.voteOnProposal(address(dao), 0);

        // Assert: Check that the vote was recorded
        SimpleDAO.Proposal memory proposal = dao.getProposal(0);
        assertEq(proposal.votes, 1);
        console.log("Vote cast successfully via script");
    }

    function test_FullWorkflow() public {
        // 1 Deploy DAO directly so THIS test contract is the owner
        dao = new SimpleDAO();
        console.log("DAO deployed");
        console.log("Owner:", dao.i_owner());

        // Give DAO some ETH
        vm.deal(address(dao), 100 ether);

        // Add the default sender as a member (scripts use this address)
        address defaultSender = address(
            uint160(uint256(keccak256("foundry default caller")))
        );
        dao.addMember(defaultSender);
        console.log("Added defaultSender as member:", defaultSender);

        // 2 Create Proposal using script
        createProposalScript = new CreateProposal();
        createProposalScript.createProposal(address(dao));
        console.log("Proposal created");

        // 3 Add another member (we need 2 votes minimum)
        address member2 = makeAddr("member2");
        dao.addMember(member2);
        console.log("Added member2");

        // 4 First vote (using script - will use defaultSender)
        voteScript = new VoteOnProposal();
        voteScript.voteOnProposal(address(dao), 0);
        console.log("First vote cast");

        // 5 Second vote (from member2)
        vm.prank(member2);
        dao.vote(0);
        console.log("Second vote cast");

        // 6 Execute the proposal (test contract is owner, so we can execute!)
        address recipient = address(0);
        uint256 recipientBalanceBefore = recipient.balance;

        dao.executeProposal(0);
        console.log("Proposal executed");

        // Assert: Check everything worked
        SimpleDAO.Proposal memory proposal = dao.getProposal(0);
        assertEq(proposal.executed, true);
        assertEq(proposal.votes, 2);
        assertEq(recipient.balance, recipientBalanceBefore + 10 ether);

        console.log("Full workflow completed successfully!");
    }
}
