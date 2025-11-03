# Project 03: The Funder Registry

A crowdfunding-style smart contract that tracks multiple funders and their contributions. This project introduces advanced data structure patterns, secure state management, and the interplay between mappings and arrays for efficient on-chain data storage.

## 🎯 Objective

Build a `FunderRegistry` contract that:
- Accepts ETH contributions from multiple users
- Maintains a permanent record of each unique funder
- Tracks cumulative contributions per address
- Allows the owner to withdraw all funds and reset state for new rounds
- Implements gas-efficient lookups using mappings
- Provides controlled access to private state through getter functions

## 🛠️ Technologies Used

- **Solidity (v0.8.18)** - Smart contract language
- **Foundry** - Development framework
- **Forge-Std** - Foundry's testing library
  - `Test` - Base test contract
  - `console` - Logging utilities
  - `assert` - Assertion helpers
  - `vm.prank` / `vm.startPrank` / `vm.stopPrank` - Address impersonation
  - `vm.deal` - ETH balance manipulation
  - `makeAddr` - Generate test addresses

## 📁 Project Structure

```
03-funder-registry/
├── src/
│   └── FunderRegistry.sol         # Main funding registry contract
├── test/
│   └── FunderRegistry.t.sol       # Comprehensive test suite
└── README.md
```

## 🧠 Core Concepts Mastered

### 1. Private State Variables
Declaring state as `private` follows security and gas optimization best practices:

```solidity
mapping(address => uint256) private s_addressToAmountFunded;
address[] private s_funders;
```

**Why private?**
- Prevents external contracts from directly modifying state
- Enforces controlled access through getter functions
- Reduces attack surface
- Saves gas (public variables auto-generate getter functions)

### 2. Explicit Getter Functions
Providing controlled, read-only access to private state:

```solidity
function getAmountFunded(address _funder) public view returns (uint256) {
    return s_addressToAmountFunded[_funder];
}
```

This pattern gives you complete control over how data is accessed and what computations happen during reads.

### 3. Mappings for O(1) Lookups
Using `mapping(address => uint256)` for instant contribution lookups:

```solidity
s_addressToAmountFunded[msg.sender] += msg.value;
```

**Performance advantage:** O(1) constant-time lookup vs. O(n) linear search in arrays. Critical for gas efficiency with many funders.

### 4. Parallel Data Structures Pattern
Combining mappings and arrays to get the best of both worlds:

```solidity
mapping(address => uint256) private s_addressToAmountFunded;  // Fast lookups
address[] private s_funders;                                   // Iteration capability
```

**The trade-off:**
- **Mapping:** Can't iterate, but instant lookups
- **Array:** Can iterate, but slow searches
- **Together:** Fast lookups + ability to loop through all funders

### 5. Conditional Array Logic
Preventing duplicate entries in the funders array:

```solidity
if (s_addressToAmountFunded[msg.sender] == 0) {
    s_funders.push(msg.sender);  // Only add on first donation
}
s_addressToAmountFunded[msg.sender] += msg.value;
```

**Why this works:** If the mapping value is 0, this is their first donation. Subsequent donations just increment the existing mapping value.

### 6. Secure State Reset Pattern
A three-step process for complete state cleanup:

```solidity
// Step 1: Reset mapping using array
for (uint256 i = 0; i < s_funders.length; i++) {
    s_addressToAmountFunded[s_funders[i]] = 0;
}

// Step 2: Clear array
s_funders = new address[](0);

// Step 3: Transfer funds
(bool success, ) = msg.sender.call{value: address(this).balance}("");
require(success, "Transfer failed");
```

**Why this order matters:**
1. Must use array to know which mapping keys to reset
2. Can't iterate mapping directly (not possible in Solidity)
3. Clear array after using it for lookups

### 7. Multi-User Test Simulation
Creating realistic test scenarios with multiple distinct users:

```solidity
address funder1 = makeAddr("funder1");
vm.deal(funder1, 100);
vm.prank(funder1);
funderRegistry.fund{value: 100}();
```

## 🔑 Key Implementation

### The FunderRegistry Contract
[View full implementation →](src/FunderRegistry.sol)

```solidity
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

        // Only add to array if this is first-time funding
        if (s_addressToAmountFunded[msg.sender] == 0) {
            s_funders.push(msg.sender);
        }
        s_addressToAmountFunded[msg.sender] += msg.value;
    }

    function withdraw() public {
        require(msg.sender == i_owner, "Only the owner can withdraw funds");

        // Reset mapping using funders array
        for (uint256 i = 0; i < s_funders.length; i++) {
            address funder = s_funders[i];
            s_addressToAmountFunded[funder] = 0;
        }

        // Clear the array
        s_funders = new address[](0);

        // Transfer funds
        (bool callSuccess, ) = msg.sender.call{value: address(this).balance}("");
        require(callSuccess, "Failed to send funds to owner");
    }

    /* Getter Functions */

    function getAmountFunded(address _funder) public view returns (uint256) {
        return s_addressToAmountFunded[_funder];
    }

    function getFunder(uint256 _index) public view returns (address) {
        return s_funders[_index];
    }

    function getFundersArrayLength() public view returns (uint256) {
        return s_funders.length;
    }
}
```

**Architecture Highlights:**
- ✅ Private state with explicit getters
- ✅ Dual data structure (mapping + array)
- ✅ Conditional array updates
- ✅ Complete state reset on withdrawal
- ✅ Immutable owner for gas efficiency

## 🧪 Testing Approach

[View full test suite →](test/FunderRegistry.t.sol)

### Test 1: Mapping Updates Correctly
```solidity
function testFundUpdatesMapping() public {
    vm.prank(msg.sender);
    funderRegistry.fund{value: 100}();
    assert(funderRegistry.getAmountFunded(msg.sender) == 100);
}
```
Validates that contributions are properly recorded in the mapping.

### Test 2: Prevents Duplicate Array Entries
```solidity
function testFundAddsFunderOnlyOnce() public {
    address funder1 = makeAddr("funder1");
    vm.deal(funder1, 200);
    vm.startPrank(funder1);

    funderRegistry.fund{value: 100}();
    funderRegistry.fund{value: 100}();  // Second donation

    vm.stopPrank();

    assert(funderRegistry.getFundersArrayLength() == 1);
    assert(funderRegistry.getAmountFunded(funder1) == 200);
}
```
**Key validation:** Array has only 1 entry despite 2 donations, but mapping correctly shows 200 total.

**New cheatcode:** `vm.startPrank()` / `vm.stopPrank()` allows multiple consecutive calls from the same address without repeated `vm.prank()` calls.

### Test 3: Complete Withdrawal Cycle
```solidity
function testWithdrawResetsData() public {
    // Funder 1 contributes
    address funder1 = makeAddr("funder1");
    vm.deal(funder1, 100);
    vm.prank(funder1);
    funderRegistry.fund{value: 100}();

    // Funder 2 contributes
    address funder2 = makeAddr("funder2");
    vm.deal(funder2, 100);
    vm.prank(funder2);
    funderRegistry.fund{value: 100}();

    // Owner withdraws and resets
    vm.prank(address(this));
    funderRegistry.withdraw();

    // Verify complete state reset
    assert(funderRegistry.getFundersArrayLength() == 0);
    assert(funderRegistry.getAmountFunded(funder1) == 0);
    assert(funderRegistry.getAmountFunded(funder2) == 0);
}
```
Tests the complete funding cycle: multiple funders → withdrawal → state reset.

### Test Contract Receives ETH
```solidity
receive() external payable {}
```
Reinforces the lesson from Project 02: test contracts must accept ETH transfers.

## 🔬 Data Structure Design Decisions

### Why Not Just Use an Array?
```solidity
// ❌ Inefficient approach
address[] funders;
uint256[] amounts;

// To find a funder's total, we'd need:
for (uint256 i = 0; i < funders.length; i++) {
    if (funders[i] == targetAddress) {
        return amounts[i];  // O(n) lookup - expensive!
    }
}
```

### Why Not Just Use a Mapping?
```solidity
// ❌ Can't iterate
mapping(address => uint256) contributions;

// Impossible to do:
for (each address in contributions) {  // Not possible in Solidity!
    // reset or iterate
}
```

### The Optimal Solution
```solidity
// ✅ Best of both worlds
mapping(address => uint256) private s_addressToAmountFunded;  // O(1) lookups
address[] private s_funders;                                   // Iteration for resets
```

**Gas efficiency:**
- Reading a funder's balance: ~2,100 gas (mapping lookup)
- Without mapping: ~100,000+ gas for 50 funders (linear search)

## 🚀 How to Use

### Navigate to the project:
```bash
cd 03-funder-registry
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
Running 3 tests for test/FunderRegistry.t.sol:FunderRegistryTest
[PASS] testFundAddsFunderOnlyOnce()
[PASS] testFundUpdatesMapping()
[PASS] testWithdrawResetsData()
Test result: ok. 3 passed; 0 failed; 0 skipped.
```

## 📝 Contract Overview

### State Variables
- `i_owner` - Contract owner (immutable)
- `s_addressToAmountFunded` - Mapping of funder addresses to total contributions (private)
- `s_funders` - Array of unique funder addresses (private)

### Core Functions
- `constructor()` - Sets deployer as immutable owner
- `fund()` - Accept ETH and update funder records (payable)
- `withdraw()` - Transfer all funds to owner and reset state (owner-only)

### Getter Functions
- `getAmountFunded(address)` - Returns total contributed by an address
- `getFunder(uint256)` - Returns funder address at given array index
- `getFundersArrayLength()` - Returns total number of unique funders

## 🎓 Key Takeaways

1. **Private state with getters** - Better security and gas optimization than public variables
2. **Mappings for lookups** - O(1) performance critical for gas efficiency
3. **Arrays for iteration** - Can't iterate mappings, need arrays for state resets
4. **Parallel data structures** - Combining mapping + array gives best of both worlds
5. **Conditional logic prevents duplicates** - Check before pushing to arrays
6. **State reset patterns** - Use array to know which mapping keys to reset
7. **Multi-user testing** - `makeAddr()`, `vm.deal()`, and `vm.prank()` simulate realistic scenarios
8. **vm.startPrank() / vm.stopPrank()** - Efficient for multiple consecutive calls from same address

## 💡 Real-World Applications

This pattern is fundamental to many DeFi protocols:
- **Crowdfunding platforms** (Kickstarter-style contracts)
- **Staking contracts** (tracking staker balances)
- **DAO contributions** (tracking member investments)
- **Token sales / ICOs** (tracking purchaser allocations)
- **Liquidity pools** (tracking provider contributions)

## 📚 Further Learning

- [Solidity Documentation - Mappings](https://docs.soliditylang.org/en/latest/types.html#mapping-types)
- [Solidity Documentation - Arrays](https://docs.soliditylang.org/en/latest/types.html#arrays)
- [Foundry Book - Cheatcodes](https://book.getfoundry.sh/forge/cheatcodes)
- [Gas Optimization Patterns](https://www.alchemy.com/overviews/solidity-gas-optimization)

---