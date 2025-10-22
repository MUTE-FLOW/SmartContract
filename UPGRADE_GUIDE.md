# StackSave V2 - Upgrade Guide & Documentation

## What's New in V2

### Key Features Added

1. **DeFi Yield Integration**
   - Automatic yield generation via Aave/DeFi protocols
   - Platform earns spread between protocol APY and user APY
   - Sustainable revenue model

2. **Tiered APY System**
   - 90 days: 7% APY
   - 180 days: 9% APY
   - 365 days: 12% APY
   - Streak bonus: +2% APY (7+ consecutive days)

3. **First-Time User Bonus**
   - 3% bonus on first deposit
   - Offsets fiat on-ramp fees
   - Better user economics

4. **Minimum Goal Duration**
   - 90 days minimum
   - Ensures users earn more than transaction fees
   - Better alignment with savings goals

5. **Pluggable Yield Strategies**
   - Interface-based architecture
   - Easy to swap yield protocols
   - Mock strategy for testing
   - Aave strategy for production

---

## Economics Breakdown

### User Economics (90-day goal with $200)

```
Deposit via bank transfer: $200
Bank transfer fee (1%): $2.00
First-time bonus (3%): $6.00 ✅

Effective deposit: $206

After 90 days (7% APY):
Interest: $206 × 7% × (90/365) = $3.57

With streak bonus (9% APY):
Interest: $206 × 9% × (90/365) = $4.59

Total withdrawal: $210.59
Net profit: $8.59 (4.3% return in 3 months!)
```

### Platform Economics (Revenue Model)

```
TVL: $1,000,000

DeFi Protocol (Aave): 10% APY
= $100,000/year revenue

Pay users: 7-9% APY average
= $80,000/year cost

Gross profit: $20,000/year (2% spread)

Additional revenue:
- Early withdrawal penalties (2%)
- Premium features (future)
- Partnerships

Break-even TVL: ~$500k
Sustainable at scale ✅
```

---

## Contract Architecture

```
StackSaveV2 (Main Contract)
├── SavingsToken (Interest-bearing receipt)
├── GoalNFT (Goal tracking)
└── YieldStrategy (Pluggable)
    ├── AaveYieldStrategy (Production)
    └── MockYieldStrategy (Testing)
```

### Flow Diagram

```
User Deposits USDC
       ↓
StackSaveV2 receives USDC
       ↓
Deposits to Aave (earns 10% APY)
       ↓
Mints sUSDC to user
       ↓
User earns 7-12% APY (shown to user)
       ↓
Platform keeps 2-3% spread
       ↓
User withdraws → Platform withdraws from Aave
       ↓
User receives USDC + interest
```

---

## Deployment Guide

### Environment Setup

Create `.env` file:

```bash
# Required
PRIVATE_KEY=your_private_key_here
RPC_URL=https://sepolia.base.org

# Optional (will use MockUSDC if not provided)
USDC_ADDRESS=0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913

# Optional (defaults to deployer)
REWARD_POOL=0x...
TREASURY=0x...

# For production deployment with Aave
DEPLOY_MODE=production  # or "testnet"
AAVE_POOL_ADDRESS=0x...  # Aave v3 Pool on Base
AUSDC_ADDRESS=0x...      # aUSDC token on Base

# For verification
ETHERSCAN_API_KEY=your_basescan_api_key
```

### Deployment Commands

**Testnet (with Mock Yield Strategy):**
```bash
# Deploy to Base Sepolia testnet
forge script script/DeployStackSaveV2.s.sol:DeployStackSaveV2 \
  --rpc-url base_sepolia \
  --broadcast \
  --verify

# This will:
# ✅ Deploy MockUSDC
# ✅ Deploy MockYieldStrategy (simulates 10% APY)
# ✅ Deploy StackSaveV2 with all features
# ✅ Set up ownership correctly
```

**Production (with Aave Integration):**
```bash
# Set DEPLOY_MODE=production in .env
# Set AAVE_POOL_ADDRESS and AUSDC_ADDRESS

forge script script/DeployStackSaveV2.s.sol:DeployStackSaveV2 \
  --rpc-url base \
  --broadcast \
  --verify

# This will:
# ✅ Use real USDC
# ✅ Deploy AaveYieldStrategy
# ✅ Connect to Aave v3 on Base
# ✅ Production-ready deployment
```

### Post-Deployment Setup

```bash
# 1. Verify contracts on Basescan (automatic if --verify flag used)

# 2. (Optional) Fund mock yield strategy for testing
cast send <MOCK_YIELD_STRATEGY_ADDRESS> "fundYield(uint256)" 10000000000 \
  --rpc-url base_sepolia \
  --private-key $PRIVATE_KEY

# 3. Test deposit flow
# (Use frontend or cast commands)
```

---

## Aave Addresses (Base Mainnet)

```
USDC: 0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913
Aave v3 Pool: 0xA238Dd80C259a72e81d7e4664a9801593F98d1c5
aUSDC: 0x4e65fE4DbA92790696d040ac24Aa414708F5c0AB
```

Source: [Aave Docs](https://docs.aave.com/developers/deployed-contracts/v3-mainnet/base)

---

## API Reference

### New Functions in StackSaveV2

#### `createGoal()`
```solidity
function createGoal(string memory goalName, uint256 targetAmount, uint256 durationDays)
    external returns (uint256 goalId)
```
- **Changes**: Now requires minimum 90 days
- **Reverts**: "Minimum 90 days duration"

#### `deposit()`
```solidity
function deposit(uint256 goalId, uint256 amount) external
```
- **Changes**:
  - Deposits to yield strategy automatically
  - Applies first-time bonus (3%)
  - Uses tiered APY based on goal duration

#### `getGoalAPY()`
```solidity
function getGoalAPY(uint256 goalId) external view returns (uint256)
```
- **New function**
- Returns current APY for a goal (includes streak bonus)
- Returns basis points (700 = 7%)

#### `getYieldStats()`
```solidity
function getYieldStats()
    external view
    returns (uint256 totalDeposited, uint256 totalYield, uint256 currentAPY)
```
- **New function**
- Shows platform-level yield statistics
- Useful for monitoring revenue

#### `harvestYield()`
```solidity
function harvestYield(uint256 amount) external onlyOwner
```
- **New function**
- Harvests yield spread from strategy to treasury
- Platform revenue collection

#### `setYieldStrategy()`
```solidity
function setYieldStrategy(address newStrategy) external onlyOwner
```
- **New function**
- Allows updating yield strategy
- Enables protocol upgrades

---

## Frontend Integration Guide

### Showing User APY

```javascript
// Get user's goal APY
const goalAPY = await stackSaveV2.getGoalAPY(goalId);
const apyPercentage = goalAPY / 100; // Convert basis points to percentage

console.log(`Your APY: ${apyPercentage}%`);
// Example output: "Your APY: 7%" or "Your APY: 9%" (with streak)
```

### Showing First-Time Bonus

```javascript
// Check if user eligible for bonus
const hasBonus = !(await stackSaveV2.hasReceivedFirstTimeBonus(userAddress));

if (hasBonus) {
  // Show banner: "Get 3% bonus on your first deposit!"
}
```

### Showing Platform Stats

```javascript
// Get yield statistics
const [totalDeposited, totalYield, currentAPY] = await stackSaveV2.getYieldStats();

console.log(`Platform TVL: $${ethers.utils.formatUnits(totalDeposited, 6)}`);
console.log(`Total Yield Generated: $${ethers.utils.formatUnits(totalYield, 6)}`);
console.log(`Protocol APY: ${currentAPY / 100}%`);
```

---

## Fiat On-Ramp Integration

### Recommended Providers

1. **Transak** (Best for global coverage)
   - SDK: https://docs.transak.com/
   - Fee: ~3% (credit card), ~1% (bank transfer)
   - Coverage: 150+ countries

2. **MoonPay** (Best for US/EU)
   - SDK: https://docs.moonpay.com/
   - Fee: ~1-4% depending on method
   - Apple Pay / Google Pay support

3. **Coinbase Pay** (Best for Base chain)
   - SDK: https://docs.cloud.coinbase.com/
   - Fee: ~1%
   - Seamless for Coinbase users

### Integration Example (Transak)

```javascript
import { Transak } from '@transak/transak-sdk';

const transak = new Transak({
  apiKey: 'YOUR_API_KEY',
  environment: 'PRODUCTION',
  cryptoCurrencyCode: 'USDC',
  network: 'base',
  walletAddress: userWalletAddress,
  fiatAmount: 100, // $100
  redirectURL: window.location.href
});

transak.init();

// On success, user receives USDC
// Then call stackSaveV2.deposit()
```

---

## Testing

### Run Tests

```bash
# Run all tests
forge test

# Run with gas report
forge test --gas-report

# Run specific test
forge test --match-test testDeposit -vvv
```

### Key Test Scenarios

- ✅ Create goal with 90-day minimum
- ✅ Reject goals < 90 days
- ✅ First-time bonus applied correctly
- ✅ Tiered APY works
- ✅ Yield strategy deposits/withdraws
- ✅ Harvest yield function
- ✅ Interest calculation with custom APY

---

## Migration from V1 to V2

### Breaking Changes

1. **Minimum duration**: Goals now require 90+ days
2. **Constructor**: Now accepts `_yieldStrategy` parameter
3. **Interest calculation**: Uses tiered APY instead of flat 5%

### Migration Steps

**Option 1: Fresh Deployment (Recommended)**
```bash
# Deploy V2 alongside V1
# Users can finish V1 goals
# New goals use V2
```

**Option 2: Data Migration**
```solidity
// Not recommended due to complexity
// Better to start fresh with V2
```

---

## Monitoring & Maintenance

### Owner Tasks

1. **Harvest Yield (Weekly)**
   ```bash
   cast send <STACKSAVE_V2> "harvestYield(uint256)" 1000000000 \
     --rpc-url base \
     --private-key $PRIVATE_KEY
   ```

2. **Monitor Yield Stats**
   ```bash
   cast call <STACKSAVE_V2> "getYieldStats()" --rpc-url base
   ```

3. **Update Yield Strategy (If needed)**
   ```bash
   cast send <STACKSAVE_V2> "setYieldStrategy(address)" <NEW_STRATEGY> \
     --rpc-url base \
     --private-key $PRIVATE_KEY
   ```

### Emergency Procedures

**If yield strategy fails:**
```bash
# 1. Disable yield strategy
cast send <STACKSAVE_V2> "disableYieldStrategy()" \
  --rpc-url base \
  --private-key $PRIVATE_KEY

# 2. Emergency withdraw from strategy
cast send <YIELD_STRATEGY> "emergencyWithdrawAll()" \
  --rpc-url base \
  --private-key $PRIVATE_KEY

# 3. Switch to backup strategy or manual funding
```

---

## Security Considerations

### Audits Needed

- ✅ OpenZeppelin contracts (audited)
- ⚠️ StackSaveV2 (recommend audit before mainnet)
- ⚠️ AaveYieldStrategy (recommend audit)
- ✅ Aave v3 (audited by Aave team)

### Risk Mitigation

1. **Start with low TVL cap** ($50k-100k initially)
2. **Monitor yield strategy daily** (first month)
3. **Have backup USDC** for withdrawals
4. **Test emergency procedures**
5. **Progressive rollout** (testnet → limited mainnet → full launch)

---

## Support & Resources

- **Aave Docs**: https://docs.aave.com/
- **Base Network**: https://docs.base.org/
- **Foundry**: https://book.getfoundry.sh/
- **OpenZeppelin**: https://docs.openzeppelin.com/

---

## FAQ

**Q: What happens if Aave APY drops below user APY?**
A: Platform temporarily loses money. Mitigation: Harvest yield frequently, maintain reserve fund, adjust user APY if needed (with notice).

**Q: Can users withdraw anytime?**
A: Yes, with 2% early withdrawal penalty. Completed goals have no penalty.

**Q: What if user doesn't maintain streak?**
A: They lose the +2% streak bonus but keep base APY.

**Q: How is first-time bonus funded?**
A: From platform yield spread + treasury reserves.

**Q: Can I change yield strategy after deployment?**
A: Yes, owner can call `setYieldStrategy()` to upgrade.

---

**Version**: 2.0.0
**Last Updated**: 2025-01-22
**Status**: Ready for testnet deployment ✅
