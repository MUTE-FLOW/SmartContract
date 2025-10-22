# StackSave Smart Contract

Goal-based savings DApp with daily deposits, interest rewards, and streak bonuses.

## Features

- **Goal-Based Savings**: Create savings goals with target amounts and deadlines
- **Daily Deposits**: Track daily deposits with streak bonuses
- **Interest Earning**: 5% base APY + 2% streak bonus for 7+ consecutive days
- **Multiple Goals**: Support up to 5 active goals per user
- **Early Withdrawal**: 2% penalty split between reward pool and treasury
- **ERC20 & ERC721**: Uses stablecoin deposits (USDC) and NFT goal tracking

## Contracts

- **StackSave.sol**: Main contract managing deposits, withdrawals, and goal lifecycle
- **SavingsToken.sol**: Interest-bearing ERC20 token (sUSDC) for deposit receipts
- **GoalNFT.sol**: ERC721 NFT representing savings goals with metadata
- **MockUSDC.sol**: Mock stablecoin for testing (6 decimals like real USDC)

## Foundry

**Foundry is a blazing fast, portable and modular toolkit for Ethereum application development written in Rust.**

Foundry consists of:

- **Forge**: Ethereum testing framework (like Truffle, Hardhat and DappTools).
- **Cast**: Swiss army knife for interacting with EVM smart contracts, sending transactions and getting chain data.
- **Anvil**: Local Ethereum node, akin to Ganache, Hardhat Network.
- **Chisel**: Fast, utilitarian, and verbose solidity REPL.

## Documentation

https://book.getfoundry.sh/

## Installation

```bash
# Install Foundry (if not already installed)
curl -L https://foundry.paradigm.xyz | bash
foundryup

# Install dependencies
forge install
```

## Testing

```bash
# Run all tests
forge test

# Run tests with verbose output
forge test -vv

# Run specific test
forge test --match-test testCreateGoal -vvv

# Check gas usage
forge test --gas-report
```

## Deployment

### Local/Testnet Deployment

1. Create `.env` file:
```bash
# Copy from .env.example
cp .env.example .env

# Then edit .env with your values:
PRIVATE_KEY=your_private_key_here
USDC_ADDRESS= (leave empty for testnet - will deploy MockUSDC)
REWARD_POOL= (optional, defaults to deployer)
TREASURY= (optional, defaults to deployer)
RPC_URL=https://sepolia.base.org
ETHERSCAN_API_KEY=your_basescan_api_key
```

2. Get testnet ETH:
```bash
# Get Base Sepolia ETH from faucet
# Visit: https://www.alchemy.com/faucets/base-sepolia
# Or: https://docs.base.org/tools/network-faucets
```

3. Deploy:
```bash
# Base Sepolia testnet (recommended)
source .env
forge script script/DeployStackSave.s.sol:DeployStackSave \
  --rpc-url $RPC_URL \
  --broadcast \
  --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY

# Local anvil (for local testing)
forge script script/DeployStackSave.s.sol:DeployStackSave \
  --rpc-url http://localhost:8545 \
  --broadcast
```

### Mainnet Deployment

For mainnet (Base), make sure to:
1. Use actual USDC contract address:
   - Base Mainnet: `0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913`
   - Ethereum: `0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48`
2. Set proper reward pool and treasury addresses
3. Verify contracts on BaseScan

```bash
# Base Mainnet
export RPC_URL=https://mainnet.base.org
export USDC_ADDRESS=0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913

forge script script/DeployStackSave.s.sol:DeployStackSave \
  --rpc-url $RPC_URL \
  --broadcast \
  --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY
```

## Usage

### Creating a Goal

```solidity
// Example: Save $2000 for MacBook in 90 days
uint256 goalId = stackSave.createGoal(
    "MacBook Pro",
    2000 * 10**6,  // $2000 (USDC has 6 decimals)
    90             // 90 days
);
```

### Making Deposits

```solidity
// Approve USDC first
usdc.approve(address(stackSave), amount);

// Make deposit
stackSave.deposit(goalId, amount);
```

### Withdrawing (Goal Completed)

```solidity
// Withdraw principal + interest when goal is completed
stackSave.withdrawCompleted(goalId);
```

### Early Withdrawal

```solidity
// Withdraw early with 2% penalty
stackSave.withdrawEarly(goalId);
```

## Architecture

```
User Deposits USDC
    ↓
StackSave Contract
    ↓
Mints sUSDC (interest-bearing receipt tokens)
Mints Goal NFT (tracks progress & metadata)
    ↓
Interest accrues over time (5% APY + 2% streak bonus)
    ↓
User withdraws → Burns sUSDC → Receives USDC + Interest
```

## Build

```shell
$ forge build
```

## Format

```shell
$ forge fmt
```

## Gas Snapshots

```shell
$ forge snapshot
```

## Anvil

```shell
$ anvil
```

## Cast

```shell
$ cast <subcommand>
```

## Help

```shell
$ forge --help
$ anvil --help
$ cast --help
```

## Security Considerations

- ✅ ReentrancyGuard on deposit/withdrawal functions
- ✅ Ownable for admin functions
- ✅ SafeERC20 for token transfers
- ✅ Comprehensive test suite (20 tests, 100% pass rate)
- ⚠️ Not audited yet - use at your own risk

## License

MIT

