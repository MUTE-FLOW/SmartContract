// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {MockUSDC} from "./MockUSDC.sol";
import {MockIDRX} from "./MockIDRX.sol";

/**
 * @title TokenFaucet
 * @notice Faucet for users to claim test USDC and IDRX tokens
 * @dev Rate-limited to prevent abuse
 */
contract TokenFaucet is Ownable {
    using SafeERC20 for IERC20;

    MockUSDC public immutable USDC;
    MockIDRX public immutable IDRX;

    // Claim amounts
    uint256 public usdcClaimAmount = 1000 * 1e6;  // 1000 USDC per claim
    uint256 public idrxClaimAmount = 15_000_000 * 1e6; // 15M IDRX per claim (~$1000)

    // Rate limiting
    uint256 public cooldownPeriod = 1 hours; // Changed from 24 hours for better testability
    mapping(address => uint256) public lastClaimTime;

    // Daily claim limits
    uint256 public dailyClaimLimit = 10;
    mapping(address => uint256) public dailyClaimCount;
    mapping(address => uint256) public lastClaimDay;

    // Events
    event TokensClaimed(address indexed user, uint256 usdcAmount, uint256 idrxAmount);
    event ClaimAmountUpdated(uint256 newUsdcAmount, uint256 newIdrxAmount);
    event CooldownUpdated(uint256 newCooldown);

    constructor(address _usdc, address _idrx) Ownable(msg.sender) {
        require(_usdc != address(0), "Invalid USDC address");
        require(_idrx != address(0), "Invalid IDRX address");
        USDC = MockUSDC(_usdc);
        IDRX = MockIDRX(_idrx);
    }

    /**
     * @notice Claim test tokens (USDC and IDRX)
     * @dev Rate-limited to prevent abuse
     */
    function claimTokens() external {
        address user = msg.sender;

        // Check cooldown (skip check if first claim)
        if (lastClaimTime[user] != 0) {
            require(
                block.timestamp >= lastClaimTime[user] + cooldownPeriod,
                "Cooldown period not elapsed"
            );
        }

        // Check daily limit
        uint256 currentDay = block.timestamp / 1 days;
        if (currentDay > lastClaimDay[user]) {
            // Reset daily count for new day
            dailyClaimCount[user] = 0;
            lastClaimDay[user] = currentDay;
        }

        require(
            dailyClaimCount[user] < dailyClaimLimit,
            "Daily claim limit reached"
        );

        // Update claim tracking
        lastClaimTime[user] = block.timestamp;
        dailyClaimCount[user]++;

        // Mint tokens to user
        USDC.mint(user, usdcClaimAmount);
        IDRX.mint(user, idrxClaimAmount);

        emit TokensClaimed(user, usdcClaimAmount, idrxClaimAmount);
    }

    /**
     * @notice Claim only USDC
     */
    function claimUsdc() external {
        address user = msg.sender;

        if (lastClaimTime[user] != 0) {
            require(
                block.timestamp >= lastClaimTime[user] + cooldownPeriod,
                "Cooldown period not elapsed"
            );
        }

        uint256 currentDay = block.timestamp / 1 days;
        if (currentDay > lastClaimDay[user]) {
            dailyClaimCount[user] = 0;
            lastClaimDay[user] = currentDay;
        }

        require(
            dailyClaimCount[user] < dailyClaimLimit,
            "Daily claim limit reached"
        );

        lastClaimTime[user] = block.timestamp;
        dailyClaimCount[user]++;

        USDC.mint(user, usdcClaimAmount);

        emit TokensClaimed(user, usdcClaimAmount, 0);
    }

    /**
     * @notice Claim only IDRX
     */
    function claimIdrx() external {
        address user = msg.sender;

        if (lastClaimTime[user] != 0) {
            require(
                block.timestamp >= lastClaimTime[user] + cooldownPeriod,
                "Cooldown period not elapsed"
            );
        }

        uint256 currentDay = block.timestamp / 1 days;
        if (currentDay > lastClaimDay[user]) {
            dailyClaimCount[user] = 0;
            lastClaimDay[user] = currentDay;
        }

        require(
            dailyClaimCount[user] < dailyClaimLimit,
            "Daily claim limit reached"
        );

        lastClaimTime[user] = block.timestamp;
        dailyClaimCount[user]++;

        IDRX.mint(user, idrxClaimAmount);

        emit TokensClaimed(user, 0, idrxClaimAmount);
    }

    /**
     * @notice Check if user can claim
     * @param user User address
     * @return canClaim Whether user can claim
     * @return timeUntilNextClaim Seconds until next claim available
     * @return remainingDailyClaims Remaining claims today
     */
    function canUserClaim(address user)
        external
        view
        returns (
            bool canClaim,
            uint256 timeUntilNextClaim,
            uint256 remainingDailyClaims
        )
    {
        uint256 timeSinceLastClaim = block.timestamp - lastClaimTime[user];

        if (timeSinceLastClaim < cooldownPeriod) {
            canClaim = false;
            timeUntilNextClaim = cooldownPeriod - timeSinceLastClaim;
        } else {
            timeUntilNextClaim = 0;
        }

        uint256 currentDay = block.timestamp / 1 days;
        if (currentDay > lastClaimDay[user]) {
            remainingDailyClaims = dailyClaimLimit;
        } else {
            remainingDailyClaims = dailyClaimLimit - dailyClaimCount[user];
        }

        canClaim = canClaim && remainingDailyClaims > 0;

        return (canClaim, timeUntilNextClaim, remainingDailyClaims);
    }

    /**
     * @notice Get user's claim info
     */
    function getUserClaimInfo(address user)
        external
        view
        returns (
            uint256 lastClaim,
            uint256 claimCount,
            uint256 nextClaimTime
        )
    {
        lastClaim = lastClaimTime[user];

        uint256 currentDay = block.timestamp / 1 days;
        if (currentDay > lastClaimDay[user]) {
            claimCount = 0;
        } else {
            claimCount = dailyClaimCount[user];
        }

        if (lastClaimTime[user] + cooldownPeriod > block.timestamp) {
            nextClaimTime = lastClaimTime[user] + cooldownPeriod;
        } else {
            nextClaimTime = block.timestamp;
        }

        return (lastClaim, claimCount, nextClaimTime);
    }

    // ============ Admin Functions ============

    /**
     * @notice Update claim amounts
     * @param newUsdcAmount New USDC claim amount
     * @param newIdrxAmount New IDRX claim amount
     */
    function updateClaimAmounts(uint256 newUsdcAmount, uint256 newIdrxAmount)
        external
        onlyOwner
    {
        require(newUsdcAmount > 0, "USDC amount must be > 0");
        require(newIdrxAmount > 0, "IDRX amount must be > 0");

        usdcClaimAmount = newUsdcAmount;
        idrxClaimAmount = newIdrxAmount;

        emit ClaimAmountUpdated(newUsdcAmount, newIdrxAmount);
    }

    /**
     * @notice Update cooldown period
     * @param newCooldown New cooldown in seconds
     */
    function updateCooldown(uint256 newCooldown) external onlyOwner {
        require(newCooldown > 0, "Cooldown must be > 0");
        cooldownPeriod = newCooldown;
        emit CooldownUpdated(newCooldown);
    }

    /**
     * @notice Update daily claim limit
     * @param newLimit New daily limit
     */
    function updateDailyLimit(uint256 newLimit) external onlyOwner {
        require(newLimit > 0, "Limit must be > 0");
        dailyClaimLimit = newLimit;
    }

    /**
     * @notice Emergency withdraw (only owner)
     */
    function emergencyWithdraw(address token, uint256 amount) external onlyOwner {
        IERC20(token).safeTransfer(msg.sender, amount);
    }

    /**
     * @notice Reset user cooldown (only owner, for support)
     */
    function resetUserCooldown(address user) external onlyOwner {
        lastClaimTime[user] = 0;
        dailyClaimCount[user] = 0;
    }
}
