// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/MockUSDC.sol";
import "../src/MockIDRX.sol";
import "../src/MockAavePool.sol";
import "../src/MockAToken.sol";

/**
 * @title DeployMocks
 * @notice Deployment script for mock contracts (testing/development)
 * @dev Deploys MockUSDC, MockIDRX, and MockAavePool with registered assets
 */
contract DeployMocks is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);

        // 1. Deploy Mock Tokens
        console.log("Deploying Mock Tokens...");
        MockUSDC usdc = new MockUSDC();
        console.log("MockUSDC deployed at:", address(usdc));

        MockIDRX idrx = new MockIDRX();
        console.log("MockIDRX deployed at:", address(idrx));

        // 2. Deploy Mock Aave Pool
        console.log("\nDeploying MockAavePool...");
        MockAavePool aavePool = new MockAavePool();
        console.log("MockAavePool deployed at:", address(aavePool));

        // 3. Register assets in pool
        console.log("\nRegistering assets in MockAavePool...");
        aavePool.registerAsset(address(usdc), "Aave USDC", "aUSDC");
        address aUSDC = aavePool.getAToken(address(usdc));
        console.log("aUSDC deployed at:", aUSDC);

        aavePool.registerAsset(address(idrx), "Aave IDRX", "aIDRX");
        address aIDRX = aavePool.getAToken(address(idrx));
        console.log("aIDRX deployed at:", aIDRX);

        // 4. Fund pool with initial liquidity for yield
        console.log("\nFunding pool with initial liquidity...");
        uint256 usdcLiquidity = 100_000 * 1e6; // 100k USDC
        uint256 idrxLiquidity = 1_500_000_000 * 1e6; // 1.5B IDRX (~$100k)

        usdc.approve(address(aavePool), usdcLiquidity);
        aavePool.fundYield(address(usdc), usdcLiquidity);
        console.log("Funded pool with", usdcLiquidity / 1e6, "USDC");

        idrx.approve(address(aavePool), idrxLiquidity);
        aavePool.fundYield(address(idrx), idrxLiquidity);
        console.log("Funded pool with", idrxLiquidity / 1e6, "IDRX");

        vm.stopBroadcast();

        // Print summary
        console.log("\n=== Deployment Summary ===");
        console.log("MockUSDC:", address(usdc));
        console.log("MockIDRX:", address(idrx));
        console.log("MockAavePool:", address(aavePool));
        console.log("aUSDC:", aUSDC);
        console.log("aIDRX:", aIDRX);
        console.log("\n=== Copy these to your .env file ===");
        console.log("USDC_ADDRESS=", address(usdc));
        console.log("IDRX_ADDRESS=", address(idrx));
        console.log("AAVE_POOL_ADDRESS=", address(aavePool));
        console.log("AUSDC_ADDRESS=", aUSDC);
        console.log("AIDRX_ADDRESS=", aIDRX);
    }
}
