// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {StackSaveV3} from "../src/StackSaveV3.sol";
import {MockUSDC} from "../src/MockUSDC.sol";
import {MockIDRX} from "../src/MockIDRX.sol";
import {MockYieldStrategy} from "../src/strategies/MockYieldStrategy.sol";

/**
 * @title DeployStackSaveV3
 * @notice Deployment script for StackSaveV3 with multi-mode & multi-currency support
 * @dev Supports both testnet (with mocks) and mainnet (with real protocols)
 */
contract DeployStackSaveV3 is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        vm.startBroadcast(deployerPrivateKey);

        console.log("Deploying StackSaveV3...");
        console.log("Deployer:", deployer);

        // ============ Configuration ============

        // Protocol addresses
        address rewardPool = vm.envOr("REWARD_POOL_ADDRESS", deployer);
        address treasury = vm.envOr("TREASURY_ADDRESS", deployer);

        console.log("\n=== Configuration ===");
        console.log("Reward Pool:", rewardPool);
        console.log("Treasury:", treasury);

        // ============ Token Addresses ============

        // Check if we should use existing tokens or deploy mocks
        bool useMocks = vm.envOr("USE_MOCKS", true);
        address usdcAddress = vm.envOr("USDC_ADDRESS", address(0));
        address idrxAddress = vm.envOr("IDRX_ADDRESS", address(0));

        MockUSDC usdc;
        MockIDRX idrx;

        if (useMocks || usdcAddress == address(0)) {
            console.log("\n=== Deploying Mock Tokens ===");
            usdc = new MockUSDC();
            idrx = new MockIDRX();
            console.log("MockUSDC:", address(usdc));
            console.log("MockIDRX:", address(idrx));
            usdcAddress = address(usdc);
            idrxAddress = address(idrx);
        } else {
            console.log("\n=== Using Existing Tokens ===");
            console.log("USDC:", usdcAddress);
            console.log("IDRX:", idrxAddress);
        }

        // ============ Deploy StackSaveV3 ============

        console.log("\n=== Deploying StackSaveV3 ===");
        StackSaveV3 stackSave = new StackSaveV3(rewardPool, treasury);
        console.log("StackSaveV3 deployed at:", address(stackSave));

        // Get deployed contracts
        address savingsToken = address(stackSave.SAVINGS_TOKEN());
        address goalNft = address(stackSave.GOAL_NFT());
        console.log("SavingsToken:", savingsToken);
        console.log("GoalNFT:", goalNft);

        // ============ Deploy Yield Strategies ============

        console.log("\n=== Deploying Yield Strategies ===");

        // USDC Strategies with matching APY values
        MockYieldStrategy usdcLiteStrategy = new MockYieldStrategy(usdcAddress, 600);        // 6% APY
        MockYieldStrategy usdcProLowStrategy = new MockYieldStrategy(usdcAddress, 800);      // 8% APY
        MockYieldStrategy usdcProMediumStrategy = new MockYieldStrategy(usdcAddress, 1250);  // 12.5% APY
        MockYieldStrategy usdcProHighStrategy = new MockYieldStrategy(usdcAddress, 1750);    // 17.5% APY

        console.log("USDC Lite Strategy:", address(usdcLiteStrategy), "(6% APY)");
        console.log("USDC Pro Low Strategy:", address(usdcProLowStrategy), "(8% APY)");
        console.log("USDC Pro Medium Strategy:", address(usdcProMediumStrategy), "(12.5% APY)");
        console.log("USDC Pro High Strategy:", address(usdcProHighStrategy), "(17.5% APY)");

        // IDRX Strategies with matching APY values
        MockYieldStrategy idrxLiteStrategy = new MockYieldStrategy(idrxAddress, 600);        // 6% APY
        MockYieldStrategy idrxProLowStrategy = new MockYieldStrategy(idrxAddress, 800);      // 8% APY
        MockYieldStrategy idrxProMediumStrategy = new MockYieldStrategy(idrxAddress, 1250);  // 12.5% APY
        MockYieldStrategy idrxProHighStrategy = new MockYieldStrategy(idrxAddress, 1750);    // 17.5% APY

        console.log("IDRX Lite Strategy:", address(idrxLiteStrategy), "(6% APY)");
        console.log("IDRX Pro Low Strategy:", address(idrxProLowStrategy), "(8% APY)");
        console.log("IDRX Pro Medium Strategy:", address(idrxProMediumStrategy), "(12.5% APY)");
        console.log("IDRX Pro High Strategy:", address(idrxProHighStrategy), "(17.5% APY)");

        // ============ Configure StackSaveV3 ============

        console.log("\n=== Configuring StackSaveV3 ===");

        // Add USDC currency
        console.log("Adding USDC currency...");
        stackSave.addCurrency(usdcAddress, address(usdcLiteStrategy));

        stackSave.setStrategy(
            usdcAddress,
            StackSaveV3.GoalMode.Pro,
            StackSaveV3.RiskTier.Low,
            address(usdcProLowStrategy)
        );
        stackSave.setStrategy(
            usdcAddress,
            StackSaveV3.GoalMode.Pro,
            StackSaveV3.RiskTier.Medium,
            address(usdcProMediumStrategy)
        );
        stackSave.setStrategy(
            usdcAddress,
            StackSaveV3.GoalMode.Pro,
            StackSaveV3.RiskTier.High,
            address(usdcProHighStrategy)
        );

        // Add IDRX currency
        console.log("Adding IDRX currency...");
        stackSave.addCurrency(idrxAddress, address(idrxLiteStrategy));

        stackSave.setStrategy(
            idrxAddress,
            StackSaveV3.GoalMode.Pro,
            StackSaveV3.RiskTier.Low,
            address(idrxProLowStrategy)
        );
        stackSave.setStrategy(
            idrxAddress,
            StackSaveV3.GoalMode.Pro,
            StackSaveV3.RiskTier.Medium,
            address(idrxProMediumStrategy)
        );
        stackSave.setStrategy(
            idrxAddress,
            StackSaveV3.GoalMode.Pro,
            StackSaveV3.RiskTier.High,
            address(idrxProHighStrategy)
        );

        // Transfer ownership of strategies to StackSave
        console.log("\n=== Transferring Strategy Ownership ===");
        usdcLiteStrategy.transferOwnership(address(stackSave));
        usdcProLowStrategy.transferOwnership(address(stackSave));
        usdcProMediumStrategy.transferOwnership(address(stackSave));
        usdcProHighStrategy.transferOwnership(address(stackSave));
        idrxLiteStrategy.transferOwnership(address(stackSave));
        idrxProLowStrategy.transferOwnership(address(stackSave));
        idrxProMediumStrategy.transferOwnership(address(stackSave));
        idrxProHighStrategy.transferOwnership(address(stackSave));
        console.log("All strategies ownership transferred to StackSaveV3");

        // Fund strategies for yield (if using mocks)
        if (useMocks && address(usdc) != address(0)) {
            console.log("\n=== Funding Strategies for Yield ===");
            uint256 fundingAmount = 100_000 * 1e6; // 100k tokens per strategy

            usdc.mint(address(usdcLiteStrategy), fundingAmount);
            usdc.mint(address(usdcProLowStrategy), fundingAmount);
            usdc.mint(address(usdcProMediumStrategy), fundingAmount);
            usdc.mint(address(usdcProHighStrategy), fundingAmount);

            idrx.mint(address(idrxLiteStrategy), 1_500_000_000 * 1e6); // 1.5B IDRX
            idrx.mint(address(idrxProLowStrategy), 1_500_000_000 * 1e6);
            idrx.mint(address(idrxProMediumStrategy), 1_500_000_000 * 1e6);
            idrx.mint(address(idrxProHighStrategy), 1_500_000_000 * 1e6);

            console.log("Strategies funded with initial liquidity");
        }

        vm.stopBroadcast();

        // ============ Deployment Summary ============

        console.log("\n===========================================");
        console.log("=== StackSaveV3 Deployment Summary ===");
        console.log("===========================================");
        console.log("\nCore Contracts:");
        console.log("  StackSaveV3:", address(stackSave));
        console.log("  SavingsToken:", savingsToken);
        console.log("  GoalNFT:", goalNft);

        console.log("\nTokens:");
        console.log("  USDC:", usdcAddress);
        console.log("  IDRX:", idrxAddress);

        console.log("\nUSDC Strategies:");
        console.log("  Lite Mode:", address(usdcLiteStrategy));
        console.log("  Pro Low Risk:", address(usdcProLowStrategy));
        console.log("  Pro Medium Risk:", address(usdcProMediumStrategy));
        console.log("  Pro High Risk:", address(usdcProHighStrategy));

        console.log("\nIDRX Strategies:");
        console.log("  Lite Mode:", address(idrxLiteStrategy));
        console.log("  Pro Low Risk:", address(idrxProLowStrategy));
        console.log("  Pro Medium Risk:", address(idrxProMediumStrategy));
        console.log("  Pro High Risk:", address(idrxProHighStrategy));

        console.log("\nProtocol Addresses:");
        console.log("  Reward Pool:", rewardPool);
        console.log("  Treasury:", treasury);

        console.log("\n===========================================");
        console.log("=== Copy these to your .env file ===");
        console.log("===========================================");
        console.log("STACK_SAVE_V3_ADDRESS=", address(stackSave));
        console.log("SAVINGS_TOKEN_ADDRESS=", savingsToken);
        console.log("GOAL_NFT_ADDRESS=", goalNft);
        console.log("USDC_ADDRESS=", usdcAddress);
        console.log("IDRX_ADDRESS=", idrxAddress);
        console.log("USDC_LITE_STRATEGY=", address(usdcLiteStrategy));
        console.log("IDRX_LITE_STRATEGY=", address(idrxLiteStrategy));
        console.log("\n===========================================");

        // Save deployment to file
        string memory deploymentInfo = string(
            abi.encodePacked(
                "# StackSaveV3 Deployment\n\n",
                "## Core Contracts\n",
                "- StackSaveV3: ", vm.toString(address(stackSave)), "\n",
                "- SavingsToken: ", vm.toString(savingsToken), "\n",
                "- GoalNFT: ", vm.toString(goalNft), "\n\n",
                "## Tokens\n",
                "- USDC: ", vm.toString(usdcAddress), "\n",
                "- IDRX: ", vm.toString(idrxAddress), "\n\n",
                "## Features\n",
                "- Lite Mode: Conservative yields (6% APY)\n",
                "- Pro Mode: Risk-tiered yields (8-17.5% APY)\n",
                "- Multi-currency: USDC & IDRX support\n",
                "- Streak bonuses: +2% APY for consistent savers\n"
            )
        );

        console.log("\nDeployment completed successfully!");
    }
}
