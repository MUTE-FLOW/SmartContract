# StackSave Smart Contract

Multi-currency, multi-mode savings DApp with yield strategies on **Flow EVM Testnet**.

## Features

- **Multi-Currency**: Save in USDC or IDRX (Indonesian Rupiah stablecoin)
- **Dual Modes**: Lite (6% APY) or Pro (8-17.5% APY with risk tiers)
- **Streak Bonuses**: +2% APY for 7+ consecutive daily deposits
- **NFT Goals**: Each savings goal is an ERC721 NFT
- **Auto-Yield**: Interest compounds automatically

---

## Deployed Contracts

**Flow EVM Testnet (Chain ID: 545)**

```
StackSaveV3:     0x340E9C7B5b7BedbE15cAC0E9A98e44CF324eb511
SavingsToken:    0xE6680DAB6C59F06e8Bf6A4Bc102Db6354847807B
GoalNFT:         0x2F9aBEEcF8a753e6F9d84B55Ad477C5890e1E627
MockUSDC:        0x08677300cbdF89d2C0b55Ae124eB3e7ae70b21C1
MockIDRX:        0x4D489e902D14B05E1cC00dd53334C18eD24c9a73
```

View on [FlowScan](https://evm-testnet.flowscan.io/address/0x340E9C7B5b7BedbE15cAC0E9A98e44CF324eb511)

---

## Quick Start

**Deploying Your Own:**

See [SIMPLE_DEPLOY.md](SIMPLE_DEPLOY.md) for detailed instructions.

```bash
# 1. Get testnet FLOW from https://faucet.flow.com
# 2. Copy and configure .env file
copy .env.example .env

# 3. Deploy contracts
deploy.bat
```

**Using Existing Deployment:**

Use the contract addresses above in your backend/mobile app.

---

## Architecture

```
StackSaveV3 (Main Contract)
    ├── SavingsToken (ERC20 - tracks deposits & interest)
    ├── GoalNFT (ERC721 - savings goals as NFTs)
    └── YieldStrategies (8 strategies - generate APY)
```

**Key Functions:**
- `createGoal()` - Create a new savings goal with currency, mode, and risk tier
- `deposit()` - Add funds to a goal
- `withdrawCompleted()` - Withdraw principal + interest when goal is reached

---

## Usage Example

```solidity
// Create a goal: Save $1000 for a laptop in 90 days
uint256 goalId = stackSave.createGoal(
    address(usdc),                // Currency
    "New Laptop",                 // Goal name
    1000 * 1e6,                   // $1000 target
    90,                           // 90 days deadline
    StackSaveV3.GoalMode.Pro,    // Pro mode
    StackSaveV3.RiskTier.Medium  // 12.5% APY
);

// Deposit $100
usdc.approve(address(stackSave), 100 * 1e6);
stackSave.deposit(goalId, 100 * 1e6);

// Withdraw when complete
stackSave.withdrawCompleted(goalId);
```

---

## APY Rates

| Mode | Risk   | Base APY | + Streak | Total  |
|------|--------|----------|----------|--------|
| Lite | -      | 6.0%     | +2.0%    | 8.0%   |
| Pro  | Low    | 8.0%     | +2.0%    | 10.0%  |
| Pro  | Medium | 12.5%    | +2.0%    | 14.5%  |
| Pro  | High   | 17.5%    | +2.0%    | 19.5%  |

**Streak Bonus**: Deposit daily for 7+ consecutive days to unlock +2% APY

---

## Development

```bash
# Install dependencies
forge install

# Run tests
forge test -vv

# Check wallet balance
check-balance.bat

# Deploy contracts
deploy.bat

# Clean build artifacts
forge clean
```

---

## Security

- ✅ **ReentrancyGuard** on all deposit/withdrawal functions
- ✅ **Ownable** for admin-only functions
- ✅ **SafeERC20** for all token transfers
- ✅ **OpenZeppelin** contracts (battle-tested)
- ⚠️  **Not audited** - testnet only, use at your own risk

---

## Links

- **FlowScan Testnet**: https://evm-testnet.flowscan.io
- **Flow Faucet**: https://faucet.flow.com
- **Flow Docs**: https://developers.flow.com
- **Flow EVM Guide**: https://developers.flow.com/build/evm
- **Foundry Book**: https://book.getfoundry.sh

---

## License

MIT

---

**Built with ❤️ for Flow EVM Testnet**
