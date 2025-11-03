# Project 02: Owner-Only Piggy Bank

A secure smart contract that demonstrates access control patterns and safe Ether handling. This project builds on foundational Foundry concepts by introducing payable functions, ownership patterns, and advanced testing techniques including revert testing and ETH transfer simulation.

## 🎯 Objective

Build a `PiggyBank` smart contract that:
- Accepts Ether deposits from any address
- Restricts withdrawals to a single privileged owner
- Uses gas-efficient immutable storage for the owner address
- Implements secure Ether transfer patterns using low-level `.call()`
- Validates access control with comprehensive test coverage

## 🛠️ Technologies Used

- **Solidity (v0.8.18)** - Smart contract language
- **Foundry** - Development framework
- **Forge-Std** - Foundry's testing library
  - `Test` - Base test contract
  - `console` - Logging utilities
  - `assertEq` - Assertion helpers
  - `vm.prank` - Address impersonation
  - `vm.deal` - ETH balance manipulation
  - `vm.expectRevert` - Revert testing

## 📁 Project Structure

```
02-piggy-bank/
├── src/
│   └── PiggyBank.sol              # Main piggy bank contract
├── test/
│   └── PiggyBank.t.sol            # Comprehensive test suite
└── README.md
```

## 🧠 Core Concepts Mastered

### 1. Constructor & Ownership Pattern
The `constructor()` function runs once during deployment to establish permanent ownership:

```solidity
constructor() {
    i_owner = msg.sender;
}
```

This pattern creates an immutable ownership relationship that cannot be changed post-deployment.

### 2. Gas Optimization with Immutable
Declaring the owner as `immutable` provides significant gas savings:

```solidity
address public immutable i_owner;
```

**Why this matters:** Immutable variables are baked directly into the contract's bytecode at deployment, eliminating costly storage reads (SLOAD operations) in favor of cheaper bytecode reads.

### 3. Payable Functions
The `payable` keyword allows functions to receive Ether:

```solidity
function deposit() public payable {
    require(msg.value > 0, "Deposit must be greater than 0");
}
```

Without `payable`, any attempt to send Ether to the function will revert.

### 4. Secure Ether Transfers
Modern Solidity uses low-level `.call()` for secure ETH transfers:

```solidity
(bool callSuccess, ) = payable(msg.sender).call{value: address(this).balance}("");
require(callSuccess, "Call failed");
```

**Why `.call()` over `.transfer()`:**
- Forwards all available gas (no 2300 gas limit)
- Returns a boolean for explicit success checking
- Compatible with contracts that need more gas in their `receive()` function

### 5. Access Control with require()
Guard functions with access control checks:

```solidity
require(msg.sender == i_owner, "Only owner can withdraw");
```

This pattern prevents unauthorized access to privileged functions.

### 6. Advanced Testing Techniques

#### vm.deal() - ETH Balance Manipulation
```solidity
vm.deal(user, 1 ether);  // Give test address 1 ETH
```

#### vm.prank() - Address Impersonation
```solidity
vm.prank(user);  // Next call comes from 'user'
piggyBank.deposit{value: 1 ether}();
```

#### vm.expectRevert() - Testing Reverts
```solidity
vm.expectRevert("Only owner can withdraw");
piggyBank.withdraw();  // This call must revert
```

### 7. Test Contracts Must Accept Ether
A critical lesson: Test contracts (`.t.sol` files) are also contracts and need a `receive()` function to accept ETH transfers:

```solidity
receive() external payable {}
```

## 🔑 Key Implementation

### The PiggyBank Contract
[View full implementation →](src/PiggyBank.sol)

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

contract PiggyBank {
    address public immutable i_owner;

    constructor() {
        i_owner = msg.sender;
    }

    function deposit() public payable {
        require(msg.value > 0, "Deposit must be greater than 0");
    }

    function withdraw() public {
        require(msg.sender == i_owner, "Only owner can withdraw");
        require(address(this).balance > 0, "No funds to withdraw");

        (bool callSuccess, ) = payable(msg.sender).call{
            value: address(this).balance
        }("");
        require(callSuccess, "Call failed");
    }
}
```

**Security Features:**
- ✅ Immutable owner set at deployment
- ✅ Access control on withdrawal function
- ✅ Explicit balance checks before transfers
- ✅ Safe ETH transfer using `.call()`
- ✅ Return value validation

## 🧪 Testing Approach

[View full test suite →](test/PiggyBank.t.sol)

Our comprehensive test suite validates:

### Test 1: Owner Initialization
```solidity
function testOwnerIsSetOnDeployment() public view {
    assertEq(piggyBank.i_owner(), address(this));
}
```
Verifies the constructor correctly sets the owner to the deployer.

### Test 2: Public Deposits
```solidity
function testDeposit() public {
    address user = makeAddr("user");
    vm.deal(user, 1 ether);
    
    vm.prank(user);
    piggyBank.deposit{value: 1 ether}();
    
    assertEq(address(piggyBank).balance, 1 ether);
}
```
Confirms any address can deposit funds.

### Test 3: Access Control Enforcement
```solidity
function testWithdrawFailsIfNotOwner() public {
    // Fund the contract
    address user = makeAddr("user");
    vm.deal(user, 1 ether);
    vm.prank(user);
    piggyBank.deposit{value: 1 ether}();
    
    // Attempt unauthorized withdrawal
    address attacker = makeAddr("attacker");
    vm.prank(attacker);
    
    vm.expectRevert("Only owner can withdraw");
    piggyBank.withdraw();
}
```
Validates that non-owners cannot withdraw funds.

### Test 4: Successful Owner Withdrawal
```solidity
function testWithdrawSucceedsIfOwner() public {
    uint256 ownerStartingBalance = address(piggyBank.i_owner()).balance;
    
    // Fund contract
    address user = makeAddr("user");
    vm.deal(user, 1 ether);
    vm.prank(user);
    piggyBank.deposit{value: 1 ether}();
    
    uint256 piggyBankBalance = address(piggyBank).balance;
    
    // Owner withdraws
    vm.prank(piggyBank.i_owner());
    piggyBank.withdraw();
    
    // Verify final state
    uint256 ownerEndingBalance = address(piggyBank.i_owner()).balance;
    assertEq(address(piggyBank).balance, 0);
    assertEq(ownerEndingBalance, ownerStartingBalance + piggyBankBalance);
}
```
Confirms the complete withdrawal flow with proper balance tracking.

## 🔬 Critical Debugging Lesson: The "Call failed" Error

### The Problem
During development, `testWithdrawSucceedsIfOwner()` failed with this cryptic error:

```
[FAIL: Call failed]
├─ [7609] PiggyBank::withdraw()
│   ├─ [43] PiggyBankTest::fallback{value: 1000000000000000000}()
│   │   └─ ← [Revert] EvmError: Revert
│   └─ ← [Revert] Call failed
```

### The Analysis
The trace reveals:
1. `PiggyBank::withdraw()` was called successfully
2. The contract attempted to send 1 ETH to `PiggyBankTest`
3. `PiggyBankTest::fallback()` was triggered and **reverted**
4. This caused the entire withdrawal to fail

### The Root Cause
**Test contracts are also smart contracts.** When `PiggyBank` tried to send ETH to the owner (the `PiggyBankTest` contract), the test contract had no way to receive it.

By default, contracts **reject** all plain Ether transfers unless they have:
- A `receive() external payable {}` function, OR
- A `fallback() external payable {}` function

Our test contract had neither, causing the automatic revert.

### The Solution
Adding a simple `receive()` function to the test contract:

```solidity
receive() external payable {}
```

This allows the test contract to accept incoming Ether, satisfying the `.call()` and allowing the test to pass.

### Why This Matters
This demonstrates a fundamental EVM principle: **All contracts must explicitly opt-in to receiving Ether.** This same pattern applies to any contract that needs to receive ETH payments, whether in production or testing.

## 🚀 How to Use

### Navigate to the project:
```bash
cd 02-piggy-bank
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
Running 4 tests for test/PiggyBank.t.sol:PiggyBankTest
[PASS] testDeposit()
[PASS] testOwnerIsSetOnDeployment()
[PASS] testWithdrawFailsIfNotOwner()
[PASS] testWithdrawSucceedsIfOwner()
Test result: ok. 4 passed; 0 failed; 0 skipped.
```

## 📝 Contract Overview

### State Variables
- `i_owner` - Contract owner (immutable, set at deployment)

### Functions
- `constructor()` - Sets the deployer as the immutable owner
- `deposit()` - Accepts ETH deposits from any address (payable)
- `withdraw()` - Transfers entire balance to owner (owner-only)

## 🎓 Key Takeaways

1. **Immutable variables save gas** - Use them for values set once at deployment
2. **Modern ETH transfers use `.call()`** - More flexible and secure than `.transfer()`
3. **Always validate return values** - Check `bool success` from `.call()`
4. **Access control is critical** - Use `require()` to guard privileged functions
5. **Test contracts need `receive()`** - Enable them to accept ETH in tests
6. **vm.expectRevert() validates security** - Test that your guards actually work
7. **Balance tracking in tests** - Verify exact before/after states
8. **EVM principles apply everywhere** - Test environments mirror production behavior

## 📚 Further Learning

- [Solidity Documentation - Payable Functions](https://docs.soliditylang.org/en/latest/types.html#address)
- [Foundry Book - Cheatcodes Reference](https://book.getfoundry.sh/forge/cheatcodes)
- [OpenZeppelin - Access Control Patterns](https://docs.openzeppelin.com/contracts/access-control)


---

