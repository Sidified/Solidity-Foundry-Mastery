// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {ReentrancyGuard} from "../lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";
import {IERC20} from "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";

contract VendingMachine is ReentrancyGuard {
    address public immutable i_owner;
    IERC20 public immutable i_acceptedToken;
    uint256 public constant ITEM_PRICE = 1 ether;
    uint256 private s_itemSold;

    error VendingMachine__NotOwner();
    error VendingMachine__TransferFailed();
    error VendingMachine__NoFundsToWithdraw();
    error VendingMachine__InvalidToken();

    constructor(address _tokenAddress) {
        if (_tokenAddress == address(0)) {
            revert VendingMachine__InvalidToken();
        }
        i_owner = msg.sender;
        i_acceptedToken = IERC20(_tokenAddress);
    }

    function purchaseItem() public nonReentrant {
        bool success = i_acceptedToken.transferFrom(
            msg.sender,
            address(this),
            ITEM_PRICE
        );
        if (!success) {
            revert VendingMachine__TransferFailed();
        }
        s_itemSold += 1;
    }

    function withdraw() public onlyOwner nonReentrant {
        uint256 contractTokenBalance = i_acceptedToken.balanceOf(address(this));

        if (contractTokenBalance == 0) {
            revert VendingMachine__NoFundsToWithdraw();
        }

        bool success = i_acceptedToken.transfer(
            msg.sender,
            contractTokenBalance
        );
        if (!success) {
            revert VendingMachine__TransferFailed();
        }
    }

    function getItemsSold() public view returns (uint256) {
        return s_itemSold;
    }

    modifier onlyOwner() {
        if (msg.sender != i_owner) {
            revert VendingMachine__NotOwner();
        }
        _;
    }
}
