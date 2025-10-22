#!/bin/bash

# Load .env file
if [ -f .env ]; then
    export $(cat .env | grep -v '^#' | xargs)
fi

# Deploy to Base Sepolia
echo "Deploying to Base Sepolia..."
forge script script/DeployStackSave.s.sol:DeployStackSave \
  --rpc-url $RPC_URL \
  --broadcast \
  --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY \
  -vvvv
