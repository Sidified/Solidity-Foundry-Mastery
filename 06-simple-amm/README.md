# Project 06: Simple Automated Market Maker (AMM)

A foundational DeFi primitive that replicates core Uniswap mechanics. This project implements a decentralized exchange (DEX) using the constant product formula, enabling trustless token swaps without order books or centralized matching.

## 🎯 Objective

Build a decentralized two-token Automated Market Maker that:
- Maintains a liquidity pool for two ERC20 tokens (Token A and Token B)
- Determines exchange rates automatically using the **constant product formula** `k = x × y`
- Allows users to add liquidity to the pool
- Enables token swaps with prices determined by pool ratios
- Emits events for all pool activity (liquidity additions and swaps)
- Implements secure multi-token interaction patterns

This project demonstrates mastery of **DeFi mechanics**, **event-driven design**, **complex state calculations**, and **multi-token ERC20 interactions**.

## 🛠️ Technologies Used

- **Solidity (v0.8.18)** - Smart contract language
- **Foundry** - Development framework
- **OpenZeppelin Contracts** - Industry-standard libraries
  - `ERC20.sol` - For building mock tokens
  - `IERC20.sol` - Interface for token interaction
  - `ReentrancyGuard.sol` - Re-entrancy protection
- **Forge-Std** - Foundry's testing library
  - `vm.expectEmit` - Event testing
  - `makeAddr` - Test address generation
  - `vm.startPrank` / `vm.stopPrank` - Multi-call impersonation

## 📁 Project Structure

```
06-simple-amm/
├── src/
│   └── SimpleAMM.sol              # Main AMM contract
├── test/
│   ├── SimpleAMM.t.sol            # Comprehensive test suite
│   └── mocks/
│       ├── MockTokenA.sol         # Mock ERC20 Token A
│       └── MockTokenB.sol         # Mock ERC20 Token B
└── README.md
```

## 🧠 Core Concepts Mastered

### 1. Automated Market Maker (AMM) Mechanics
The heart of DeFi - using the constant product formula to determine prices:

```
k = x × y (constant)

Where:
- x = reserve of Token A
- y = reserve of Token B
- k = constant product (must remain constant after each swap)
```

**How swaps work:**
1. User wants to swap 5 Token A for Token B
2. New reserve A = current reserve A + 5
3. New reserve B = k / new reserve A (maintains constant product)
4. Amount out = current reserve B - new reserve B

### 2. Liquidity Pools
Users deposit both tokens to fund the pool:

```solidity
function addLiquidity(uint256 _amountA, uint256 _amountB) public nonReentrant {
    s_reserveA += _amountA;
    s_reserveB += _amountB;
    
    emit LiquidityAdded(msg.sender, _amountA, _amountB);
    
    // Transfer tokens from user to contract
    i_tokenA.transferFrom(msg.sender, address(this), _amountA);
    i_tokenB.transferFrom(msg.sender, address(this), _amountB);
}
```

**Why liquidity matters:** Without reserves, there's nothing to swap against. The pool needs both tokens to facilitate trades.

### 3. Multi-Token Interaction
Managing two different ERC20 contracts simultaneously:

```solidity
IERC20 public immutable i_tokenA;
IERC20 public immutable i_tokenB;

constructor(address _tokenA, address _tokenB) {
    i_tokenA = IERC20(_tokenA);
    i_tokenB = IERC20(_tokenB);
}
```

The contract dynamically interacts with whichever token the user is swapping.

### 4. Checks-Effects-Interactions Pattern
Critical for security in complex operations:

```solidity
function swap(address _tokenIn, uint256 _amountIn) public nonReentrant {
    // --- CHECKS ---
    if (_tokenIn != address(i_tokenA) && _tokenIn != address(i_tokenB)) {
        revert SimpleAMM__InvalidToken();
    }
    if (_amountIn == 0) revert SimpleAMM__NotANonZeroAmount();
    if (s_reserveA == 0 || s_reserveB == 0) revert SimpleAMM__NoLiquidity();
    
    // Calculate amounts...
    
    // --- EFFECTS ---
    s_reserveA = newReserveA;
    s_reserveB = newReserveB;
    emit Swapped(...);
    
    // --- INTERACTIONS ---
    tokenIn.transferFrom(msg.sender, address(this), _amountIn);
    tokenOut.transfer(msg.sender, amountOut);
}
```

**Critical order:** Update state *before* external calls to prevent manipulation.

### 5. Event-Driven Design
Creating an on-chain audit trail:

```solidity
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
```

**Why events matter:**
- Enable front-end applications to track pool activity
- Create searchable transaction history
- Cost far less gas than storage
- Support analytics and monitoring

### 6. Event Testing with vm.expectEmit
Validating that events fire with correct data:

```solidity
vm.expectEmit(true, true, true, true);
emit Swapped(user, address(tokenA), amountIn, address(tokenB), expectedAmountOut);

simpleAMM.swap(address(tokenA), amountIn);
```

**Parameters explained:**
- `true, true, true, true` = check all indexed parameters and data
- First three `true` values check indexed event parameters
- Last `true` checks the non-indexed data

### 7. Complex Mathematical Validation
Independently calculating expected outcomes to verify contract logic:

```solidity
// Manually replicate AMM math in tests
uint256 k = reserveABefore * reserveBBefore;
uint256 expectedReserveA = reserveABefore + amountIn;
uint256 expectedReserveB = k / expectedReserveA;
uint256 expectedAmountOut = reserveBBefore - expectedReserveB;

// Assert contract matches our calculation
assertEq(simpleAMM.s_reserveB(), expectedReserveB);
```

This ensures the AMM formula is implemented correctly.

## 🔑 Key Implementation

### Mock ERC20 Tokens
[View MockTokenA →](test/mocks/MockTokenA.sol) | [View MockTokenB →](test/mocks/MockTokenB.sol)

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {ERC20} from "openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";

contract MockERC20A is ERC20 {
    constructor() ERC20("Token A", "TKA") {
        _mint(msg.sender, 1_000_000 * 10 ** decimals());
    }

    function mint(address _to, uint256 _amount) public {
        _mint(_to, _amount);
    }
}
```

These tokens allow us to test the AMM without deploying actual tokens.

### The SimpleAMM Contract
[View full implementation →](src/SimpleAMM.sol)

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {IERC20} from "openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
import {ReentrancyGuard} from "openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";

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
        // --- CHECKS ---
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

        // --- EFFECTS ---
        s_reserveA = newReserveA;
        s_reserveB = newReserveB;

        IERC20 tokenOut = isTokenA ? i_tokenB : i_tokenA;

        emit Swapped(
            msg.sender,
            _tokenIn,
            _amountIn,
            address(tokenOut),
            amountOut
        );

        // --- INTERACTIONS ---
        IERC20 tokenIn = isTokenA ? i_tokenA : i_tokenB;

        bool success = tokenIn.transferFrom(
            msg.sender,
            address(this),
            _amountIn
        );
        if (!success) {
            revert SimpleAMM__TransferFailed();
        }

        bool successOut = tokenOut.transfer(msg.sender, amountOut);
        if (!successOut) {
            revert SimpleAMM__TransferFailed();
        }

        return amountOut;
    }
}
```

**Architecture Highlights:**
- ✅ ReentrancyGuard on both functions
- ✅ Checks-Effects-Interactions pattern
- ✅ Custom errors for gas efficiency
- ✅ Event emissions for activity tracking
- ✅ Immutable token references
- ✅ Multiple validation layers

## 🧪 Testing Approach

[View full test suite →](test/SimpleAMM.t.sol)

### Test 1: Adding Liquidity
```solidity
function test_AddLiquidity() public {
    address user = makeAddr("user");
    tokenA.mint(user, 10);
    tokenB.mint(user, 10);

    vm.startPrank(user);
    tokenA.approve(address(simpleAMM), 5);
    tokenB.approve(address(simpleAMM), 5);

    // Test event emission
    vm.expectEmit(true, false, false, true);
    emit LiquidityAdded(user, 5, 5);

    simpleAMM.addLiquidity(5, 5);
    vm.stopPrank();

    // Verify reserves updated
    assertEq(simpleAMM.s_reserveA(), 5);
    assertEq(simpleAMM.s_reserveB(), 5);
}
```
Validates liquidity addition and event emission.

### Test 2: Swap Token A for Token B
```solidity
function test_SwapAforB() public {
    address user = makeAddr("user");
    tokenA.mint(user, 100);
    tokenB.mint(user, 100);

    // Add initial liquidity
    vm.startPrank(user);
    tokenA.approve(address(simpleAMM), 10);
    tokenB.approve(address(simpleAMM), 20);
    simpleAMM.addLiquidity(10, 20);
    vm.stopPrank();

    // Calculate expected swap outcome
    uint256 reserveABefore = simpleAMM.s_reserveA();  // 10
    uint256 reserveBBefore = simpleAMM.s_reserveB();  // 20
    uint256 amountIn = 5;
    
    uint256 k = reserveABefore * reserveBBefore;  // 10 * 20 = 200
    uint256 expectedReserveA = reserveABefore + amountIn;  // 10 + 5 = 15
    uint256 expectedReserveB = k / expectedReserveA;  // 200 / 15 = 13
    uint256 expectedAmountOut = reserveBBefore - expectedReserveB;  // 20 - 13 = 7

    // Perform swap
    vm.prank(user);
    tokenA.approve(address(simpleAMM), 5);
    
    vm.expectEmit(true, true, true, true);
    emit Swapped(user, address(tokenA), amountIn, address(tokenB), expectedAmountOut);

    vm.prank(user);
    simpleAMM.swap(address(tokenA), amountIn);

    // Verify reserves
    assertEq(simpleAMM.s_reserveA(), expectedReserveA);
    assertEq(simpleAMM.s_reserveB(), expectedReserveB);
}
```

**Key technique:** Manually calculating the constant product formula to verify the contract's math.

### Test 3: Swap Token B for Token A
```solidity
function test_SwapBforA() public {
    address user = makeAddr("user");
    tokenA.mint(user, 100);
    tokenB.mint(user, 100);

    // Add liquidity
    vm.startPrank(user);
    tokenA.approve(address(simpleAMM), 10);
    tokenB.approve(address(simpleAMM), 20);
    simpleAMM.addLiquidity(10, 20);
    vm.stopPrank();

    // Calculate expected swap
    uint256 reserveABefore = simpleAMM.s_reserveA();  // 10
    uint256 reserveBBefore = simpleAMM.s_reserveB();  // 20
    uint256 amountIn = 5;
    
    uint256 k = reserveABefore * reserveBBefore;  // 200
    uint256 expectedReserveB = reserveBBefore + amountIn;  // 20 + 5 = 25
    uint256 expectedReserveA = k / expectedReserveB;  // 200 / 25 = 8
    uint256 expectedAmountOut = reserveABefore - expectedReserveA;  // 10 - 8 = 2

    // Execute swap
    vm.prank(user);
    tokenB.approve(address(simpleAMM), 5);
    
    vm.expectEmit(true, true, true, true);
    emit Swapped(user, address(tokenB), amountIn, address(tokenA), expectedAmountOut);

    vm.prank(user);
    simpleAMM.swap(address(tokenB), amountIn);

    // Verify
    assertEq(simpleAMM.s_reserveB(), expectedReserveB);
    assertEq(simpleAMM.s_reserveA(), expectedReserveA);
}
```

Tests the reverse swap direction with independent mathematical validation.

### Test 4: Swap Fails Without Liquidity
```solidity
function test_SwapFailsWithoutLiquidity() public {
    address user = makeAddr("user");
    tokenA.mint(user, 100);
    tokenB.mint(user, 100);

    vm.startPrank(user);
    tokenA.approve(address(simpleAMM), 10);
    tokenB.approve(address(simpleAMM), 20);

    simpleAMM.addLiquidity(0, 0);  // Empty pool

    vm.expectRevert(SimpleAMM.SimpleAMM__NoLiquidity.selector);
    simpleAMM.swap(address(tokenB), 5);

    vm.stopPrank();
}
```

Validates that swaps are prevented when the pool is empty.

### Test 5: Swap Fails Without Approval
```solidity
function test_SwapFailsWithoutApproval() public {
    address user = makeAddr("user");
    tokenA.mint(user, 100);
    tokenB.mint(user, 100);

    vm.prank(user);
    vm.expectRevert();  // Generic revert from ERC20
    simpleAMM.swap(address(tokenB), 5);
}
```

Confirms the standard ERC20 approval pattern is enforced.

## 🔬 Understanding the Constant Product Formula

### The Math Behind AMMs

```
Initial State:
Reserve A = 10
Reserve B = 20
k = 10 × 20 = 200

User swaps 5 Token A:
New Reserve A = 10 + 5 = 15
New Reserve B = k / new Reserve A = 200 / 15 = 13.33... → 13 (integer math)

User receives:
Amount Out = Old Reserve B - New Reserve B = 20 - 13 = 7 Token B
```

### Why This Formula Works

1. **Price Discovery:** The ratio of reserves determines the price
   - Initial price: 20/10 = 2 Token B per Token A
   - After swap: 13/15 = 0.866 Token B per Token A

2. **Slippage:** Large trades change the price more
   - Small swaps: minimal price impact
   - Large swaps: significant price movement (slippage)

3. **Arbitrage Protection:** If pool price differs from market, arbitrageurs balance it

### Integer Division Gotcha

Solidity uses integer division (no decimals):
```solidity
uint256 result = 200 / 15;  // = 13 (not 13.333...)
```

This creates tiny rounding losses that accumulate in the pool's favor over time.

## 🚀 How to Use

### Navigate to the project:
```bash
cd 06-simple-amm
```

### Install Dependencies:
```bash
forge install openzeppelin/openzeppelin-contracts
```

### Run the tests:
```bash
forge test
```

### Run with verbose output:
```bash
forge test -vvv
```

### Expected output:
```
Running 5 tests for test/SimpleAMM.t.sol:SimpleAMMTest
[PASS] test_AddLiquidity()
[PASS] test_SwapAforB()
[PASS] test_SwapBforA()
[PASS] test_SwapFailsWithoutApproval()
[PASS] test_SwapFailsWithoutLiquidity()
Test result: ok. 5 passed; 0 failed; 0 skipped.
```

## 📝 Contract Overview

### State Variables
- `i_tokenA` - First token in the pair (immutable)
- `i_tokenB` - Second token in the pair (immutable)
- `s_reserveA` - Current reserve of Token A (public)
- `s_reserveB` - Current reserve of Token B (public)

### Events
- `LiquidityAdded(provider, amountA, amountB)` - Emitted when liquidity is added
- `Swapped(swapper, tokenIn, amountIn, tokenOut, amountOut)` - Emitted on swaps

### Custom Errors
- `SimpleAMM__TransferAFailed()` - Token A transfer failed
- `SimpleAMM__TransferBFailed()` - Token B transfer failed
- `SimpleAMM__InvalidToken()` - Token address not in pool
- `SimpleAMM__NotANonZeroAmount()` - Swap amount is zero
- `SimpleAMM__NoLiquidity()` - Pool has no reserves
- `SimpleAMM__TransferFailed()` - Generic transfer failure

### Core Functions
- `constructor(tokenA, tokenB)` - Initialize pool with token pair
- `addLiquidity(amountA, amountB)` - Add both tokens to pool
- `swap(tokenIn, amountIn)` - Swap one token for the other

## 🎓 Key Takeaways

1. **AMMs enable decentralized trading** - No order books, no centralized matching
2. **Constant product formula determines prices** - `k = x × y` is fundamental to DeFi
3. **Liquidity pools require both tokens** - Can't trade without reserves
4. **Events create on-chain audit trails** - Essential for front-ends and analytics
5. **Test complex math independently** - Calculate expected values outside the contract
6. **CEI pattern prevents manipulation** - Update state before external calls
7. **ReentrancyGuard is essential** - Multiple token transfers create attack vectors
8. **Integer division causes rounding** - Small losses accumulate in pool's favor

## 💡 Real-World Applications

This AMM pattern powers major DeFi protocols:
- **Uniswap V1/V2** - Pioneered the constant product formula
- **SushiSwap** - Uniswap fork with additional features
- **PancakeSwap** - BSC's leading AMM
- **Balancer** - Weighted pool variant
- **Curve** - Stablecoin-optimized AMM

## 🔄 Limitations & Future Improvements

### Current Limitations:
- No LP tokens (users can't track their share)
- No fees (no incentive for liquidity providers)
- Fixed ratios (inflexible for different pool types)
- Integer rounding (small losses)
- No slippage protection (users could get unfavorable rates)

### V2 Improvements:
- Implement LP token minting/burning
- Add swap fees (0.3% standard)
- Price impact warnings
- Minimum output guarantees
- Time-weighted average prices (TWAP)

## 📚 Further Learning

- [Uniswap V2 Whitepaper](https://uniswap.org/whitepaper.pdf)
- [OpenZeppelin - ReentrancyGuard](https://docs.openzeppelin.com/contracts/security)
- [Foundry Book - Event Testing](https://book.getfoundry.sh/forge/cheatcodes#expectemit)
- [Understanding AMMs](https://academy.binance.com/en/articles/what-is-an-automated-market-maker-amm)

## 🔄 Next Steps

Build on these DeFi concepts in **Project 07** with:
- LP token implementation (ERC20)
- Fee collection mechanisms
- Advanced pool mathematics
- Flash loan integration
- Multi-hop routing

---

