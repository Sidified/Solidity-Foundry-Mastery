// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {IERC20} from "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
import {ReentrancyGuard} from "../lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";

contract SimpleAMM is ReentrancyGuard {
    event LiquidityAdded(
        address indexed provider,
        uint256 amountA,
        uint256 amountB
    );
    event Swapped(
        address indexed swapper,
        address indexed tokenIn,
        uint256 amountIn,
        address indexed tokenOut,
        uint256 amountOut
    );

    IERC20 public immutable i_tokenA;
    IERC20 public immutable i_tokenB;
    uint256 public s_reserveA;
    uint256 public s_reserveB;

    error SimpleAMM__TransferAFailed();
    error SimpleAMM__TransferBFailed();
    error SimpleAMM__InvalidToken();
    error SimpleAMM__NotANonZeroAmount();
    error SimpleAMM__NoLiquidity();
    error SimpleAMM__TransferFailed();

    constructor(address _tokenA, address _tokenB) {
        i_tokenA = IERC20(_tokenA);
        i_tokenB = IERC20(_tokenB);
    }

    function addLiquidity(
        uint256 _amountA,
        uint256 _amountB
    ) public nonReentrant {
        s_reserveA += _amountA;
        s_reserveB += _amountB;

        emit LiquidityAdded(msg.sender, _amountA, _amountB);

        bool successA = i_tokenA.transferFrom(
            msg.sender,
            address(this),
            _amountA
        );
        if (!successA) {
            revert SimpleAMM__TransferAFailed();
        }
        bool successB = i_tokenB.transferFrom(
            msg.sender,
            address(this),
            _amountB
        );
        if (!successB) {
            revert SimpleAMM__TransferBFailed();
        }
    }

    function swap(
        address _tokenIn,
        uint256 _amountIn
    ) public nonReentrant returns (uint256 amountOut) {
        //  Prevents reentrancy

        // ═══════════════════════════════════════════════════════
        // CHECKS - Validate all conditions
        // ═══════════════════════════════════════════════════════
        if (_tokenIn != address(i_tokenA) && _tokenIn != address(i_tokenB)) {
            revert SimpleAMM__InvalidToken();
        }

        if (_amountIn == 0) {
            revert SimpleAMM__NotANonZeroAmount();
        }

        if (s_reserveA == 0 || s_reserveB == 0) {
            revert SimpleAMM__NoLiquidity();
        }

        bool isTokenA = _tokenIn == address(i_tokenA);
        uint256 k = s_reserveA * s_reserveB;

        // Calculate the output amount and new reserves
        uint256 newReserveA;
        uint256 newReserveB;

        if (isTokenA) {
            // Swapping Token A for Token B
            newReserveA = s_reserveA + _amountIn;
            newReserveB = k / newReserveA;
            amountOut = s_reserveB - newReserveB;
        } else {
            // Swapping Token B for Token A
            newReserveB = s_reserveB + _amountIn;
            newReserveA = k / newReserveB;
            amountOut = s_reserveA - newReserveA;
        }

        // ═══════════════════════════════════════════════════════
        // EFFECTS - Update state BEFORE external calls
        // ═══════════════════════════════════════════════════════
        s_reserveA = newReserveA;
        s_reserveB = newReserveB;

        // Determine token addresses for the event
        IERC20 tokenOut = isTokenA ? i_tokenB : i_tokenA;

        // Emit event (before interactions)
        emit Swapped(
            msg.sender,
            _tokenIn,
            _amountIn,
            address(tokenOut),
            amountOut
        );

        // ═══════════════════════════════════════════════════════
        // INTERACTIONS - External calls LAST
        // ═══════════════════════════════════════════════════════
        IERC20 tokenIn = isTokenA ? i_tokenA : i_tokenB;

        // Transfer tokenIn from user to contract
        bool success = tokenIn.transferFrom(
            msg.sender,
            address(this),
            _amountIn
        );
        if (!success) {
            revert SimpleAMM__TransferFailed();
        }

        // Transfer tokenOut from contract to user
        bool successOut = tokenOut.transfer(msg.sender, amountOut);
        if (!successOut) {
            revert SimpleAMM__TransferFailed();
        }

        return amountOut;
    }
}
