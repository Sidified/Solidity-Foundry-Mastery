# Project 04: The Secure Allow-List Mint

A production-grade smart contract implementing an exclusive, limited-supply NFT mint with comprehensive access control and security patterns. This project demonstrates professional-grade development practices used in real-world NFT launches and token sales.

## 🎯 Objective

Build an `AllowList` contract that acts as a secure "bouncer" for an exclusive 10-item digital collectible mint with strict enforcement of:
- ✅ Owner-only allow-list management
- ✅ Allow-list verification for minting
- ✅ Exact payment requirement (0.1 ETH)
- ✅ One mint per address limit
- ✅ Hard cap at 10 total supply
- ✅ Secure owner withdrawal of proceeds

This project is a comprehensive exercise in **custom errors**, **modifiers**, **the Checks-Effects-Interactions pattern**, and **precise error testing**.

## 🛠️ Technologies Used

- **Solidity (v0.8.18)** - Smart contract language
- **Foundry** - Development framework
- **Forge-Std** - Foundry's testing library
  - `Test` - Base test contract
  - `assertEq` - Assertion helpers
  - `vm.prank` - Address impersonation
  - `vm.deal` - ETH balance manipulation
  - `vm.addr` - Generate addresses from private keys
  - `vm.expectRevert` - Error selector testing

## 📁 Project Structure

```
04-allow-list/
├── src/
│   └── AllowList.sol              # Secure allow-list mint contract
├── test/
│   └── AllowList.t.sol            # Comprehensive test suite
└── README.md
```

## 🧠 Core Concepts Mastered

### 1. Custom Errors (Gas-Efficient)
Defining custom errors at the contract level for significant gas savings:

```solidity
error AllowList__NotOwner();
error AllowList__NotOnAllowList();
error AllowList__AlreadyMinted();
error AllowList__IncorrectPayment();
error AllowList__SoldOut();
```

**Gas savings:** Custom errors cost ~50 gas vs ~2,000+ gas for `require` with string messages.

### 2. Modern Revert Pattern
Using the `if...revert` pattern (Solidity 0.8.4+):

```solidity
// ✅ Modern, gas-efficient
if (msg.sender != i_owner) {
    revert AllowList__NotOwner();
}

// ❌ Old, gas-expensive
require(msg.sender == i_owner, "Not owner");
```

This is the professional standard for production contracts.

### 3. Modifiers for Access Control
Creating reusable access control modifiers:

```solidity
modifier onlyOwner() {
    if (msg.sender != i_owner) {
        revert AllowList__NotOwner();
    }
    _;  // Continue to function body
}

function addToAllowList(address _address) public onlyOwner {
    s_AllowList[_address] = true;
}
```

**Benefits:**
- DRY (Don't Repeat Yourself) principle
- Cleaner, more readable code
- Consistent access control across functions

### 4. Checks-Effects-Interactions Pattern
A critical security pattern for preventing vulnerabilities:

```solidity
function mint() public payable {
    // --- CHECKS ---
    if (s_totalSupply >= MAX_SUPPLY) revert AllowList__SoldOut();
    if (!s_AllowList[msg.sender]) revert AllowList__NotOnAllowList();
    if (s_hasMinted[msg.sender]) revert AllowList__AlreadyMinted();
    if (msg.value != ITEM_PRICE) revert AllowList__IncorrectPayment();

    // --- EFFECTS ---
    s_hasMinted[msg.sender] = true;
    s_totalSupply++;

    // --- INTERACTIONS ---
    // (Implicitly accepting the payment)
}
```

**Why this order matters:**
1. **Checks** - Validate all conditions first (fail fast)
2. **Effects** - Update state (contract storage)
3. **Interactions** - External calls (other contracts, ETH transfers)

This prevents re-entrancy attacks and ensures state consistency.

### 5. Specific Error Testing
Testing for exact revert reasons using error selectors:

```solidity
vm.expectRevert(AllowList.AllowList__NotOnAllowList.selector);
vm.prank(user);
allowList.mint{value: 0.1 ether}();
```

**Why this is better:**
- Confirms the function failed for the **right reason**
- Catches bugs where function reverts but with wrong error
- More robust than just checking if it reverted

### 6. Complex State Simulation
Using loops and `vm.addr()` to simulate realistic scenarios:

```solidity
for (uint256 i = 0; i < 10; i++) {
    address user = vm.addr(basePrivateKey + i);  // Generate unique address
    vm.deal(user, 1 ether);
    allowList.addToAllowList(user);
    
    vm.prank(user);
    allowList.mint{value: 0.1 ether}();
}
```

This simulates 10 different users to test the MAX_SUPPLY limit.

## 🔑 Key Implementation

### The AllowList Contract
[View full implementation →](src/AllowList.sol)

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

contract AllowList {
    // Custom errors
    error AllowList__NotOwner();
    error AllowList__NotOnAllowList();
    error AllowList__AlreadyMinted();
    error AllowList__IncorrectPayment();
    error AllowList__SoldOut();
    error AllowList__NoFundsToWithdraw();
    error AllowList__CallFailed();

    // State variables
    address public immutable i_owner;
    uint256 public constant ITEM_PRICE = 0.1 ether;
    uint256 public constant MAX_SUPPLY = 10;

    uint256 private s_totalSupply;
    mapping(address => bool) private s_AllowList;
    mapping(address => bool) private s_hasMinted;

    // Modifiers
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
        // CHECKS
        if (s_totalSupply >= MAX_SUPPLY) revert AllowList__SoldOut();
        if (!s_AllowList[msg.sender]) revert AllowList__NotOnAllowList();
        if (s_hasMinted[msg.sender]) revert AllowList__AlreadyMinted();
        if (msg.value != ITEM_PRICE) revert AllowList__IncorrectPayment();

        // EFFECTS
        s_hasMinted[msg.sender] = true;
        s_totalSupply++;

        // INTERACTIONS
        // (Payment implicitly accepted)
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

    /* Getter Functions */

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
```

**Security Features:**
- ✅ Custom errors for gas efficiency
- ✅ Modifiers for access control
- ✅ Checks-Effects-Interactions pattern
- ✅ Multiple validation layers
- ✅ Immutable owner
- ✅ Private state with explicit getters

## 🧪 Testing Approach

[View full test suite →](test/AllowList.t.sol)

### Test 1: Access Control (onlyOwner)
```solidity
function testOnlyOwnerCanAddUserToAllowList() public {
    allowList.addToAllowList(address(this));  // Owner succeeds
    assertEq(allowList.getIsOnAllowList(address(this)), true);

    address user1 = makeAddr("user");
    vm.expectRevert(AllowList.AllowList__NotOwner.selector);
    vm.prank(user1);
    allowList.addToAllowList(user1);  // Non-owner fails
}
```
Validates the `onlyOwner` modifier works correctly.

### Test 2: Allow-List Requirement
```solidity
function testMintFailsIfNotOnAllowList() public {
    address user1 = makeAddr("user");
    vm.expectRevert(AllowList.AllowList__NotOnAllowList.selector);
    vm.prank(user1);
    allowList.mint{value: 0.1 ether}();
}
```
Confirms non-listed users cannot mint.

### Test 3: Exact Payment Requirement
```solidity
function testMintFailsWithIncorrectPayment() public {
    address user1 = makeAddr("user");
    vm.deal(user1, 1 ether);
    allowList.addToAllowList(user1);

    vm.expectRevert(AllowList.AllowList__IncorrectPayment.selector);
    vm.prank(user1);
    allowList.mint{value: 0.05 ether}();  // Wrong amount
}
```
Enforces exact payment of 0.1 ETH.

### Test 4: One Mint Per Address
```solidity
function testMintFailsIfAlreadyMinted() public {
    address user1 = makeAddr("user");
    vm.deal(user1, 1 ether);
    allowList.addToAllowList(user1);

    vm.prank(user1);
    allowList.mint{value: 0.1 ether}();  // First mint succeeds

    vm.expectRevert(AllowList.AllowList__AlreadyMinted.selector);
    vm.prank(user1);
    allowList.mint{value: 0.1 ether}();  // Second mint fails
}
```
Prevents double-minting from same address.

### Test 5: Happy Path
```solidity
function testMintSucceeds() public {
    address user1 = makeAddr("user");
    vm.deal(user1, 1 ether);
    allowList.addToAllowList(user1);

    vm.prank(user1);
    allowList.mint{value: 0.1 ether}();

    assertEq(allowList.getHasMinted(user1), true);
    assertEq(allowList.getTotalSupply(), 1);
}
```
Validates successful mint updates all state correctly.

### Test 6: MAX_SUPPLY Enforcement
```solidity
function testMintFailsWhenSoldOut() public {
    uint256 basePrivateKey = 1;

    // Mint all 10 items
    for (uint256 i = 0; i < 10; i++) {
        address user = vm.addr(basePrivateKey + i);
        vm.deal(user, 1 ether);
        allowList.addToAllowList(user);

        vm.prank(user);
        allowList.mint{value: 0.1 ether}();
    }

    // Attempt 11th mint
    address userA = makeAddr("userA");
    vm.deal(userA, 1 ether);
    allowList.addToAllowList(userA);

    vm.expectRevert(AllowList.AllowList__SoldOut.selector);
    vm.prank(userA);
    allowList.mint{value: 0.1 ether}();
}
```
**Advanced technique:** Uses `vm.addr(privateKey)` to generate 10 unique addresses for comprehensive supply testing.

### Test 7: Owner Withdrawal
```solidity
function testOwnerCanWithdraw() public {
    uint256 ownerStartingBalance = address(allowList.i_owner()).balance;

    // Fund the contract
    address userA = makeAddr("userA");
    vm.deal(userA, 1 ether);
    allowList.addToAllowList(userA);
    vm.prank(userA);
    allowList.mint{value: 0.1 ether}();

    uint256 allowListBalance = address(allowList).balance;

    // Owner withdraws
    vm.prank(address(this));
    allowList.withdraw();

    // Verify balances
    assertEq(address(allowList).balance, 0);
    assertEq(
        address(allowList.i_owner()).balance,
        ownerStartingBalance + allowListBalance
    );
}
```
Tests complete withdrawal flow with balance tracking.

## 🔬 Why Checks-Effects-Interactions Matters

### The Vulnerability (What We Prevent)
```solidity
// ❌ VULNERABLE CODE - DON'T DO THIS
function mint() public payable {
    // INTERACTIONS first (external call)
    (bool success, ) = externalContract.call{value: msg.value}("");
    
    // EFFECTS after (state change)
    s_hasMinted[msg.sender] = true;  // Too late! Re-entrancy possible
}
```

If `externalContract` calls back into `mint()`, it can mint multiple times before `s_hasMinted` is set.

### Our Secure Implementation
```solidity
// ✅ SECURE CODE
function mint() public payable {
    // CHECKS - Validate everything first
    if (s_hasMinted[msg.sender]) revert AllowList__AlreadyMinted();
    
    // EFFECTS - Update state
    s_hasMinted[msg.sender] = true;
    
    // INTERACTIONS - External calls last
    // (Our contract just accepts payment, but pattern still applies)
}
```

State is updated **before** any external interactions, preventing re-entrancy attacks.

## 🚀 How to Use

### Navigate to the project:
```bash
cd 04-allow-list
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
Running 7 tests for test/AllowList.t.sol:AllowListTest
[PASS] testMintFailsIfAlreadyMinted()
[PASS] testMintFailsIfNotOnAllowList()
[PASS] testMintFailsWhenSoldOut()
[PASS] testMintFailsWithIncorrectPayment()
[PASS] testMintSucceeds()
[PASS] testOnlyOwnerCanAddUserToAllowList()
[PASS] testOwnerCanWithdraw()
Test result: ok. 7 passed; 0 failed; 0 skipped.
```

## 📝 Contract Overview

### State Variables
- `i_owner` - Contract owner (immutable)
- `ITEM_PRICE` - Price per mint: 0.1 ETH (constant)
- `MAX_SUPPLY` - Maximum mintable items: 10 (constant)
- `s_totalSupply` - Current number minted (private)
- `s_AllowList` - Mapping of allowed addresses (private)
- `s_hasMinted` - Mapping tracking who minted (private)

### Custom Errors
- `AllowList__NotOwner()` - Caller is not the owner
- `AllowList__NotOnAllowList()` - Address not on allow-list
- `AllowList__AlreadyMinted()` - Address already minted
- `AllowList__IncorrectPayment()` - Wrong ETH amount sent
- `AllowList__SoldOut()` - Maximum supply reached
- `AllowList__NoFundsToWithdraw()` - Contract balance is zero
- `AllowList__CallFailed()` - ETH transfer failed

### Core Functions
- `constructor()` - Sets deployer as immutable owner
- `addToAllowList(address)` - Add address to allow-list (owner-only)
- `mint()` - Mint an item (payable, allow-listed only)
- `withdraw()` - Transfer all funds to owner (owner-only)

### Getter Functions
- `getHasMinted(address)` - Check if address minted
- `getIsOnAllowList(address)` - Check if address is allowed
- `getTotalSupply()` - Get current supply

## 🎓 Key Takeaways

1. **Custom errors are professional standard** - Massive gas savings over string messages
2. **Modifiers prevent code duplication** - Cleaner, more maintainable access control
3. **Checks-Effects-Interactions prevents vulnerabilities** - Critical security pattern
4. **Test exact revert reasons** - Use error selectors for robust testing
5. **Modern `if...revert` pattern** - Replaces old `require` statements
6. **vm.addr() generates test addresses** - Useful for simulating many users
7. **Test every rule thoroughly** - Each validation should have its own test
8. **Fail fast, fail explicitly** - Validate everything before state changes

## 💡 Real-World Applications

This pattern is fundamental to:
- **NFT launches** (Bored Ape Yacht Club, Azuki, etc.)
- **Token presales** (ICO/IDO whitelist phases)
- **Exclusive drops** (Limited edition collectibles)
- **Gated content** (Members-only access)
- **Airdrop claims** (Merkle tree allowlists)

## 📚 Further Learning

- [Solidity Documentation - Custom Errors](https://docs.soliditylang.org/en/latest/contracts.html#errors)
- [Consensys - Smart Contract Best Practices](https://consensys.github.io/smart-contract-best-practices/)
- [OpenZeppelin - Access Control](https://docs.openzeppelin.com/contracts/access-control)
- [Trail of Bits - Building Secure Contracts](https://github.com/crytic/building-secure-contracts)

---