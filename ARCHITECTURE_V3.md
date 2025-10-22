# StackSave V3 - Multi-Mode & Multi-Currency Architecture

## Requirements Clarification

### Light Mode
- **Currency**: Stablecoin only (USDC, IDRX)
- **Risk**: Low/Conservative
- **Yield**: Stable, predictable returns (5-7% APY)
- **Strategy**: Conservative DeFi protocols (Aave, Compound)
- **User**: Beginners, risk-averse savers

### Pro Mode
- **Currency**: USDC, IDRX, potentially others
- **Risk**: User-selectable (Low, Medium, High)
- **Yield**: Higher potential returns (7-20% APY)
- **Strategy**: Multiple options based on risk tolerance
- **User**: Experienced, risk-tolerant investors

---

## Proposed Architecture

```
StackSaveV3 (Main Contract)
├── Multi-Currency Support
│   ├── USDC Pool
│   ├── IDRX Pool
│   └── (Future: ETH, BTC, etc.)
│
├── Light Mode
│   ├── USDC → Aave (Conservative, 5-7% APY)
│   └── IDRX → Conservative Strategy (5-7% APY)
│
└── Pro Mode
    ├── USDC Options:
    │   ├── Low Risk: Aave (7-9% APY)
    │   ├── Medium Risk: Yearn/Beefy (10-15% APY)
    │   └── High Risk: Leveraged Yield (15-20% APY)
    │
    └── IDRX Options:
        ├── Low Risk: IDR-backed protocol (8-10% APY)
        ├── Medium Risk: Mixed strategy (12-15% APY)
        └── High Risk: High yield IDR (15-20% APY)
```

---

## Implementation Questions

Before I start implementing, I need clarity on:

### 1. IDRX Details
- **What is IDRX?** Is it:
  - IDR-backed stablecoin (like USDC but for Indonesian Rupiah)?
  - Tokenized IDR?
  - What network? (Base, Polygon, Ethereum?)
  - Contract address?

### 2. Pro Mode Risk Tiers
- **How many risk levels?**
  - 3 levels (Low, Medium, High)?
  - 5 levels (Conservative, Moderate, Balanced, Aggressive, Very Aggressive)?

- **User selection:**
  - User picks risk once per goal?
  - User can change risk level?
  - Different risk = different goal?

### 3. Mode Switching
- **Can user switch between Light/Pro?**
  - Per goal basis?
  - Account-wide setting?
  - Locked once chosen?

### 4. APY Differences
- **Light Mode APY**: Fixed 5-7%?
- **Pro Mode APY**: Variable based on risk?
- **How to handle volatility** in Pro mode?

### 5. Currency Exchange
- **IDRX/USDC conversion?**
  - Do users need to swap between them?
  - Fixed exchange rate or oracle-based?
  - Can goals mix currencies?

---

## Recommended Design (Option A)

### Goal-Based Mode Selection

```solidity
struct GoalConfig {
    address currency;        // USDC or IDRX
    GoalMode mode;          // Light or Pro
    RiskTier risk;          // Only for Pro mode
    uint256 targetAmount;
    uint256 duration;
}

enum GoalMode {
    Light,  // Conservative, stable returns
    Pro     // User-selected risk tier
}

enum RiskTier {
    None,           // For Light mode
    Low,            // Pro: 7-9% APY, Aave-like
    Medium,         // Pro: 10-15% APY, Yearn-like
    High            // Pro: 15-20% APY, High yield
}
```

### User Flow

```
User creates goal:
1. Pick currency (USDC or IDRX)
2. Pick mode (Light or Pro)
3. If Pro: Pick risk tier (Low/Med/High)
4. Set target & duration
5. Start saving!

Light Mode (USDC, $1000 target):
→ Auto-deploy to Aave
→ Earn 6% APY
→ Safe, predictable

Pro Mode (USDC, $1000 target, High Risk):
→ Deploy to high-yield strategy
→ Earn 18% APY (but more volatile)
→ User understands risk
```

---

## Alternative Design (Option B)

### Account-Level Mode

```solidity
struct UserProfile {
    GoalMode preferredMode;
    RiskTier defaultRisk;
    bool canAccessProMode;  // KYC/verification requirement?
}

// All goals under one mode per user
```

---

## Multi-Currency Implementation

### Approach 1: Separate Contracts (Simpler)

```
StackSaveUSDC.sol  → Handles USDC goals
StackSaveIDRX.sol  → Handles IDRX goals

Frontend: Routes based on currency selection
```

**Pros:**
- ✅ Simpler to implement
- ✅ Easier to audit
- ✅ Independent currency management

**Cons:**
- ❌ Code duplication
- ❌ Harder to add new currencies

### Approach 2: Unified Contract (Flexible)

```
StackSaveV3.sol → Handles all currencies

mapping(address => Pool) public currencyPools;

struct Pool {
    address token;
    IYieldStrategy lightStrategy;
    IYieldStrategy[] proStrategies;  // Low, Med, High
    uint256 totalDeposited;
}
```

**Pros:**
- ✅ Single source of truth
- ✅ Easy to add new currencies
- ✅ Shared liquidity management

**Cons:**
- ❌ More complex
- ❌ Higher gas costs
- ❌ Bigger attack surface

---

## Questions for You

Please answer these so I can implement correctly:

### A. IDRX Details
1. What is IDRX exactly? (stablecoin? tokenized IDR?)
2. What blockchain/network?
3. Contract address (if exists)?
4. Expected APY range for IDRX?

### B. Mode Design
1. **Preferred approach?**
   - [ ] Option A: Goal-based mode (each goal has its own mode)
   - [ ] Option B: Account-based mode (one mode for all goals)

2. **Risk tiers for Pro mode:**
   - [ ] 3 tiers (Low, Med, High)
   - [ ] 5 tiers (Very Low, Low, Med, High, Very High)
   - [ ] Other?

3. **Can users switch modes/risk?**
   - [ ] Yes, anytime
   - [ ] No, locked per goal
   - [ ] Yes, but with penalty

### C. Multi-Currency
1. **Preferred implementation?**
   - [ ] Approach 1: Separate contracts per currency
   - [ ] Approach 2: Unified multi-currency contract

2. **Currency exchange?**
   - [ ] Users can swap USDC ↔ IDRX within platform
   - [ ] No swap, separate pools
   - [ ] Use external DEX for swaps

3. **Additional currencies planned?**
   - [ ] Just USDC + IDRX
   - [ ] Will add more later (ETH, BTC, etc.)

### D. APY & Yields
1. **Light Mode APY targets:**
   - USDC: ___% APY
   - IDRX: ___% APY

2. **Pro Mode APY ranges:**
   - Low Risk: ___% APY
   - Medium Risk: ___% APY
   - High Risk: ___% APY

3. **Risk disclosure:**
   - [ ] Show volatility warnings
   - [ ] Require user acknowledgment
   - [ ] Show historical performance

---

## Example User Stories

### Story 1: Light Mode User (Sarah)
```
Sarah wants to save for a laptop ($1,000)
- Picks Light Mode (safe & simple)
- Chooses USDC
- Gets 6% APY guaranteed
- No need to think about risk
- Predictable outcome
```

### Story 2: Pro Mode User (Budi)
```
Budi wants aggressive growth ($5,000 goal)
- Picks Pro Mode
- Chooses IDRX (local currency)
- Selects High Risk tier
- Gets 18% APY potential
- Understands volatility
- Higher reward potential
```

### Story 3: Multi-Goal User (Ani)
```
Ani has 2 goals:
1. Emergency fund (Light Mode, USDC, conservative)
2. Investment goal (Pro Mode, IDRX, high risk)

Can she do both? Should she?
```

---

## What I Need From You

Please provide:

1. **IDRX specifications** (contract address, network, etc.)
2. **Your preferred architecture** (Option A or B, Approach 1 or 2)
3. **APY targets** for each mode/currency
4. **Risk tier structure** (how many tiers?)
5. **Any other currencies** planned for future?

Once you clarify, I'll implement V3 with full support for:
- ✅ Light Mode (stable, low risk)
- ✅ Pro Mode (user-selectable risk)
- ✅ USDC support
- ✅ IDRX support
- ✅ Multi-currency pools
- ✅ Risk-appropriate yield strategies

Let me know the details and I'll build it! 🚀
