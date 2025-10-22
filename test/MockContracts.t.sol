// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/MockUSDC.sol";
import "../src/MockIDRX.sol";
import "../src/MockAavePool.sol";
import "../src/MockAToken.sol";

/**
 * @title MockContractsTest
 * @notice Test suite for mock contracts (USDC, IDRX, AavePool)
 */
contract MockContractsTest is Test {
    MockUSDC public usdc;
    MockIDRX public idrx;
    MockAavePool public aavePool;
    MockAToken public aUSDC;
    MockAToken public aIDRX;

    address public user1 = address(0x1);
    address public user2 = address(0x2);

    function setUp() public {
        // Deploy mock tokens
        usdc = new MockUSDC();
        idrx = new MockIDRX();

        // Deploy mock Aave pool
        aavePool = new MockAavePool();

        // Register assets in pool
        aavePool.registerAsset(address(usdc), "Aave USDC", "aUSDC");
        aavePool.registerAsset(address(idrx), "Aave IDRX", "aIDRX");

        // Get aToken addresses
        aUSDC = MockAToken(aavePool.getAToken(address(usdc)));
        aIDRX = MockAToken(aavePool.getAToken(address(idrx)));

        // Fund users
        usdc.mint(user1, 10000 * 1e6); // 10,000 USDC
        idrx.mint(user1, 150_000_000 * 1e6); // 150M IDRX (~$10k)

        usdc.mint(user2, 5000 * 1e6); // 5,000 USDC
        idrx.mint(user2, 75_000_000 * 1e6); // 75M IDRX (~$5k)
    }

    function testMockUSDC() public {
        // Check decimals
        assertEq(usdc.decimals(), 6, "USDC should have 6 decimals");

        // Check initial supply
        assertGt(usdc.totalSupply(), 0, "USDC should have supply");

        // Check mint
        uint256 balanceBefore = usdc.balanceOf(user1);
        usdc.mint(user1, 1000 * 1e6);
        assertEq(usdc.balanceOf(user1), balanceBefore + 1000 * 1e6, "Mint should work");
    }

    function testMockIDRX() public {
        // Check decimals
        assertEq(idrx.decimals(), 6, "IDRX should have 6 decimals");

        // Check initial supply
        assertGt(idrx.totalSupply(), 0, "IDRX should have supply");

        // Check mint
        uint256 balanceBefore = idrx.balanceOf(user1);
        idrx.mint(user1, 15_000_000 * 1e6); // 15M IDRX
        assertEq(
            idrx.balanceOf(user1),
            balanceBefore + 15_000_000 * 1e6,
            "Mint should work"
        );
    }

    function testMockAavePoolSupply() public {
        vm.startPrank(user1);

        uint256 depositAmount = 1000 * 1e6; // 1000 USDC

        // Approve pool
        usdc.approve(address(aavePool), depositAmount);

        // Supply to pool
        aavePool.supply(address(usdc), depositAmount, user1, 0);

        // Check aToken balance
        assertEq(
            aUSDC.balanceOf(user1),
            depositAmount,
            "User should receive aUSDC"
        );

        vm.stopPrank();
    }

    function testMockAavePoolWithdraw() public {
        vm.startPrank(user1);

        uint256 depositAmount = 1000 * 1e6; // 1000 USDC

        // Supply
        usdc.approve(address(aavePool), depositAmount);
        aavePool.supply(address(usdc), depositAmount, user1, 0);

        // Withdraw
        uint256 withdrawn = aavePool.withdraw(address(usdc), depositAmount, user1);

        // Check withdrawn amount
        assertEq(withdrawn, depositAmount, "Should withdraw full amount");

        // Check aToken balance
        assertEq(aUSDC.balanceOf(user1), 0, "aUSDC should be burned");

        vm.stopPrank();
    }

    function testYieldAccrual() public {
        vm.startPrank(user1);

        uint256 depositAmount = 1000 * 1e6; // 1000 USDC

        // Supply
        usdc.approve(address(aavePool), depositAmount);
        aavePool.supply(address(usdc), depositAmount, user1, 0);

        uint256 balanceBefore = aUSDC.balanceOf(user1);

        // Fast forward 1 year
        vm.warp(block.timestamp + 365 days);

        // Update index to accrue interest
        aUSDC.updateLiquidityIndex();

        uint256 balanceAfter = aUSDC.balanceOf(user1);

        // Should earn ~6% APY
        assertGt(balanceAfter, balanceBefore, "Should earn yield");

        // Calculate expected yield (approximately)
        uint256 expectedYield = (depositAmount * 600) / 10000; // 6% of deposit
        uint256 actualYield = balanceAfter - balanceBefore;

        // Allow 1% margin of error
        assertApproxEqRel(
            actualYield,
            expectedYield,
            0.01e18,
            "Yield should be ~6% APY"
        );

        vm.stopPrank();
    }

    function testIDRXPool() public {
        vm.startPrank(user1);

        uint256 depositAmount = 15_000_000 * 1e6; // 15M IDRX (~$1000)

        // Approve pool
        idrx.approve(address(aavePool), depositAmount);

        // Supply to pool
        aavePool.supply(address(idrx), depositAmount, user1, 0);

        // Check aIDRX balance
        assertEq(
            aIDRX.balanceOf(user1),
            depositAmount,
            "User should receive aIDRX"
        );

        // Fast forward time
        vm.warp(block.timestamp + 30 days);
        aIDRX.updateLiquidityIndex();

        // Should earn yield
        assertGt(
            aIDRX.balanceOf(user1),
            depositAmount,
            "Should earn IDRX yield"
        );

        vm.stopPrank();
    }

    function testMultipleUsers() public {
        uint256 user1Deposit = 1000 * 1e6;
        uint256 user2Deposit = 500 * 1e6;

        // User 1 supplies
        vm.startPrank(user1);
        usdc.approve(address(aavePool), user1Deposit);
        aavePool.supply(address(usdc), user1Deposit, user1, 0);
        vm.stopPrank();

        // User 2 supplies
        vm.startPrank(user2);
        usdc.approve(address(aavePool), user2Deposit);
        aavePool.supply(address(usdc), user2Deposit, user2, 0);
        vm.stopPrank();

        // Fast forward
        vm.warp(block.timestamp + 180 days);
        aUSDC.updateLiquidityIndex();

        // Both should earn proportional yield
        uint256 user1Balance = aUSDC.balanceOf(user1);
        uint256 user2Balance = aUSDC.balanceOf(user2);

        assertGt(user1Balance, user1Deposit, "User1 should earn yield");
        assertGt(user2Balance, user2Deposit, "User2 should earn yield");

        // User1 should have ~2x the balance of User2
        assertApproxEqRel(
            user1Balance,
            user2Balance * 2,
            0.01e18,
            "Yield should be proportional"
        );
    }
}
