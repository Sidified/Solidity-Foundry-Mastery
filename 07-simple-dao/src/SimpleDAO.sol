// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

contract SimpleDAO {
    address public immutable i_owner;
    mapping(address => bool) public s_members;
    Proposal[] private s_proposals;
    uint256 private s_nextProposalId;

    struct Proposal {
        uint256 id;
        address to;
        uint256 value;
        string reason;
        bool executed;
        uint256 votes;
    }

    mapping(uint256 => mapping(address => bool)) private s_hasVoted;

    event ProposalCreated(uint proposalId, address indexed creator);
    event VoteCast(uint proposalId, address indexed voter);
    event ProposalExecuted(uint proposalId);

    error SimpleDAO__NotOwner();
    error SimpleDAO__NotAMember();
    error SimpleDAO__NoProposalsYet();
    error SimpleDAO__AlreadyVoted();
    error SimpleDAO__ProposalALreadyExecuted();
    error SimpleDAO__NotEnoughVotes();
    error SimpleDAO__NotEnoughFund();
    error SimpleDAO__InvalidProposalId();

    constructor() {
        i_owner = msg.sender;
        s_members[msg.sender] = true;
    }

    receive() external payable {}

    modifier onlyOwner() {
        if (msg.sender != i_owner) {
            revert SimpleDAO__NotOwner();
        }
        _;
    }

    function addMember(address member) public onlyOwner {
        s_members[member] = true;
    }

    function createProposal(
        address _to,
        uint256 _value,
        string memory _reason
    ) public {
        if (s_members[msg.sender] == false) {
            revert SimpleDAO__NotAMember();
        }

        Proposal memory proposal = Proposal({
            id: s_nextProposalId,
            to: _to,
            value: _value,
            reason: _reason,
            executed: false,
            votes: 0
        });

        s_proposals.push(proposal);
        s_nextProposalId += 1;
        emit ProposalCreated(s_nextProposalId, msg.sender);
    }

    function vote(uint256 _proposalId) public {
        if (s_members[msg.sender] == false) {
            revert SimpleDAO__NotAMember();
        }

        if (s_proposals.length == 0) {
            revert SimpleDAO__NoProposalsYet();
        }

        if (s_hasVoted[_proposalId][msg.sender]) {
            revert SimpleDAO__AlreadyVoted();
        }

        s_proposals[_proposalId].votes += 1;
        emit VoteCast(_proposalId, msg.sender);

        s_hasVoted[_proposalId][msg.sender] = true;
    }

    function executeProposal(uint256 _proposalId) public onlyOwner {
        if (s_proposals.length == 0) {
            revert SimpleDAO__NoProposalsYet();
        }

        if (s_proposals[_proposalId].executed == true) {
            revert SimpleDAO__ProposalALreadyExecuted();
        }

        if (s_proposals[_proposalId].votes < 2) {
            revert SimpleDAO__NotEnoughVotes();
        }

        if (address(this).balance < s_proposals[_proposalId].value) {
            revert SimpleDAO__NotEnoughFund();
        }

        s_proposals[_proposalId].executed = true;

        (bool callSuccess, ) = s_proposals[_proposalId].to.call{
            value: s_proposals[_proposalId].value
        }("");
        require(callSuccess, "call failed");

        emit ProposalExecuted(_proposalId);
    }

    function getProposal(
        uint256 _proposalId
    ) public view returns (Proposal memory) {
        return s_proposals[_proposalId];
    }
}
