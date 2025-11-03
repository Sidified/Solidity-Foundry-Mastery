//  SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

contract AllowList {
    error AllowList__NotOwner();
    error AllowList__NotOnAllowList();
    error AllowList__AlreadyMinted();
    error AllowList__IncorrectPayment();
    error AllowList__SoldOut();
    error AllowList__NoFundsToWithdraw();
    error AllowList__CallFailed();

    address public immutable i_owner;
    uint256 public constant ITEM_PRICE = 0.1 ether;
    uint256 public constant MAX_SUPPLY = 10;

    uint256 private s_totalSupply;
    mapping(address => bool) private s_AllowList;
    mapping(address => bool) private s_hasMinted;

    modifier onlyOwner() {
        if (msg.sender != i_owner) {
            revert AllowList__NotOwner();
        }
        _;
    }

    constructor() {
        i_owner = msg.sender;
    }

    function addToAllowList(address _address) public onlyOwner {
        s_AllowList[_address] = true;
    }

    function mint() public payable {
        if (s_totalSupply >= MAX_SUPPLY) {
            revert AllowList__SoldOut();
        }
        if (!s_AllowList[msg.sender]) {
            revert AllowList__NotOnAllowList();
        }
        if (s_hasMinted[msg.sender]) {
            revert AllowList__AlreadyMinted();
        }
        if (msg.value != ITEM_PRICE) {
            revert AllowList__IncorrectPayment();
        }
        s_hasMinted[msg.sender] = true;
        s_totalSupply++;
    }

    function withdraw() public onlyOwner {
        if (address(this).balance == 0) {
            revert AllowList__NoFundsToWithdraw();
        }

        (bool callSuccess, ) = payable(msg.sender).call{
            value: address(this).balance
        }("");

        if (!callSuccess) {
            revert AllowList__CallFailed();
        }
    }

    function getHasMinted(address _user) public view returns (bool) {
        return s_hasMinted[_user];
    }

    function getIsOnAllowList(address _user) public view returns (bool) {
        return s_AllowList[_user];
    }

    function getTotalSupply() public view returns (uint256) {
        return s_totalSupply;
    }
}
