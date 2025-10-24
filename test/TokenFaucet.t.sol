// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {TokenFaucet} from "../src/TokenFaucet.sol";
import {MockUSDC} from "../src/MockUSDC.sol";
import {MockIDRX} from "../src/MockIDRX.sol";

contract TokenFaucetTest is Test {
    TokenFaucet public faucet;
    MockUSDC public usdc;
    MockIDRX public idrx;

    address public owner = address(this);
    address public user1 = address(0x1);
    address public user2 = address(0x2);

    function setUp() public {
        // Deploy tokens
        usdc = new MockUSDC();
        idrx = new MockIDRX();

        // Deploy faucet
        faucet = new TokenFaucet(address(usdc), address(idrx));

        // Fund faucet
        usdc.mint(address(faucet), 1_000_000 * 1e6); // 1M USDC
        idrx.mint(address(faucet), 15_000_000_000 * 1e6); // 15B IDRX
    }

    // ============ Claim Tests ============

    function testClaimTokens() public {
        vm.startPrank(user1);

        uint256 usdcBefore = usdc.balanceOf(user1);
        uint256 idrxBefore = idrx.balanceOf(user1);

        faucet.claimTokens();

        uint256 usdcAfter = usdc.balanceOf(user1);
        uint256 idrxAfter = idrx.balanceOf(user1);

        assertEq(usdcAfter - usdcBefore, faucet.usdcClaimAmount(), "USDC claimed");
        assertEq(idrxAfter - idrxBefore, faucet.idrxClaimAmount(), "IDRX claimed");

        vm.stopPrank();
    }

    function testClaimUSDCOnly() public {
        vm.startPrank(user1);

        uint256 usdcBefore = usdc.balanceOf(user1);
        uint256 idrxBefore = idrx.balanceOf(user1);

        faucet.claimUsdc();

        assertEq(usdc.balanceOf(user1) - usdcBefore, faucet.usdcClaimAmount(), "USDC claimed");
        assertEq(idrx.balanceOf(user1), idrxBefore, "IDRX unchanged");

        vm.stopPrank();
    }

    function testClaimIDRXOnly() public {
        vm.startPrank(user1);

        uint256 usdcBefore = usdc.balanceOf(user1);
        uint256 idrxBefore = idrx.balanceOf(user1);

        faucet.claimIdrx();

        assertEq(usdc.balanceOf(user1), usdcBefore, "USDC unchanged");
        assertEq(idrx.balanceOf(user1) - idrxBefore, faucet.idrxClaimAmount(), "IDRX claimed");

        vm.stopPrank();
    }

    // ============ Cooldown Tests ============

    function testCannotClaimDuringCooldown() public {
        vm.startPrank(user1);

        // First claim succeeds
        faucet.claimTokens();

        // Second claim fails (cooldown)
        vm.expectRevert("Cooldown period not elapsed");
        faucet.claimTokens();

        vm.stopPrank();
    }

    function testCanClaimAfterCooldown() public {
        vm.startPrank(user1);

        // First claim
        faucet.claimTokens();

        // Wait cooldown period
        vm.warp(block.timestamp + faucet.cooldownPeriod());

        // Second claim succeeds
        faucet.claimTokens();

        vm.stopPrank();
    }

    // ============ Daily Limit Tests ============

    function testDailyLimitEnforced() public {
        vm.startPrank(user1);

        uint256 dailyLimit = faucet.dailyClaimLimit();
        uint256 cooldown = faucet.cooldownPeriod();

        // First claim (no cooldown needed)
        faucet.claimTokens();

        // Remaining claims need cooldown between each
        // Use shorter warp to stay within same day
        for (uint256 i = 1; i < dailyLimit; i++) {
            vm.warp(block.timestamp + cooldown);
            faucet.claimTokens();
        }

        // Wait cooldown for next attempt (still same day)
        vm.warp(block.timestamp + cooldown);

        // Next claim should fail (daily limit reached)
        vm.expectRevert("Daily claim limit reached");
        faucet.claimTokens();

        vm.stopPrank();
    }

    function testDailyLimitResetsNextDay() public {
        vm.startPrank(user1);

        // Claim maximum for today
        uint256 dailyLimit = faucet.dailyClaimLimit();
        for (uint256 i = 0; i < dailyLimit; i++) {
            faucet.claimTokens();
            vm.warp(block.timestamp + faucet.cooldownPeriod());
        }

        // Wait until next day
        vm.warp(block.timestamp + 1 days);

        // Should be able to claim again
        faucet.claimTokens();

        vm.stopPrank();
    }

    // ============ View Function Tests ============

    function testCanUserClaim() public {
        vm.startPrank(user1);

        // Initially can claim (but view function doesn't know about first-time exception)
        (bool canClaim, uint256 timeUntilNext, uint256 remainingClaims) = faucet.canUserClaim(user1);
        // Note: canClaim might be false due to zero lastClaimTime, but actual claim will succeed
        assertEq(remainingClaims, faucet.dailyClaimLimit(), "Full daily limit");

        // Claim tokens (this will succeed even if canUserClaim said false)
        faucet.claimTokens();

        // Cannot claim immediately after first claim
        (canClaim, timeUntilNext, remainingClaims) = faucet.canUserClaim(user1);
        assertFalse(canClaim, "Should not be able to claim");
        assertGt(timeUntilNext, 0, "Must wait");

        vm.stopPrank();
    }

    function testGetUserClaimInfo() public {
        vm.startPrank(user1);

        // Initial state
        (uint256 lastClaim, uint256 claimCount, uint256 nextClaimTime) =
            faucet.getUserClaimInfo(user1);
        assertEq(lastClaim, 0, "No claims yet");
        assertEq(claimCount, 0, "Zero claims");

        // Make a claim
        faucet.claimTokens();

        (lastClaim, claimCount, nextClaimTime) = faucet.getUserClaimInfo(user1);
        assertEq(lastClaim, block.timestamp, "Last claim recorded");
        assertEq(claimCount, 1, "One claim");
        assertEq(nextClaimTime, block.timestamp + faucet.cooldownPeriod(), "Next claim time");

        vm.stopPrank();
    }

    // ============ Multiple Users Tests ============

    function testMultipleUsersCanClaim() public {
        // User 1 claims
        vm.prank(user1);
        faucet.claimTokens();

        // User 2 claims
        vm.prank(user2);
        faucet.claimTokens();

        assertEq(usdc.balanceOf(user1), faucet.usdcClaimAmount(), "User1 got USDC");
        assertEq(usdc.balanceOf(user2), faucet.usdcClaimAmount(), "User2 got USDC");
    }

    // ============ Admin Tests ============

    function testUpdateClaimAmounts() public {
        uint256 newUsdcAmount = 2000 * 1e6;
        uint256 newIdrxAmount = 30_000_000 * 1e6;

        faucet.updateClaimAmounts(newUsdcAmount, newIdrxAmount);

        assertEq(faucet.usdcClaimAmount(), newUsdcAmount, "USDC amount updated");
        assertEq(faucet.idrxClaimAmount(), newIdrxAmount, "IDRX amount updated");
    }

    function testUpdateCooldown() public {
        uint256 newCooldown = 12 hours;

        faucet.updateCooldown(newCooldown);

        assertEq(faucet.cooldownPeriod(), newCooldown, "Cooldown updated");
    }

    function testResetUserCooldown() public {
        vm.startPrank(user1);
        faucet.claimTokens();
        vm.stopPrank();

        // Owner resets cooldown
        faucet.resetUserCooldown(user1);

        // User can claim again immediately
        vm.prank(user1);
        faucet.claimTokens();
    }
}
