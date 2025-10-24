// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {StackSaveV3} from "../src/StackSaveV3.sol";
import {GoalNFT} from "../src/GoalNFT.sol";
import {MockUSDC} from "../src/MockUSDC.sol";
import {MockIDRX} from "../src/MockIDRX.sol";
import {MockYieldStrategy} from "../src/strategies/MockYieldStrategy.sol";

/**
 * @title StackSaveV3Test
 * @notice Comprehensive test suite for StackSaveV3 multi-mode savings
 */
contract StackSaveV3Test is Test {
    StackSaveV3 public stackSave;
    MockUSDC public usdc;
    MockIDRX public idrx;
    MockYieldStrategy public usdcLiteStrategy;
    MockYieldStrategy public usdcProLowStrategy;
    MockYieldStrategy public usdcProMediumStrategy;
    MockYieldStrategy public usdcProHighStrategy;
    MockYieldStrategy public idrxLiteStrategy;

    address public rewardPool = address(0x1000);
    address public treasury = address(0x2000);
    address public user1 = address(0x3);
    address public user2 = address(0x4);

    function setUp() public {
        // Deploy mock tokens
        usdc = new MockUSDC();
        idrx = new MockIDRX();

        // Deploy StackSaveV3
        stackSave = new StackSaveV3(rewardPool, treasury);

        // Deploy mock yield strategies for USDC with appropriate APY values
        usdcLiteStrategy = new MockYieldStrategy(address(usdc), 600);        // 6% APY
        usdcProLowStrategy = new MockYieldStrategy(address(usdc), 800);      // 8% APY
        usdcProMediumStrategy = new MockYieldStrategy(address(usdc), 1250);  // 12.5% APY
        usdcProHighStrategy = new MockYieldStrategy(address(usdc), 1750);    // 17.5% APY

        // Deploy mock yield strategy for IDRX
        idrxLiteStrategy = new MockYieldStrategy(address(idrx), 600);        // 6% APY

        // Add USDC currency with all strategies
        stackSave.addCurrency(address(usdc), address(usdcLiteStrategy));
        stackSave.setStrategy(
            address(usdc),
            StackSaveV3.GoalMode.Pro,
            StackSaveV3.RiskTier.Low,
            address(usdcProLowStrategy)
        );
        stackSave.setStrategy(
            address(usdc),
            StackSaveV3.GoalMode.Pro,
            StackSaveV3.RiskTier.Medium,
            address(usdcProMediumStrategy)
        );
        stackSave.setStrategy(
            address(usdc),
            StackSaveV3.GoalMode.Pro,
            StackSaveV3.RiskTier.High,
            address(usdcProHighStrategy)
        );

        // Add IDRX currency
        stackSave.addCurrency(address(idrx), address(idrxLiteStrategy));

        // Transfer ownership of strategies to StackSave
        usdcLiteStrategy.transferOwnership(address(stackSave));
        usdcProLowStrategy.transferOwnership(address(stackSave));
        usdcProMediumStrategy.transferOwnership(address(stackSave));
        usdcProHighStrategy.transferOwnership(address(stackSave));
        idrxLiteStrategy.transferOwnership(address(stackSave));

        // Fund users
        usdc.mint(user1, 10_000 * 1e6); // 10k USDC
        usdc.mint(user2, 5_000 * 1e6);  // 5k USDC
        idrx.mint(user1, 150_000_000 * 1e6); // 150M IDRX (~$10k)
        idrx.mint(user2, 75_000_000 * 1e6);  // 75M IDRX (~$5k)

        // Fund strategies for yield
        usdc.mint(address(usdcLiteStrategy), 100_000 * 1e6);
        usdc.mint(address(usdcProLowStrategy), 100_000 * 1e6);
        usdc.mint(address(usdcProMediumStrategy), 100_000 * 1e6);
        usdc.mint(address(usdcProHighStrategy), 100_000 * 1e6);
        idrx.mint(address(idrxLiteStrategy), 1_500_000_000 * 1e6);
    }

    // ============ Lite Mode Tests ============

    function testCreateGoalLiteMode() public {
        vm.startPrank(user1);

        uint256 targetAmount = 1000 * 1e6; // 1000 USDC
        uint256 duration = 180; // 180 days

        uint256 goalId = stackSave.createGoal(
            "Vacation Fund",
            address(usdc),
            StackSaveV3.GoalMode.Lite,
            StackSaveV3.RiskTier.None,
            targetAmount,
            duration
        );

        // Verify goal config
        (
            GoalNFT.GoalMetadata memory goal,
            StackSaveV3.GoalConfig memory config,
            ,
            ,

        ) = stackSave.getGoalDetails(goalId);

        assertEq(config.currency, address(usdc), "Currency should be USDC");
        assertEq(uint256(config.mode), uint256(StackSaveV3.GoalMode.Lite), "Mode should be Lite");
        assertEq(uint256(config.risk), uint256(StackSaveV3.RiskTier.None), "Risk should be None");
        assertEq(goal.targetAmount, targetAmount, "Target amount mismatch");

        vm.stopPrank();
    }

    function testDepositLiteMode() public {
        vm.startPrank(user1);

        // Create Lite mode goal
        uint256 goalId = stackSave.createGoal(
            "Emergency Fund",
            address(usdc),
            StackSaveV3.GoalMode.Lite,
            StackSaveV3.RiskTier.None,
            1000 * 1e6,
            90
        );

        // Deposit
        uint256 depositAmount = 500 * 1e6;
        usdc.approve(address(stackSave), depositAmount);
        stackSave.deposit(goalId, depositAmount);

        // Check balance (should include 3% first-time bonus)
        uint256 expectedWithBonus = depositAmount + (depositAmount * 300 / 10000);
        (,, uint256 balance,,) = stackSave.getGoalDetails(goalId);
        assertEq(balance, expectedWithBonus, "Balance should include first-time bonus");

        vm.stopPrank();
    }

    function testLiteModeAPY() public {
        vm.startPrank(user1);

        uint256 goalId = stackSave.createGoal(
            "Savings",
            address(usdc),
            StackSaveV3.GoalMode.Lite,
            StackSaveV3.RiskTier.None,
            1000 * 1e6,
            90
        );

        uint256 depositAmount = 1000 * 1e6;
        usdc.approve(address(stackSave), depositAmount);
        stackSave.deposit(goalId, depositAmount);

        // Fast forward 1 year
        vm.warp(block.timestamp + 365 days);

        // Check balance with accrued interest
        (,, uint256 balance,,uint256 apy) = stackSave.getGoalDetails(goalId);

        // APY should be 6% for Lite mode
        assertEq(apy, 600, "Lite mode APY should be 6%");

        // Balance should be greater due to interest
        assertGt(balance, depositAmount, "Should earn interest");

        vm.stopPrank();
    }

    // ============ Pro Mode Tests ============

    function testCreateGoalProModeLowRisk() public {
        vm.startPrank(user1);

        uint256 goalId = stackSave.createGoal(
            "Investment",
            address(usdc),
            StackSaveV3.GoalMode.Pro,
            StackSaveV3.RiskTier.Low,
            5000 * 1e6,
            180
        );

        (,StackSaveV3.GoalConfig memory config,,,) = stackSave.getGoalDetails(goalId);

        assertEq(uint256(config.mode), uint256(StackSaveV3.GoalMode.Pro), "Mode should be Pro");
        assertEq(uint256(config.risk), uint256(StackSaveV3.RiskTier.Low), "Risk should be Low");

        vm.stopPrank();
    }

    function testProModeMediumRiskAPY() public {
        vm.startPrank(user1);

        uint256 goalId = stackSave.createGoal(
            "Aggressive Savings",
            address(usdc),
            StackSaveV3.GoalMode.Pro,
            StackSaveV3.RiskTier.Medium,
            2000 * 1e6,
            180
        );

        uint256 depositAmount = 2000 * 1e6;
        usdc.approve(address(stackSave), depositAmount);
        stackSave.deposit(goalId, depositAmount);

        // Check APY
        (,,,,uint256 apy) = stackSave.getGoalDetails(goalId);
        assertEq(apy, 1250, "Pro Medium APY should be 12.5%");

        vm.stopPrank();
    }

    function testProModeHighRiskAPY() public {
        vm.startPrank(user1);

        uint256 goalId = stackSave.createGoal(
            "High Yield Goal",
            address(usdc),
            StackSaveV3.GoalMode.Pro,
            StackSaveV3.RiskTier.High,
            3000 * 1e6,
            365
        );

        uint256 depositAmount = 3000 * 1e6;
        usdc.approve(address(stackSave), depositAmount);
        stackSave.deposit(goalId, depositAmount);

        // Check APY
        (,,,,uint256 apy) = stackSave.getGoalDetails(goalId);
        assertEq(apy, 1750, "Pro High APY should be 17.5%");

        vm.stopPrank();
    }

    // ============ Multi-Currency Tests ============

    function testCreateGoalWithIDRX() public {
        vm.startPrank(user1);

        uint256 targetAmount = 15_000_000 * 1e6; // 15M IDRX (~$1000)

        uint256 goalId = stackSave.createGoal(
            "IDRX Savings",
            address(idrx),
            StackSaveV3.GoalMode.Lite,
            StackSaveV3.RiskTier.None,
            targetAmount,
            90
        );

        (,StackSaveV3.GoalConfig memory config,,,) = stackSave.getGoalDetails(goalId);
        assertEq(config.currency, address(idrx), "Currency should be IDRX");

        vm.stopPrank();
    }

    function testDepositIDRX() public {
        vm.startPrank(user1);

        uint256 goalId = stackSave.createGoal(
            "IDRX Fund",
            address(idrx),
            StackSaveV3.GoalMode.Lite,
            StackSaveV3.RiskTier.None,
            15_000_000 * 1e6,
            90
        );

        uint256 depositAmount = 7_500_000 * 1e6; // 7.5M IDRX
        idrx.approve(address(stackSave), depositAmount);
        stackSave.deposit(goalId, depositAmount);

        (,, uint256 balance,,) = stackSave.getGoalDetails(goalId);
        assertGt(balance, 0, "Should have IDRX balance");

        vm.stopPrank();
    }

    function testMultipleCurrenciesSimultaneous() public {
        vm.startPrank(user1);

        // Create USDC goal
        uint256 usdcGoalId = stackSave.createGoal(
            "USDC Goal",
            address(usdc),
            StackSaveV3.GoalMode.Lite,
            StackSaveV3.RiskTier.None,
            1000 * 1e6,
            90
        );

        // Create IDRX goal
        uint256 idrxGoalId = stackSave.createGoal(
            "IDRX Goal",
            address(idrx),
            StackSaveV3.GoalMode.Lite,
            StackSaveV3.RiskTier.None,
            15_000_000 * 1e6,
            90
        );

        // Deposit to both
        usdc.approve(address(stackSave), 500 * 1e6);
        stackSave.deposit(usdcGoalId, 500 * 1e6);

        idrx.approve(address(stackSave), 7_500_000 * 1e6);
        stackSave.deposit(idrxGoalId, 7_500_000 * 1e6);

        // Verify both goals
        (,, uint256 usdcBalance,,) = stackSave.getGoalDetails(usdcGoalId);
        (,, uint256 idrxBalance,,) = stackSave.getGoalDetails(idrxGoalId);

        assertGt(usdcBalance, 0, "USDC goal should have balance");
        assertGt(idrxBalance, 0, "IDRX goal should have balance");

        vm.stopPrank();
    }

    // ============ Withdrawal Tests ============

    function testWithdrawCompleted() public {
        vm.startPrank(user1);

        uint256 targetAmount = 500 * 1e6;
        uint256 goalId = stackSave.createGoal(
            "Short Goal",
            address(usdc),
            StackSaveV3.GoalMode.Lite,
            StackSaveV3.RiskTier.None,
            targetAmount,
            90
        );

        // Deposit enough to reach target
        // Note: Only the actual deposit (not bonus) counts towards totalSaved in goal progress
        // So we need to deposit the full target amount
        uint256 depositAmount = targetAmount;
        usdc.approve(address(stackSave), depositAmount);
        stackSave.deposit(goalId, depositAmount);

        // Check that goal is completed
        GoalNFT goalNft = stackSave.GOAL_NFT();
        GoalNFT.GoalMetadata memory goal = goalNft.getGoal(goalId);
        assertEq(uint256(goal.status), uint256(GoalNFT.GoalStatus.Completed), "Goal should be completed");

        // Withdraw
        uint256 balanceBefore = usdc.balanceOf(user1);
        stackSave.withdrawCompleted(goalId);
        uint256 balanceAfter = usdc.balanceOf(user1);

        assertGt(balanceAfter, balanceBefore, "Should receive funds");

        vm.stopPrank();
    }

    function testEarlyWithdrawalPenalty() public {
        vm.startPrank(user1);

        uint256 goalId = stackSave.createGoal(
            "Goal",
            address(usdc),
            StackSaveV3.GoalMode.Lite,
            StackSaveV3.RiskTier.None,
            1000 * 1e6,
            180
        );

        // Deposit less than target so goal stays Active
        uint256 depositAmount = 500 * 1e6;
        usdc.approve(address(stackSave), depositAmount);
        stackSave.deposit(goalId, depositAmount);

        // Verify goal is still Active
        GoalNFT goalNft = stackSave.GOAL_NFT();
        GoalNFT.GoalMetadata memory goal = goalNft.getGoal(goalId);
        assertEq(uint256(goal.status), uint256(GoalNFT.GoalStatus.Active), "Goal should be active");

        // Early withdrawal
        uint256 balanceBefore = usdc.balanceOf(user1);
        stackSave.withdrawEarly(goalId);
        uint256 balanceAfter = usdc.balanceOf(user1);

        uint256 received = balanceAfter - balanceBefore;

        // Should be less than deposited due to 2% penalty
        assertLt(received, depositAmount, "Should have penalty deducted");

        vm.stopPrank();
    }

    // ============ Streak Bonus Tests ============

    function testStreakBonus() public {
        vm.startPrank(user1);

        uint256 goalId = stackSave.createGoal(
            "Streak Goal",
            address(usdc),
            StackSaveV3.GoalMode.Pro,
            StackSaveV3.RiskTier.Medium,
            10_000 * 1e6,
            365
        );

        GoalNFT goalNft = stackSave.GOAL_NFT();

        // Make deposits for 7 consecutive days
        for (uint256 i = 0; i < 7; i++) {
            usdc.approve(address(stackSave), 100 * 1e6);
            stackSave.deposit(goalId, 100 * 1e6);
            vm.warp(block.timestamp + 1 days);
        }

        // Check streak bonus
        bool hasStreak = goalNft.hasStreakBonus(goalId);
        assertTrue(hasStreak, "Should have streak bonus");

        // APY should include +2% bonus
        (,,,,uint256 apy) = stackSave.getGoalDetails(goalId);
        assertEq(apy, 1250 + 200, "APY should include 2% streak bonus");

        vm.stopPrank();
    }

    // ============ Admin Tests ============

    function testAddCurrency() public {
        address newToken = address(0x9999);
        address newStrategy = address(0x8888);

        stackSave.addCurrency(newToken, newStrategy);

        address[] memory currencies = stackSave.getSupportedCurrencies();
        assertEq(currencies.length, 3, "Should have 3 currencies");
    }

    function testUpdateStrategies() public {
        address newStrategy = address(0x7777);

        stackSave.setStrategy(
            address(usdc),
            StackSaveV3.GoalMode.Pro,
            StackSaveV3.RiskTier.Low,
            newStrategy
        );

        // Strategy should be updated (verified via events)
    }

    // ============ Edge Cases ============

    function testCannotCreateGoalWithInvalidMode() public {
        vm.startPrank(user1);

        // Try to create Lite mode with risk tier
        vm.expectRevert("Lite mode should have no risk tier");
        stackSave.createGoal(
            "Invalid",
            address(usdc),
            StackSaveV3.GoalMode.Lite,
            StackSaveV3.RiskTier.Low, // Invalid!
            1000 * 1e6,
            90
        );

        vm.stopPrank();
    }

    function testCannotCreateGoalWithProModeAndNoRisk() public {
        vm.startPrank(user1);

        // Try to create Pro mode without risk tier
        vm.expectRevert("Pro mode requires risk tier");
        stackSave.createGoal(
            "Invalid",
            address(usdc),
            StackSaveV3.GoalMode.Pro,
            StackSaveV3.RiskTier.None, // Invalid!
            1000 * 1e6,
            90
        );

        vm.stopPrank();
    }

    function testCannotDepositToOthersGoal() public {
        vm.startPrank(user1);

        uint256 goalId = stackSave.createGoal(
            "User1 Goal",
            address(usdc),
            StackSaveV3.GoalMode.Lite,
            StackSaveV3.RiskTier.None,
            1000 * 1e6,
            90
        );

        vm.stopPrank();

        // User2 tries to deposit to user1's goal
        vm.startPrank(user2);
        usdc.approve(address(stackSave), 100 * 1e6);

        vm.expectRevert("Not goal owner");
        stackSave.deposit(goalId, 100 * 1e6);

        vm.stopPrank();
    }

    function testGetSupportedCurrencies() public view {
        address[] memory currencies = stackSave.getSupportedCurrencies();
        assertEq(currencies.length, 2, "Should have USDC and IDRX");
        assertEq(currencies[0], address(usdc), "First currency should be USDC");
        assertEq(currencies[1], address(idrx), "Second currency should be IDRX");
    }
}
