// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {TokenFaucet} from "../src/TokenFaucet.sol";
import {MockUSDC} from "../src/MockUSDC.sol";
import {MockIDRX} from "../src/MockIDRX.sol";

/**
 * @title DeployFaucet
 * @notice Deploy TokenFaucet for testnet
 */
contract DeployFaucet is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        // Get token addresses from env
        address usdcAddress = vm.envAddress("USDC_ADDRESS");
        address idrxAddress = vm.envAddress("IDRX_ADDRESS");

        require(usdcAddress != address(0), "USDC_ADDRESS not set");
        require(idrxAddress != address(0), "IDRX_ADDRESS not set");

        vm.startBroadcast(deployerPrivateKey);

        console.log("Deploying TokenFaucet to Flow EVM Testnet...");
        console.log("Deployer:", deployer);
        console.log("USDC Address:", usdcAddress);
        console.log("IDRX Address:", idrxAddress);

        // Deploy Faucet
        TokenFaucet faucet = new TokenFaucet(usdcAddress, idrxAddress);
        console.log("TokenFaucet deployed at:", address(faucet));

        // Get token instances
        MockUSDC usdc = MockUSDC(usdcAddress);
        MockIDRX idrx = MockIDRX(idrxAddress);

        // Fund faucet with initial liquidity
        uint256 usdcFunding = 1_000_000 * 1e6; // 1M USDC
        uint256 idrxFunding = 15_000_000_000 * 1e6; // 15B IDRX (~$1M)

        console.log("\nFunding faucet with initial liquidity...");
        usdc.mint(address(faucet), usdcFunding);
        idrx.mint(address(faucet), idrxFunding);

        console.log("Funded faucet with:", usdcFunding / 1e6, "USDC");
        console.log("Funded faucet with:", idrxFunding / 1e6, "IDRX");

        // Display faucet configuration
        console.log("\n=== Faucet Configuration ===");
        console.log("USDC per claim:", faucet.usdcClaimAmount() / 1e6, "USDC");
        console.log("IDRX per claim:", faucet.idrxClaimAmount() / 1e6, "IDRX");
        console.log("Cooldown period:", faucet.cooldownPeriod() / 1 hours, "hours");
        console.log("Daily claim limit:", faucet.dailyClaimLimit());

        // Calculate how many users can claim
        uint256 maxUsers = usdcFunding / faucet.usdcClaimAmount();
        console.log("\nMax users (USDC limit):", maxUsers);

        vm.stopBroadcast();

        // Print deployment summary
        console.log("\n===========================================");
        console.log("=== Faucet Deployment Summary ===");
        console.log("===========================================");
        console.log("TokenFaucet:", address(faucet));
        console.log("USDC Address:", usdcAddress);
        console.log("IDRX Address:", idrxAddress);
        console.log("\n=== Copy to .env ===");
        console.log("FAUCET_ADDRESS=", address(faucet));
        console.log("\n=== Frontend Integration ===");
        console.log("Users can call: faucet.claimTokens()");
        console.log("Check eligibility: faucet.canUserClaim(address)");
        console.log("Get claim info: faucet.getUserClaimInfo(address)");
        console.log("===========================================");
    }
}
