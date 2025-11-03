// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {SimpleAMM} from "../src/SimpleAMM.sol";
import {IERC20} from "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
import {MockERC20A} from "./mocks/MockTokenA.sol";
import {MockERC20B} from "./mocks/MockTokenB.sol";

contract SimpleAMMTest is Test {
    MockERC20A tokenA;
    MockERC20B tokenB;
    SimpleAMM simpleAMM;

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

    function setUp() public {
        tokenA = new MockERC20A();
        tokenB = new MockERC20B();
        simpleAMM = new SimpleAMM(address(tokenA), address(tokenB));
    }

    function test_AddLiquidity() public {
        address user = makeAddr("user");
        tokenA.mint(user, 10);
        tokenB.mint(user, 10);

        vm.startPrank(user);
        tokenA.approve(address(simpleAMM), 5);

        tokenB.approve(address(simpleAMM), 5);

        vm.expectEmit(true, false, false, true);
        emit LiquidityAdded(user, 5, 5);

        simpleAMM.addLiquidity(5, 5);

        vm.stopPrank();

        console.log("reserveA: ", simpleAMM.s_reserveA());
        console.log("reserveB: ", simpleAMM.s_reserveB());

        assert(simpleAMM.s_reserveA() == 5);
        assert(simpleAMM.s_reserveB() == 5);
    }

    function test_SwapAforB() public {
        address user = makeAddr("user");

        tokenA.mint(user, 100);
        tokenB.mint(user, 100);

        vm.startPrank(user);
        tokenA.approve(address(simpleAMM), 10);

        tokenB.approve(address(simpleAMM), 20);

        simpleAMM.addLiquidity(10, 20);

        vm.stopPrank();

        // Get current reserves (before swap)
        uint256 reserveABefore = simpleAMM.s_reserveA(); // 10
        uint256 reserveBBefore = simpleAMM.s_reserveB(); // 20

        uint256 amountIn = 5;

        // Calculate constant product
        uint256 k = reserveABefore * reserveBBefore; // 10 * 20 = 200

        // Calculate new reserves
        uint256 expectedReserveA = reserveABefore + amountIn; // 10 + 5 = 15
        uint256 expectedReserveB = k / expectedReserveA; // 200 / 15 = 13

        // Calculate amount out
        uint256 expectedAmountOut = reserveBBefore - expectedReserveB; // 20 - 13 = 7

        // ═══════════════════════════════════════════════════════
        // APPROVE AND TEST EVENT
        // ═══════════════════════════════════════════════════════

        vm.prank(user);
        tokenA.approve(address(simpleAMM), 5);

        vm.expectEmit(true, true, true, true);
        emit Swapped(
            user,
            address(tokenA),
            amountIn,
            address(tokenB),
            expectedAmountOut
        );

        vm.prank(user);
        simpleAMM.swap(address(tokenA), amountIn);

        // ═══════════════════════════════════════════════════════
        // ASSERT RESERVES UPDATED CORRECTLY
        // ═══════════════════════════════════════════════════════

        assertEq(
            simpleAMM.s_reserveA(),
            expectedReserveA,
            "Reserve A should be 15"
        );
        assertEq(
            simpleAMM.s_reserveB(),
            expectedReserveB,
            "Reserve B should be 13"
        );

        // Bonus: Check user received the correct amount
        assertEq(
            tokenB.balanceOf(user),
            80 + expectedAmountOut,
            "User should have received tokenB"
        );
        // User started with 100, gave 20 for liquidity (80 left), then received expectedAmountOut
    }

    function test_SwapBforA() public {
        address user = makeAddr("user");

        tokenA.mint(user, 100);
        tokenB.mint(user, 100);

        vm.startPrank(user);
        tokenA.approve(address(simpleAMM), 10);

        tokenB.approve(address(simpleAMM), 20);

        simpleAMM.addLiquidity(10, 20);

        vm.stopPrank();

        // Get current reserves (before swap)
        uint256 reserveABefore = simpleAMM.s_reserveA(); // 10
        uint256 reserveBBefore = simpleAMM.s_reserveB(); // 20

        uint256 amountIn = 5;

        // Calculate constant product
        uint256 k = reserveABefore * reserveBBefore; // 10 * 20 = 200

        // Calculate new reserves
        uint256 expectedReserveB = reserveBBefore + amountIn; // 20 + 5 = 25
        uint256 expectedReserveA = k / expectedReserveB; // 200 / 25 = 8

        // Calculate amount out
        uint256 expectedAmountOut = reserveABefore - expectedReserveA; // 10 - 8 = 2

        // ═══════════════════════════════════════════════════════
        // APPROVE AND TEST EVENT
        // ═══════════════════════════════════════════════════════

        vm.prank(user);
        tokenB.approve(address(simpleAMM), 5);

        vm.expectEmit(true, true, true, true);
        emit Swapped(
            user,
            address(tokenB),
            amountIn,
            address(tokenA),
            expectedAmountOut
        );

        vm.prank(user);
        simpleAMM.swap(address(tokenB), amountIn);

        // ═══════════════════════════════════════════════════════
        // ASSERT RESERVES UPDATED CORRECTLY
        // ═══════════════════════════════════════════════════════

        assertEq(
            simpleAMM.s_reserveB(),
            expectedReserveB,
            "Reserve B should be 25"
        );
        assertEq(
            simpleAMM.s_reserveA(),
            expectedReserveA,
            "Reserve A should be 8"
        );

        // Bonus: Check user received the correct amount
        assertEq(
            tokenA.balanceOf(user),
            90 + expectedAmountOut,
            "User should have received tokenA"
        );
        // User started with 100, gave 10 for liquidity (90 left), then received expectedAmountOut
    }

    function test_SwapFailsWithoutLiquidity() public {
        address user = makeAddr("user");

        tokenA.mint(user, 100);
        tokenB.mint(user, 100);

        vm.startPrank(user);
        tokenA.approve(address(simpleAMM), 10);

        tokenB.approve(address(simpleAMM), 20);

        simpleAMM.addLiquidity(0, 0);

        vm.expectRevert(SimpleAMM.SimpleAMM__NoLiquidity.selector);
        simpleAMM.swap(address(tokenB), 5);

        vm.stopPrank();
    }

    function test_SwapFailsWithoutApproval() public {
        address user = makeAddr("user");

        tokenA.mint(user, 100);
        tokenB.mint(user, 100);

        vm.prank(user);
        vm.expectRevert();
        simpleAMM.swap(address(tokenB), 5);
    }
}
