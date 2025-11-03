// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {SimpleDAO} from "../../src/SimpleDAO.sol";
import {Test, console} from "forge-std/Test.sol";

contract SimpleDAoTest is Test {
    SimpleDAO simpleDao;

    function setUp() public {
        simpleDao = new SimpleDAO();
    }

    function test_addMember() public {
        address user = makeAddr("user");
        simpleDao.addMember(user);
        assert(simpleDao.s_members(user) == true);
    }

    function test_createProposalFailsIfNotMember() public {
        address userA = makeAddr("userA");
        uint256 value = 10;
        string memory _reason = "test reason";
        vm.expectRevert(SimpleDAO.SimpleDAO__NotAMember.selector);
        vm.prank(userA);
        simpleDao.createProposal(userA, value, _reason);
    }

    function test_createProposalSuccess() public {
        address member = makeAddr("member");
        simpleDao.addMember(member); // Add them as a member first

        address userA = makeAddr("userA");
        uint256 value = 10;
        string memory _reason = "test reason";

        vm.prank(member);
        simpleDao.createProposal(userA, value, _reason);

        // Verify the proposal was created
        SimpleDAO.Proposal memory proposal = simpleDao.getProposal(0);
        assertEq(proposal.to, userA);
        assertEq(proposal.value, value);
    }

    function test_voteIfMember() public {
        address member = makeAddr("member");
        simpleDao.addMember(member); // Add them as a member first

        address userA = makeAddr("userA");
        uint256 value = 10;
        string memory _reason = "test reason";

        vm.prank(member);
        simpleDao.createProposal(userA, value, _reason);

        // Vote on the proposal
        vm.prank(member);
        simpleDao.vote(0);
        assert(simpleDao.getProposal(0).votes == 1);
    }

    function test_cannotVoteTwice() public {
        // Setup: add member and create proposal
        address member = makeAddr("member");
        simpleDao.addMember(member);

        vm.prank(member);
        simpleDao.createProposal(makeAddr("recipient"), 10, "test");

        // First vote should succeed
        vm.prank(member);
        simpleDao.vote(0);

        // Second vote should fail
        vm.prank(member);
        vm.expectRevert(SimpleDAO.SimpleDAO__AlreadyVoted.selector);
        simpleDao.vote(0);
    }

    function test_executeProposalFailsIfNotOwner() public {
        address user = makeAddr("user");
        vm.prank(user);
        vm.expectRevert(SimpleDAO.SimpleDAO__NotOwner.selector);
        simpleDao.executeProposal(0);
    }

    function test_executeProposalFailsIfNotEnoughVotes() public {
        address member = makeAddr("member");
        simpleDao.addMember(member); // Add them as a member first

        address userA = makeAddr("userA");
        uint256 value = 10;
        string memory _reason = "test reason";

        vm.prank(member);
        simpleDao.createProposal(userA, value, _reason); // Create the proposal

        // Vote on the proposal
        vm.prank(member);
        simpleDao.vote(0);

        vm.expectRevert(SimpleDAO.SimpleDAO__NotEnoughVotes.selector);
        vm.prank(address(this));
        simpleDao.executeProposal(0); // Execute the proposal
    }

    function test_executeProposalFailsIfNotEnoughFund() public {
        address member = makeAddr("member");
        simpleDao.addMember(member); // Add them as a member first

        // Add a member2
        address member2 = makeAddr("member2");
        simpleDao.addMember(member2);

        address userA = makeAddr("userA");
        uint256 value = 10;
        string memory _reason = "test reason";

        vm.prank(member);
        simpleDao.createProposal(userA, value, _reason); // Create the proposal

        // Vote on the proposal
        vm.prank(member);
        simpleDao.vote(0);

        vm.prank(member2);
        simpleDao.vote(0);

        vm.expectRevert(SimpleDAO.SimpleDAO__NotEnoughFund.selector);
        vm.prank(address(this));
        simpleDao.executeProposal(0);
    }

    function test_executeProposalSuccess() public {
        address member = makeAddr("member");
        simpleDao.addMember(member); // Add them as a member first

        address userA = makeAddr("userA");
        uint256 value = 10;
        string memory _reason = "test reason";

        address member2 = makeAddr("member2");
        simpleDao.addMember(member2); // Add a member2

        vm.prank(member);
        simpleDao.createProposal(userA, value, _reason); // Create the proposal

        // Vote on the proposal
        vm.prank(member);
        simpleDao.vote(0);

        vm.prank(member2);
        simpleDao.vote(0);

        vm.deal(address(simpleDao), 100 ether); // Give the contract some ether

        // Execute the proposal
        vm.prank(address(this));
        simpleDao.executeProposal(0);
        assert(simpleDao.getProposal(0).executed == true);
        assertEq(userA.balance, value);
    }

    function test_executeProposalFailsIfAlreadyExecuted() public {
        address member = makeAddr("member");
        simpleDao.addMember(member); // Add them as a member first

        address userA = makeAddr("userA");
        uint256 value = 10;
        string memory _reason = "test reason";

        address member2 = makeAddr("member2");
        simpleDao.addMember(member2); // Add a member2

        vm.prank(member);
        simpleDao.createProposal(userA, value, _reason); // Create the proposal

        // Vote on the proposal
        vm.prank(member);
        simpleDao.vote(0);

        vm.prank(member2);
        simpleDao.vote(0);

        vm.deal(address(simpleDao), 100 ether); // Give the contract some ether

        // Execute the proposal
        vm.prank(address(this));
        simpleDao.executeProposal(0);

        vm.expectRevert(SimpleDAO.SimpleDAO__ProposalALreadyExecuted.selector);
        vm.prank(address(this));
        simpleDao.executeProposal(0);
    }
}
