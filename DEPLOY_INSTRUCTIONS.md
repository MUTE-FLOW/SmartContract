# 🚀 Deployment Instructions for Base Sepolia

## ✅ Pre-Deployment Checklist

- [x] Contracts compiled successfully
- [x] All tests passing (22/22)
- [x] Dry run successful
- [ ] Have Base Sepolia ETH (~0.001 ETH minimum)
- [ ] Private key configured
- [ ] BaseScan API key configured (optional, for verification)

## 📋 Required Before Deploy

### 1. Get Base Sepolia ETH (Testnet)

Visit one of these faucets:
- **Alchemy**: https://www.alchemy.com/faucets/base-sepolia
- **Base Docs**: https://docs.base.org/tools/network-faucets
- **Coinbase**: https://portal.cdp.coinbase.com/products/faucet

You need at least **0.001 ETH** on Base Sepolia.

### 2. Check Your Wallet Balance

Before deploying, verify you have enough Base Sepolia ETH:

```bash
# Replace with your wallet address
cast balance YOUR_WALLET_ADDRESS --rpc-url https://sepolia.base.org
```

Expected: Should show > 1000000000000000 (0.001 ETH in wei)

## 🔐 Secure Deployment Methods

### Method 1: Using Interactive Private Key (RECOMMENDED)

This is the safest method as your private key won't be saved in command history:

```bash
forge script script/DeployStackSave.s.sol:DeployStackSave \
  --rpc-url https://sepolia.base.org \
  --broadcast \
  --verify \
  --etherscan-api-key YOUR_BASESCAN_API_KEY \
  --interactive
```

When prompted, enter your private key (with or without 0x prefix).

### Method 2: Using Keystore (Most Secure)

Create an encrypted keystore file:

```bash
# Create keystore
cast wallet import deployer --interactive

# Deploy using keystore
forge script script/DeployStackSave.s.sol:DeployStackSave \
  --rpc-url https://sepolia.base.org \
  --broadcast \
  --verify \
  --etherscan-api-key YOUR_BASESCAN_API_KEY \
  --account deployer \
  --sender YOUR_WALLET_ADDRESS
```

### Method 3: Using Ledger Hardware Wallet

```bash
forge script script/DeployStackSave.s.sol:DeployStackSave \
  --rpc-url https://sepolia.base.org \
  --broadcast \
  --ledger \
  --sender YOUR_LEDGER_ADDRESS
```

### Method 4: Direct Private Key (⚠️ NOT RECOMMENDED for production)

Only use for testing or if you understand the security risks:

```bash
forge script script/DeployStackSave.s.sol:DeployStackSave \
  --rpc-url https://sepolia.base.org \
  --private-key YOUR_PRIVATE_KEY \
  --broadcast \
  --verify \
  --etherscan-api-key YOUR_BASESCAN_API_KEY
```

⚠️ **WARNING**: This will save your private key in command history!

## 📝 Step-by-Step Deployment

### Step 1: Dry Run (Test Without Broadcasting)

```bash
forge script script/DeployStackSave.s.sol:DeployStackSave \
  --rpc-url https://sepolia.base.org
```

Expected output:
```
✅ SIMULATION COMPLETE
✅ Estimated gas: ~0.00004 ETH
✅ All contracts: StackSave, SavingsToken, GoalNFT, MockUSDC
```

### Step 2: Deploy for Real

Choose one of the secure methods above. Example with interactive:

```bash
forge script script/DeployStackSave.s.sol:DeployStackSave \
  --rpc-url https://sepolia.base.org \
  --broadcast \
  --verify \
  --etherscan-api-key YOUR_BASESCAN_API_KEY \
  --interactive \
  -vvvv
```

### Step 3: Save Deployment Addresses

After successful deployment, save the output:

```
StackSave: 0x...
SavingsToken: 0x...
GoalNFT: 0x...
MockUSDC: 0x...
```

## 🔍 Verify Deployment

### Check on BaseScan

Visit https://sepolia.basescan.org and search for your deployed contracts.

### Interact with Contract

```bash
# Check StackSave contract
cast call STACKSAVE_ADDRESS "savingsToken()" --rpc-url https://sepolia.base.org

# Create a test goal (requires USDC approval first)
cast send STACKSAVE_ADDRESS "createGoal(string,uint256,uint256)" \
  "Test Goal" 1000000000 30 \
  --rpc-url https://sepolia.base.org \
  --private-key YOUR_PRIVATE_KEY
```

## 📊 Estimated Costs

- **Deployment Gas**: ~7.4M gas units
- **Cost on Base Sepolia**: ~0.00004 ETH (~$0.10 at $2500/ETH)
- **Verification**: Free

## 🐛 Troubleshooting

### Error: "insufficient funds"
- Get more Base Sepolia ETH from faucets

### Error: "nonce too low"
- Wait a few seconds and retry

### Error: "verification failed"
- Check BaseScan API key
- Try manual verification on BaseScan website

### Error: "private key not found"
- Use `--interactive` or `--private-key` flag

## 📚 After Deployment

1. **Update frontend config** with deployed addresses
2. **Test all functions**:
   - Create goal
   - Make deposit
   - Check interest accrual
   - Test withdrawal
3. **Fund interest pool** if needed:
   ```bash
   cast send STACKSAVE_ADDRESS "fundInterestPool(uint256)" 1000000000 \
     --rpc-url https://sepolia.base.org \
     --private-key YOUR_PRIVATE_KEY
   ```

## 🎉 Success!

Your smart contracts are now live on Base Sepolia!

Next steps:
- Connect your frontend to deployed contracts
- Test all features thoroughly
- Consider audit before mainnet deployment
