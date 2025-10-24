# StackSave - Simple Deployment Guide (Base Sepolia)

Deploy your StackSave smart contracts to Base Sepolia testnet in 5 simple steps.

## Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation) installed
- MetaMask wallet with private key

---

## Step 1: Get Base Sepolia ETH

You need testnet ETH to pay for deployment gas fees.

**Option 1: Alchemy Faucet (Recommended)**
1. Visit: https://www.alchemy.com/faucets/base-sepolia
2. Connect your wallet
3. Request 0.1 testnet ETH

**Option 2: Base Faucet**
1. Visit: https://docs.base.org/tools/network-faucets
2. Follow instructions to get testnet ETH

**Verify you received funds:**
```bash
check-balance.bat
```

---

## Step 2: Get BaseScan API Key

This is required to verify your contracts on BaseScan.

1. Visit: https://basescan.org/myapikey
2. Sign up or log in
3. Create new API key (it's **FREE**)
4. Copy the API key

---

## Step 3: Get Your Private Key

1. Open MetaMask
2. Click on your account
3. Go to **Account Details**
4. Click **Export Private Key**
5. Enter your password
6. **Copy the private key** (without the `0x` prefix)

⚠️ **NEVER share your private key with anyone!**

---

## Step 4: Configure Environment

1. Copy `.env.example` to `.env`:
   ```bash
   copy .env.example .env
   ```

2. Open `.env` in a text editor

3. Fill in these 3 values:
   ```
   PRIVATE_KEY=your_private_key_here_without_0x
   RPC_URL=https://sepolia.base.org
   ETHERSCAN_API_KEY=your_basescan_api_key_here
   ```

4. Save and close the file

---

## Step 5: Deploy!

Run the deployment script:

```bash
deploy.bat
```

That's it! The script will:
- ✅ Deploy MockUSDC and MockIDRX (testnet tokens)
- ✅ Deploy StackSaveV3 contract
- ✅ Deploy SavingsToken and GoalNFT
- ✅ Deploy 8 yield strategies (4 for USDC, 4 for IDRX)
- ✅ Configure all contracts
- ✅ Verify contracts on BaseScan
- ✅ Display all contract addresses

---

## After Deployment

### Save Contract Addresses

The deployment will output all contract addresses. Copy them to:

1. **Backend `.env` file**:
   ```
   STACK_SAVE_V3_ADDRESS=0x...
   USDC_ADDRESS=0x...
   IDRX_ADDRESS=0x...
   ```

2. **Mobile app `.env` file**:
   ```
   NEXT_PUBLIC_STACK_SAVE_ADDRESS=0x...
   NEXT_PUBLIC_USDC_ADDRESS=0x...
   NEXT_PUBLIC_IDRX_ADDRESS=0x...
   ```

### View on BaseScan

Visit BaseScan to see your deployed contracts:
```
https://sepolia.basescan.org/address/YOUR_CONTRACT_ADDRESS
```

---

## Testing Your Deployment

Run the test suite to verify everything works:

```bash
test.bat
```

---

## Get Test Tokens

To test the app, you'll need test USDC and IDRX:

1. Deploy the TokenFaucet (if not already deployed):
   ```bash
   forge script script/DeployFaucet.s.sol:DeployFaucet --rpc-url %RPC_URL% --private-key %PRIVATE_KEY% --broadcast
   ```

2. Visit the faucet contract on BaseScan
3. Call `claimUsdc()` or `claimIdrx()` to get 1000 test tokens

---

## Troubleshooting

### "PRIVATE_KEY not set in .env"
- Make sure you copied `.env.example` to `.env`
- Make sure you filled in your private key

### "Insufficient funds"
- Get more testnet ETH from the faucets (Step 1)
- Check your balance with `check-balance.bat`

### "Verification failed"
- This is okay! Contracts are deployed, just not verified
- You can manually verify later on BaseScan

### Deployment fails
- Check your internet connection
- Make sure RPC URL is correct: `https://sepolia.base.org`
- Try again (sometimes RPCs are slow)

---

## Clean Build Artifacts

If you need to clean up and redeploy:

```bash
clean.bat
```

---

## Need Help?

- **Foundry Docs**: https://book.getfoundry.sh/
- **Base Docs**: https://docs.base.org/
- **BaseScan**: https://sepolia.basescan.org/

---

**That's it! You're ready to save with StackSave! 🚀**
