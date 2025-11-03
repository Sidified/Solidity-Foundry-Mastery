# Project 01: Foundry-Tested Counter

> The foundational project in the Solidity Mastery series. This is your "Hello, World!" for Test-Driven Development (TDD) with Foundry, establishing the core workflow of writing, testing, and validating smart contracts.

## 🎯 Objective

Build a simple `Counter` smart contract and, more importantly, write a comprehensive test suite using the Foundry framework. This project establishes the fundamental testing patterns used throughout all future projects.

## 🛠️ Technologies Used

* **Solidity (v0.8.18)** - Smart contract language
* **Foundry** - Development framework for compiling, testing, and deployment
* **Forge-Std** - Foundry's testing library (`Test`, `assertEq`)

## 📁 Project Structure

```
01-counter/
├── src/
│   └── Counter.sol                 # Simple counter contract
├── test/
│   └── Counter.t.sol               # Test suite
└── README.md
```

## 🧠 Core Concepts Mastered

### 1. Basic Contract Structure
Creating contracts with state variables and functions following Solidity best practices.

### 2. State Management & Visibility
- Using `uint256` for state variables
- Implementing `public view` functions for gas-efficient getters
- Understanding state persistence between function calls

### 3. Foundry Test Framework
- Creating test contracts that inherit from `Test`
- Understanding the test file naming convention (`.t.sol`)
- Importing and deploying contracts in tests

### 4. The `setUp()` Pattern
The `setUp()` function runs **before each test**, ensuring a clean, isolated environment:

```solidity
function setUp() public {
    counter = new Counter();  // Fresh instance for every test
}
```

**Why this matters:** Each test starts with a predictable, clean state. Tests can't interfere with each other.

### 5. Writing Assertions
Using `assertEq(actual, expected)` to validate contract behavior:

```solidity
counter.increment();
assertEq(counter.readNumber(), 1);  // Verify state changed correctly
```

### 6. Descriptive Test Names
Test names should clearly state what they're validating:
- ✅ `testIncrement()` - Clear what's being tested
- ❌ `test1()` - Unclear purpose

## 🔑 Key Implementation

[**View full contract →**](src/Counter.sol) | [**View full tests →**](test/Counter.t.sol)

### The Counter Contract

```solidity
contract Counter {
    uint256 number;

    function setNumber(uint256 _number) public {
        number = _number;
    }

    function increment() public {
        number++;
    }

    function readNumber() public view returns (uint256) {
        return number;
    }
}
```

**Simple yet fundamental:** Three basic operations that demonstrate state management.

### Test Suite Structure

```solidity
contract CounterTest is Test {
    Counter counter;

    function setUp() public {
        counter = new Counter();  // Deploy fresh contract before each test
    }

    function testIncrement() public {
        counter.increment();
        assertEq(counter.readNumber(), 1);
    }

    function testSetNumber() public {
        counter.setNumber(123);
        assertEq(counter.readNumber(), 123);
    }
}
```

**Test coverage:**
- ✅ Increment functionality
- ✅ Set number functionality
- ✅ Read number functionality (implicitly tested)

## 🚀 How to Use

1.  **Navigate to the project:**
    ```bash
    cd 01-counter
    ```

2.  **Run the tests:**
    ```bash
    forge test
    ```

3.  **Run with verbosity (see function calls):**
    ```bash
    forge test -vvv
    ```

4.  **Expected output:**
    ```bash
    Running 2 tests for test/Counter.t.sol:CounterTest
    [PASS] testIncrement()
    [PASS] testSetNumber()
    Test result: ok. 2 passed; 0 failed; 0 skipped.
    ```

## 🎓 Key Takeaways

1. **Test-Driven Development (TDD)** - Writing tests alongside (or before) your contract code
2. **The `setUp()` pattern** - Essential for creating clean, isolated test environments
3. **Clear test naming** - Tests should document expected behavior
4. **Assertions validate behavior** - Every test should have at least one assertion
5. **Foundry workflow** - The foundation for all future projects: write → test → iterate

## 🔄 Testing Best Practices Learned

- **Isolation**: Each test runs independently with a fresh contract instance
- **Clarity**: Test names describe what they validate
- **Coverage**: Test each function's core behavior
- **Simplicity**: Start simple, add complexity gradually

## 📚 Further Learning

- [Foundry Book - Writing Tests](https://book.getfoundry.sh/forge/writing-tests)
- [Foundry Book - Understanding Tests](https://book.getfoundry.sh/forge/tests)
- [Solidity Documentation - Contracts](https://docs.soliditylang.org/en/latest/contracts.html)

---

