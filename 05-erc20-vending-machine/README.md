# Project 05: The ERC20 Vending Machine

> This is a major project that moves beyond handling native `ETH` to interacting with the industry-standard **ERC20 token**. This contract simulates a real-world vending machine that accepts a specific token (like `USDC` or `DAI`) as payment, integrating professional libraries from OpenZeppelin.

## 🎯 Objective

Build a `VendingMachine` smart contract that:

1.  Accepts a *specific ERC20 token* as payment, not `ETH`
2.  Requires users to follow the standard `approve` / `transferFrom` flow
3.  Is secured against re-entrancy attacks using OpenZeppelin's `ReentrancyGuard`
4.  Allows the owner to withdraw collected tokens
5.  Is fully tested using a `MockERC20` contract

## 🛠️ Technologies Used

  * **Solidity (v0.8.18)** - Smart contract language
  * **Foundry** - Development framework
  * **OpenZeppelin Contracts** - Industry-standard security libraries
      * `ERC20.sol` - For building the mock token
      * `IERC20.sol` - Interface for token interaction
      * `ReentrancyGuard.sol` - Re-entrancy protection
  * **Forge-Std** - Foundry's testing library

## 📁 Project Structure

```
05-erc20-vending-machine/
├── src/
│   └── VendingMachine.sol          # Main vending machine contract
├── test/
│   ├── VendingMachine.t.sol        # Comprehensive test suite
│   └── mocks/
│       └── MockERC20.sol            # Mock ERC20 token for testing
└── README.md
```

## 🧠 Core Concepts Mastered

### 1. ERC20 Token Interaction
Unlike `ETH`, tokens require a two-step process:
- User must **approve** the contract to spend their tokens
- Contract must **pull** tokens using `transferFrom`

### 2. Mock Contracts for Testing
Created `MockERC20.sol` to simulate a real token environment:
- Mints test tokens to users
- Provides a self-contained testing setup
- No need for actual deployed tokens

### 3. Using Interfaces (`IERC20`)
The contract doesn't need the full token implementation—just the interface to call functions like `transferFrom()` and `balanceOf()`.

### 4. Professional Security Practices
- **`ReentrancyGuard`**: Industry-standard protection from OpenZeppelin
- **Return value checking**: Validates all token transfers
- **Custom errors**: Gas-efficient error handling
- **Access control**: `onlyOwner` modifier

### 5. Advanced Testing Patterns
Tests simulate the complete two-step ERC20 purchase flow with proper balance tracking using `token.balanceOf()`.

## 🔑 Key Implementation Details

### Core Purchase Logic

[**View full implementation →**](src/VendingMachine.sol)

```solidity
function purchaseItem() public nonReentrant {
    // Call external token contract
    bool success = i_acceptedToken.transferFrom(
        msg.sender,
        address(this),
        ITEM_PRICE
    );
    
    // CRITICAL: Always check return values!
    if (!success) {
        revert VendingMachine__TransferFailed();
    }
    
    // Only update state after payment confirmed
    s_itemSold += 1;
}
```

**Why this implementation is secure:**
- ✅ Checks `transferFrom` return value (prevents silent failures)
- ✅ Protected by `nonReentrant` modifier
- ✅ Reverts explicitly on failure
- ✅ Updates state only after successful payment

### Withdrawal Function

```solidity
function withdraw() public onlyOwner nonReentrant {
    uint256 contractTokenBalance = i_acceptedToken.balanceOf(address(this));
    
    if (contractTokenBalance == 0) {
        revert VendingMachine__NoFundsToWithdraw();
    }

    bool success = i_acceptedToken.transfer(msg.sender, contractTokenBalance);
    if (!success) {
        revert VendingMachine__TransferFailed();
    }
}
```

**Security features:**
- Access restricted to owner only
- Checks balance before attempting transfer
- Validates transfer success
- Protected against re-entrancy

## 🔬 Critical Security Lesson: Always Check Return Values

### The Vulnerability
Many ERC20 tokens return `bool` to indicate success/failure. Ignoring this can lead to:
- Silent failures where your code continues despite failed transfers
- Lost funds
- Broken contract logic

### Our Solution
```solidity
// ❌ DANGEROUS - Ignores return value
i_acceptedToken.transfer(msg.sender, amount);

// ✅ SECURE - Checks and handles failure
bool success = i_acceptedToken.transfer(msg.sender, amount);
if (!success) {
    revert VendingMachine__TransferFailed();
}
```

This pattern appears in both `purchaseItem()` and `withdraw()` functions, ensuring no transfer can silently fail.

### Why Our Approach Works
Our implementation follows natural business logic: "Did I receive payment? If yes, record the sale. If no, reject the transaction."

This is:
- **Semantically clear**: Matches real-world purchasing logic
- **Gas efficient**: Failed payments revert early
- **Secure**: Multiple layers of protection (`nonReentrant` + explicit checks)

### Note on Security Patterns
The Checks-Effects-Interactions (CEI) pattern is important for preventing re-entrancy, especially with raw ETH transfers. Our contract uses multiple security layers:
- `nonReentrant` modifier (primary protection)
- Explicit return value checks
- Safe ERC20 interaction patterns

**Key lesson**: Understand *why* security patterns exist rather than blindly applying them. Context matters.

## 🧪 Testing Approach

[**View full test suite →**](test/VendingMachine.t.sol)

Our tests validate the complete ERC20 purchase workflow:

```solidity
function test_PurchaseSucceedsWithApproval() public {
    address user = makeAddr("user");
    
    // Setup: Mint tokens to user
    token.mint(user, 1 ether);
    
    // Step 1: User approves the vending machine
    vm.prank(user);
    token.approve(address(vendingMachine), 1 ether);
    
    // Step 2: User makes purchase
    vm.prank(user);
    vendingMachine.purchaseItem();
    
    // Step 3: Verify all state changes
    assertEq(vendingMachine.getItemsSold(), 1);
    assertEq(token.balanceOf(address(vendingMachine)), 1 ether);
    assertEq(token.balanceOf(user), 0);
}
```

### Test Coverage
- ✅ Purchase fails without approval
- ✅ Purchase succeeds with proper approval
- ✅ Withdrawal restricted to owner
- ✅ Withdrawal transfers correct amounts
- ✅ Token balances tracked accurately

## 🚀 How to Use

1.  **Navigate to the project:**
    ```bash
    cd 05-erc20-vending-machine
    ```

2.  **Install Dependencies:**
    ```bash
    forge install openzeppelin/openzeppelin-contracts
    ```

3.  **Run the tests:**
    ```bash
    forge test
    ```

4.  **Run with verbosity for details:**
    ```bash
    forge test -vvv
    ```

5.  **Expected output:**
    ```bash
    Running 4 tests for test/VendingMachine.t.sol:VendingMachineTest
    [PASS] test_PurchaseFailsWithoutApproval()
    [PASS] test_PurchaseSucceedsWithApproval()
    [PASS] test_WithdrawFailsIfNotOwner()
    [PASS] testWithdrawSucceeds()
    Test result: ok. 4 passed; 0 failed; 0 skipped.
    ```

## 📝 Contract Overview

### State Variables
- `i_owner` - Contract owner (immutable)
- `i_acceptedToken` - The ERC20 token accepted for payment (immutable)
- `ITEM_PRICE` - Price per item (1 token with 18 decimals)
- `s_itemSold` - Counter tracking total items sold

### Key Functions
- `purchaseItem()` - Buy an item by transferring tokens
- `withdraw()` - Owner withdraws accumulated tokens
- `getItemsSold()` - View total items sold

### Custom Errors
```solidity
error VendingMachine__NotOwner();
error VendingMachine__TransferFailed();
error VendingMachine__NoFundsToWithdraw();
error VendingMachine__InvalidToken();
```

## 🎓 Key Takeaways

1. **Always check return values** from external contract calls—this prevents silent failures
2. **Multiple layers of security** (`nonReentrant` + explicit checks) provide robust protection
3. **Mock contracts** are essential for testing token interactions without deploying real tokens
4. **The two-step ERC20 flow** (approve → transferFrom) is fundamental to DeFi
5. **Understand the "why"** behind security patterns rather than blindly following them
6. **Test thoroughly** - simulate the complete user journey including failure cases

## 📚 Further Learning

- [OpenZeppelin ERC20 Documentation](https://docs.openzeppelin.com/contracts/5.x/erc20)
- [Foundry Book - Testing](https://book.getfoundry.sh/forge/tests)

---
