// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title SavingsToken
 * @notice Interest-bearing ERC20 token (sUSDC) that represents user deposits
 * @dev Minted when users deposit, burned when they withdraw
 */
contract SavingsToken is ERC20, Ownable {
    // Annual Percentage Yield (5% = 500 basis points)
    uint256 public constant BASE_APY = 500; // 5%
    uint256 public constant STREAK_BONUS_APY = 200; // 2% extra for 7+ day streaks
    uint256 public constant BASIS_POINTS = 10000;
    uint256 public constant SECONDS_PER_YEAR = 365 days;

    // Mapping: user address => goal ID => deposit info
    mapping(address => mapping(uint256 => DepositInfo)) public deposits;

    struct DepositInfo {
        uint256 principal; // Original deposit amount
        uint256 lastUpdateTime; // Last time interest was calculated
        uint256 accruedInterest; // Interest earned so far
    }

    event InterestAccrued(address indexed user, uint256 goalId, uint256 interest);
    event DepositRecorded(address indexed user, uint256 goalId, uint256 amount);
    event WithdrawalProcessed(address indexed user, uint256 goalId, uint256 principal, uint256 interest);

    constructor() ERC20("Savings USDC", "sUSDC") Ownable(msg.sender) {}

    /**
     * @notice Mint sUSDC tokens when user makes a deposit
     * @param to User address
     * @param goalId The savings goal ID
     * @param amount Amount to mint (1:1 with USDC)
     */
    function mint(address to, uint256 goalId, uint256 amount) external onlyOwner {
        DepositInfo storage deposit = deposits[to][goalId];

        // Accrue interest before updating principal
        if (deposit.principal > 0) {
            _accrueInterest(to, goalId, false);
        }

        deposit.principal += amount;
        deposit.lastUpdateTime = block.timestamp;

        _mint(to, amount);
        emit DepositRecorded(to, goalId, amount);
    }

    /**
     * @notice Burn sUSDC tokens when user withdraws
     * @param from User address
     * @param goalId The savings goal ID
     * @param amount Amount to burn
     * @return principal The original deposit amount
     * @return interest The accrued interest
     */
    function burn(address from, uint256 goalId, uint256 amount)
        external
        onlyOwner
        returns (uint256 principal, uint256 interest)
    {
        DepositInfo storage deposit = deposits[from][goalId];
        require(deposit.principal >= amount, "Insufficient principal");

        // Accrue final interest
        _accrueInterest(from, goalId, false);

        interest = deposit.accruedInterest;
        principal = amount;

        deposit.principal -= amount;
        deposit.accruedInterest = 0;

        _burn(from, amount);
        emit WithdrawalProcessed(from, goalId, principal, interest);

        return (principal, interest);
    }

    /**
     * @notice Calculate and accrue interest for a user's goal
     * @param user User address
     * @param goalId Goal ID
     * @param hasStreak Whether user has 7+ day deposit streak
     */
    function _accrueInterest(address user, uint256 goalId, bool hasStreak) internal {
        DepositInfo storage deposit = deposits[user][goalId];

        if (deposit.principal == 0) return;

        uint256 timeElapsed = block.timestamp - deposit.lastUpdateTime;
        if (timeElapsed == 0) return;

        // Calculate APY (base + streak bonus if applicable)
        uint256 apy = BASE_APY;
        if (hasStreak) {
            apy += STREAK_BONUS_APY;
        }

        // Interest = principal * APY * timeElapsed / (BASIS_POINTS * SECONDS_PER_YEAR)
        uint256 interest = (deposit.principal * apy * timeElapsed) / (BASIS_POINTS * SECONDS_PER_YEAR);

        deposit.accruedInterest += interest;
        deposit.lastUpdateTime = block.timestamp;

        emit InterestAccrued(user, goalId, interest);
    }

    /**
     * @notice Accrue interest externally (called by main contract)
     * @param user User address
     * @param goalId Goal ID
     * @param hasStreak Whether user has 7+ day streak
     */
    function accrueInterest(address user, uint256 goalId, bool hasStreak) external onlyOwner {
        _accrueInterest(user, goalId, hasStreak);
    }

    /**
     * @notice Accrue interest with custom APY (for tiered rates)
     * @param user User address
     * @param goalId Goal ID
     * @param hasStreak Whether user has 7+ day streak
     * @param customApy Custom APY in basis points
     */
    function accrueInterestWithApy(address user, uint256 goalId, bool hasStreak, uint256 customApy)
        external
        onlyOwner
    {
        DepositInfo storage deposit = deposits[user][goalId];

        if (deposit.principal == 0) return;

        uint256 timeElapsed = block.timestamp - deposit.lastUpdateTime;
        if (timeElapsed == 0) return;

        // Use custom APY (already includes streak bonus if applicable)
        uint256 interest = (deposit.principal * customApy * timeElapsed) / (BASIS_POINTS * SECONDS_PER_YEAR);

        deposit.accruedInterest += interest;
        deposit.lastUpdateTime = block.timestamp;

        emit InterestAccrued(user, goalId, interest);
    }

    /**
     * @notice Get total balance including interest for a user's goal
     * @param user User address
     * @param goalId Goal ID
     * @return Total balance (principal + accrued interest)
     */
    function getBalanceWithInterest(address user, uint256 goalId) external view returns (uint256) {
        DepositInfo memory deposit = deposits[user][goalId];

        if (deposit.principal == 0) return 0;

        // Calculate pending interest
        uint256 timeElapsed = block.timestamp - deposit.lastUpdateTime;
        uint256 pendingInterest = (deposit.principal * BASE_APY * timeElapsed) / (BASIS_POINTS * SECONDS_PER_YEAR);

        return deposit.principal + deposit.accruedInterest + pendingInterest;
    }

    /**
     * @notice Get deposit info for a user's goal
     */
    function getDepositInfo(address user, uint256 goalId)
        external
        view
        returns (uint256 principal, uint256 accruedInterest, uint256 lastUpdateTime)
    {
        DepositInfo memory deposit = deposits[user][goalId];
        return (deposit.principal, deposit.accruedInterest, deposit.lastUpdateTime);
    }
}
