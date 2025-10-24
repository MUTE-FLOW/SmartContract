// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {SavingsToken} from "./SavingsToken.sol";
import {GoalNFT} from "./GoalNFT.sol";
import {IYieldStrategy} from "./interfaces/IYieldStrategy.sol";

/**
 * @title StackSaveV3
 * @notice Multi-mode, multi-currency savings platform with Lite & Pro modes
 * @dev Features:
 *      - Lite Mode: Conservative, stable 5-7% APY (USDC, IDRX)
 *      - Pro Mode: Risk-tiered yields 7-20% APY (Low/Medium/High risk)
 *      - Multi-currency support (USDC, IDRX, expandable)
 *      - Per-goal mode selection
 *      - Dynamic yield strategy allocation based on risk
 */
contract StackSaveV3 is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    // ============ Enums ============

    enum GoalMode {
        Lite,   // Conservative, stable returns (5-7% APY)
        Pro     // User-selected risk tier (7-20% APY)
    }

    enum RiskTier {
        None,   // For Lite mode
        Low,    // Pro: 7-9% APY, Aave-like protocols
        Medium, // Pro: 10-15% APY, Yearn/Beefy
        High    // Pro: 15-20% APY, High yield strategies
    }

    // ============ Structs ============

    struct CurrencyPool {
        IERC20 token;
        bool active;
        uint256 totalDeposited;
        IYieldStrategy liteStrategy;           // Conservative strategy for Lite mode
        IYieldStrategy lowRiskStrategy;        // Pro mode: Low risk
        IYieldStrategy mediumRiskStrategy;     // Pro mode: Medium risk
        IYieldStrategy highRiskStrategy;       // Pro mode: High risk
    }

    struct GoalConfig {
        address currency;       // USDC, IDRX, etc.
        GoalMode mode;         // Lite or Pro
        RiskTier risk;         // Only for Pro mode
        uint256 targetAmount;
        uint256 duration;
        uint256 createdAt;
        bool exists;
    }

    // ============ State Variables ============

    SavingsToken public immutable SAVINGS_TOKEN;
    GoalNFT public immutable GOAL_NFT;

    // Currency pools: address => CurrencyPool
    mapping(address => CurrencyPool) public currencyPools;
    address[] public supportedCurrencies;

    // Goal configurations: goalId => GoalConfig
    mapping(uint256 => GoalConfig) public goalConfigs;

    // Constants
    uint256 public constant MIN_GOAL_DURATION = 90; // 90 days
    uint256 public constant PENALTY_RATE = 200; // 2%
    uint256 public constant BASIS_POINTS = 10000;
    uint256 public constant FIRST_TIME_BONUS_RATE = 300; // 3%

    // APY targets (in basis points) - updatable by owner
    uint256 public liteApy = 600;       // 6% APY (default)
    uint256 public proLowApy = 800;     // 8% APY (default)
    uint256 public proMediumApy = 1250; // 12.5% APY (default)
    uint256 public proHighApy = 1750;   // 17.5% APY (default)
    uint256 public streakBonusApy = 200; // +2% bonus (default)

    // APY bounds for safety (in basis points)
    uint256 public constant MIN_APY = 0;      // 0% minimum
    uint256 public constant MAX_APY = 10000;  // 100% maximum

    // First-time bonus tracking
    mapping(address => bool) public hasReceivedFirstTimeBonus;

    // Protocol addresses
    address public rewardPool;
    address public treasury;

    // ============ Events ============

    event CurrencyAdded(address indexed token, string symbol);
    event CurrencyRemoved(address indexed token);
    event StrategyUpdated(address indexed currency, GoalMode mode, RiskTier risk, address strategy);
    event GoalCreated(
        address indexed user,
        uint256 indexed goalId,
        address currency,
        GoalMode mode,
        RiskTier risk,
        uint256 targetAmount,
        uint256 duration
    );
    event DepositMade(address indexed user, uint256 indexed goalId, uint256 amount, uint256 streak);
    event FirstTimeBonusApplied(address indexed user, uint256 amount);
    event GoalCompleted(address indexed user, uint256 indexed goalId, uint256 totalAmount, uint256 interest);
    event EarlyWithdrawal(address indexed user, uint256 indexed goalId, uint256 amount, uint256 penalty);
    event ModeChanged(uint256 indexed goalId, GoalMode oldMode, GoalMode newMode, RiskTier newRisk);
    event APYUpdated(string indexed apyType, uint256 oldApy, uint256 newApy);
    event AllAPYsUpdated(uint256 liteApy, uint256 proLowApy, uint256 proMediumApy, uint256 proHighApy, uint256 streakBonusApy);

    // ============ Constructor ============

    constructor(
        address _rewardPool,
        address _treasury
    ) Ownable(msg.sender) {
        require(_rewardPool != address(0), "Invalid reward pool");
        require(_treasury != address(0), "Invalid treasury");

        SAVINGS_TOKEN = new SavingsToken();
        GOAL_NFT = new GoalNFT();

        rewardPool = _rewardPool;
        treasury = _treasury;
    }

    // ============ Currency Management ============

    /**
     * @notice Add a new supported currency
     * @param token Token address (USDC, IDRX, etc.)
     * @param liteStrategy Conservative strategy for Lite mode
     */
    function addCurrency(
        address token,
        address liteStrategy
    ) external onlyOwner {
        require(token != address(0), "Invalid token");
        require(!currencyPools[token].active, "Currency already exists");

        currencyPools[token] = CurrencyPool({
            token: IERC20(token),
            active: true,
            totalDeposited: 0,
            liteStrategy: IYieldStrategy(liteStrategy),
            lowRiskStrategy: IYieldStrategy(address(0)),
            mediumRiskStrategy: IYieldStrategy(address(0)),
            highRiskStrategy: IYieldStrategy(address(0))
        });

        supportedCurrencies.push(token);

        emit CurrencyAdded(token, "TOKEN");
    }

    /**
     * @notice Update yield strategy for a specific mode/risk tier
     * @param currency Currency address
     * @param mode Lite or Pro
     * @param risk Risk tier (only for Pro mode)
     * @param strategy Strategy address
     */
    function setStrategy(
        address currency,
        GoalMode mode,
        RiskTier risk,
        address strategy
    ) external onlyOwner {
        require(currencyPools[currency].active, "Currency not supported");
        require(strategy != address(0), "Invalid strategy");

        CurrencyPool storage pool = currencyPools[currency];

        if (mode == GoalMode.Lite) {
            pool.liteStrategy = IYieldStrategy(strategy);
        } else {
            if (risk == RiskTier.Low) {
                pool.lowRiskStrategy = IYieldStrategy(strategy);
            } else if (risk == RiskTier.Medium) {
                pool.mediumRiskStrategy = IYieldStrategy(strategy);
            } else if (risk == RiskTier.High) {
                pool.highRiskStrategy = IYieldStrategy(strategy);
            }
        }

        emit StrategyUpdated(currency, mode, risk, strategy);
    }

    // ============ Goal Management ============

    /**
     * @notice Create a new savings goal
     * @param goalName Name of the goal
     * @param currency Currency to save in (USDC, IDRX, etc.)
     * @param mode Lite or Pro mode
     * @param risk Risk tier (only for Pro mode, use None for Lite)
     * @param targetAmount Target amount
     * @param durationDays Duration in days (min 90)
     * @return goalId The newly created goal ID
     */
    function createGoal(
        string memory goalName,
        address currency,
        GoalMode mode,
        RiskTier risk,
        uint256 targetAmount,
        uint256 durationDays
    ) external returns (uint256 goalId) {
        require(targetAmount > 0, "Target must be > 0");
        require(durationDays >= MIN_GOAL_DURATION, "Minimum 90 days");
        require(bytes(goalName).length > 0, "Name cannot be empty");
        require(currencyPools[currency].active, "Currency not supported");

        // Validate mode and risk combination
        if (mode == GoalMode.Lite) {
            require(risk == RiskTier.None, "Lite mode should have no risk tier");
        } else {
            require(risk != RiskTier.None, "Pro mode requires risk tier");
        }

        // Mint goal NFT
        goalId = GOAL_NFT.mintGoal(msg.sender, goalName, targetAmount, durationDays);

        // Store goal configuration
        goalConfigs[goalId] = GoalConfig({
            currency: currency,
            mode: mode,
            risk: risk,
            targetAmount: targetAmount,
            duration: durationDays,
            createdAt: block.timestamp,
            exists: true
        });

        emit GoalCreated(msg.sender, goalId, currency, mode, risk, targetAmount, durationDays);
        return goalId;
    }

    /**
     * @notice Make a deposit towards a goal
     * @param goalId The goal NFT token ID
     * @param amount Amount to deposit
     */
    function deposit(uint256 goalId, uint256 amount) external nonReentrant {
        require(amount > 0, "Amount must be > 0");
        require(GOAL_NFT.ownerOf(goalId) == msg.sender, "Not goal owner");
        require(goalConfigs[goalId].exists, "Goal config not found");

        GoalNFT.GoalMetadata memory goal = GOAL_NFT.getGoal(goalId);
        require(goal.status == GoalNFT.GoalStatus.Active, "Goal not active");
        require(block.timestamp <= goal.endDate, "Goal deadline passed");

        GoalConfig memory config = goalConfigs[goalId];
        CurrencyPool storage pool = currencyPools[config.currency];

        // Transfer currency from user
        pool.token.safeTransferFrom(msg.sender, address(this), amount);

        // Apply first-time bonus if eligible
        uint256 bonusAmount = 0;
        if (!hasReceivedFirstTimeBonus[msg.sender]) {
            bonusAmount = (amount * FIRST_TIME_BONUS_RATE) / BASIS_POINTS;
            hasReceivedFirstTimeBonus[msg.sender] = true;
            emit FirstTimeBonusApplied(msg.sender, bonusAmount);
        }

        uint256 totalAmount = amount + bonusAmount;

        // Get appropriate yield strategy
        IYieldStrategy strategy = _getStrategyForGoal(config);

        // Deposit to yield strategy
        if (address(strategy) != address(0)) {
            pool.token.approve(address(strategy), amount);
            strategy.deposit(amount);
        }

        pool.totalDeposited += amount;

        // Check streak bonus
        bool hasStreak = GOAL_NFT.hasStreakBonus(goalId);

        // Mint savings tokens
        SAVINGS_TOKEN.mint(msg.sender, goalId, totalAmount);

        // Accrue interest on existing deposits
        if (goal.totalSaved > 0) {
            uint256 apy = _getApyForGoal(config, hasStreak);
            SAVINGS_TOKEN.accrueInterestWithApy(msg.sender, goalId, hasStreak, apy);
        }

        // Update goal progress
        GOAL_NFT.updateGoalProgress(goalId, amount);

        // Get updated streak
        goal = GOAL_NFT.getGoal(goalId);
        emit DepositMade(msg.sender, goalId, totalAmount, goal.depositStreak);
    }

    /**
     * @notice Withdraw funds after completing a goal
     * @param goalId The goal NFT token ID
     */
    function withdrawCompleted(uint256 goalId) external nonReentrant {
        require(GOAL_NFT.ownerOf(goalId) == msg.sender, "Not goal owner");
        require(goalConfigs[goalId].exists, "Goal config not found");

        GoalNFT.GoalMetadata memory goal = GOAL_NFT.getGoal(goalId);
        require(goal.status == GoalNFT.GoalStatus.Completed, "Goal not completed");

        GoalConfig memory config = goalConfigs[goalId];
        CurrencyPool storage pool = currencyPools[config.currency];

        // Get balance with interest
        uint256 totalBalance = SAVINGS_TOKEN.getBalanceWithInterest(msg.sender, goalId);
        require(totalBalance > 0, "No balance");

        // Accrue final interest
        bool hasStreak = GOAL_NFT.hasStreakBonus(goalId);
        uint256 apy = _getApyForGoal(config, hasStreak);
        SAVINGS_TOKEN.accrueInterestWithApy(msg.sender, goalId, hasStreak, apy);

        // Burn savings tokens
        (uint256 principal, uint256 interest) = SAVINGS_TOKEN.burn(msg.sender, goalId, goal.totalSaved);
        uint256 totalAmount = principal + interest;

        // Withdraw from yield strategy
        IYieldStrategy strategy = _getStrategyForGoal(config);
        if (address(strategy) != address(0) && totalAmount > 0) {
            strategy.withdraw(totalAmount);
        }

        // Transfer funds to user
        pool.token.safeTransfer(msg.sender, totalAmount);

        if (pool.totalDeposited >= principal) {
            pool.totalDeposited -= principal;
        }

        emit GoalCompleted(msg.sender, goalId, totalAmount, interest);
    }

    /**
     * @notice Early withdrawal with 2% penalty
     * @param goalId The goal NFT token ID
     */
    function withdrawEarly(uint256 goalId) external nonReentrant {
        require(GOAL_NFT.ownerOf(goalId) == msg.sender, "Not goal owner");
        require(goalConfigs[goalId].exists, "Goal config not found");

        GoalNFT.GoalMetadata memory goal = GOAL_NFT.getGoal(goalId);
        require(goal.status == GoalNFT.GoalStatus.Active, "Goal not active");
        require(goal.totalSaved > 0, "No balance");

        GoalConfig memory config = goalConfigs[goalId];
        CurrencyPool storage pool = currencyPools[config.currency];

        // Mark goal as abandoned
        GOAL_NFT.abandonGoal(goalId);

        // Accrue interest before withdrawal
        bool hasStreak = GOAL_NFT.hasStreakBonus(goalId);
        uint256 apy = _getApyForGoal(config, hasStreak);
        SAVINGS_TOKEN.accrueInterestWithApy(msg.sender, goalId, hasStreak, apy);

        // Burn savings tokens
        (uint256 principal, uint256 interest) = SAVINGS_TOKEN.burn(msg.sender, goalId, goal.totalSaved);
        uint256 totalAmount = principal + interest;

        // Calculate 2% penalty
        uint256 penalty = (totalAmount * PENALTY_RATE) / BASIS_POINTS;
        uint256 amountAfterPenalty = totalAmount - penalty;
        uint256 halfPenalty = penalty / 2;

        // Withdraw from yield strategy
        IYieldStrategy strategy = _getStrategyForGoal(config);
        if (address(strategy) != address(0) && totalAmount > 0) {
            strategy.withdraw(totalAmount);
        }

        // Transfer funds
        pool.token.safeTransfer(msg.sender, amountAfterPenalty);
        pool.token.safeTransfer(rewardPool, halfPenalty);
        pool.token.safeTransfer(treasury, penalty - halfPenalty);

        if (pool.totalDeposited >= principal) {
            pool.totalDeposited -= principal;
        }

        emit EarlyWithdrawal(msg.sender, goalId, amountAfterPenalty, penalty);
    }

    // ============ Internal Helper Functions ============

    /**
     * @notice Get yield strategy for a goal based on mode and risk
     */
    function _getStrategyForGoal(GoalConfig memory config) internal view returns (IYieldStrategy) {
        CurrencyPool storage pool = currencyPools[config.currency];

        if (config.mode == GoalMode.Lite) {
            return pool.liteStrategy;
        } else {
            if (config.risk == RiskTier.Low) {
                return pool.lowRiskStrategy;
            } else if (config.risk == RiskTier.Medium) {
                return pool.mediumRiskStrategy;
            } else if (config.risk == RiskTier.High) {
                return pool.highRiskStrategy;
            }
        }

        return IYieldStrategy(address(0));
    }

    /**
     * @notice Calculate APY for a goal based on mode, risk, and streak
     */
    function _getApyForGoal(GoalConfig memory config, bool hasStreak) internal view returns (uint256) {
        uint256 baseApy;

        if (config.mode == GoalMode.Lite) {
            baseApy = liteApy;
        } else {
            if (config.risk == RiskTier.Low) {
                baseApy = proLowApy;
            } else if (config.risk == RiskTier.Medium) {
                baseApy = proMediumApy;
            } else if (config.risk == RiskTier.High) {
                baseApy = proHighApy;
            }
        }

        if (hasStreak) {
            baseApy += streakBonusApy;
        }

        return baseApy;
    }

    // ============ APY Management Functions ============

    /**
     * @notice Update Lite mode APY
     * @param newApy New APY in basis points (e.g., 600 = 6%)
     */
    function updateLiteApy(uint256 newApy) external onlyOwner {
        require(newApy >= MIN_APY && newApy <= MAX_APY, "APY out of bounds");
        uint256 oldApy = liteApy;
        liteApy = newApy;
        emit APYUpdated("Lite", oldApy, newApy);
    }

    /**
     * @notice Update Pro Low risk APY
     * @param newApy New APY in basis points
     */
    function updateProLowApy(uint256 newApy) external onlyOwner {
        require(newApy >= MIN_APY && newApy <= MAX_APY, "APY out of bounds");
        uint256 oldApy = proLowApy;
        proLowApy = newApy;
        emit APYUpdated("ProLow", oldApy, newApy);
    }

    /**
     * @notice Update Pro Medium risk APY
     * @param newApy New APY in basis points
     */
    function updateProMediumApy(uint256 newApy) external onlyOwner {
        require(newApy >= MIN_APY && newApy <= MAX_APY, "APY out of bounds");
        uint256 oldApy = proMediumApy;
        proMediumApy = newApy;
        emit APYUpdated("ProMedium", oldApy, newApy);
    }

    /**
     * @notice Update Pro High risk APY
     * @param newApy New APY in basis points
     */
    function updateProHighApy(uint256 newApy) external onlyOwner {
        require(newApy >= MIN_APY && newApy <= MAX_APY, "APY out of bounds");
        uint256 oldApy = proHighApy;
        proHighApy = newApy;
        emit APYUpdated("ProHigh", oldApy, newApy);
    }

    /**
     * @notice Update streak bonus APY
     * @param newApy New bonus APY in basis points
     */
    function updateStreakBonusApy(uint256 newApy) external onlyOwner {
        require(newApy >= MIN_APY && newApy <= MAX_APY, "APY out of bounds");
        uint256 oldApy = streakBonusApy;
        streakBonusApy = newApy;
        emit APYUpdated("StreakBonus", oldApy, newApy);
    }

    /**
     * @notice Batch update all APYs at once (more gas efficient)
     * @param _liteApy Lite mode APY
     * @param _proLowApy Pro Low risk APY
     * @param _proMediumApy Pro Medium risk APY
     * @param _proHighApy Pro High risk APY
     * @param _streakBonusApy Streak bonus APY
     */
    function updateAllApys(
        uint256 _liteApy,
        uint256 _proLowApy,
        uint256 _proMediumApy,
        uint256 _proHighApy,
        uint256 _streakBonusApy
    ) external onlyOwner {
        require(_liteApy >= MIN_APY && _liteApy <= MAX_APY, "Lite APY out of bounds");
        require(_proLowApy >= MIN_APY && _proLowApy <= MAX_APY, "Pro Low APY out of bounds");
        require(_proMediumApy >= MIN_APY && _proMediumApy <= MAX_APY, "Pro Medium APY out of bounds");
        require(_proHighApy >= MIN_APY && _proHighApy <= MAX_APY, "Pro High APY out of bounds");
        require(_streakBonusApy >= MIN_APY && _streakBonusApy <= MAX_APY, "Streak bonus APY out of bounds");

        liteApy = _liteApy;
        proLowApy = _proLowApy;
        proMediumApy = _proMediumApy;
        proHighApy = _proHighApy;
        streakBonusApy = _streakBonusApy;

        emit AllAPYsUpdated(_liteApy, _proLowApy, _proMediumApy, _proHighApy, _streakBonusApy);
    }

    // ============ View Functions ============

    /**
     * @notice Get goal details including mode and currency
     */
    function getGoalDetails(uint256 goalId)
        external
        view
        returns (
            GoalNFT.GoalMetadata memory goal,
            GoalConfig memory config,
            uint256 currentBalance,
            uint256 progress,
            uint256 apy
        )
    {
        goal = GOAL_NFT.getGoal(goalId);
        config = goalConfigs[goalId];
        address owner = GOAL_NFT.ownerOf(goalId);
        currentBalance = SAVINGS_TOKEN.getBalanceWithInterest(owner, goalId);
        progress = GOAL_NFT.getGoalProgress(goalId);
        bool hasStreak = GOAL_NFT.hasStreakBonus(goalId);
        apy = _getApyForGoal(config, hasStreak);

        return (goal, config, currentBalance, progress, apy);
    }

    /**
     * @notice Get all goals for a user
     */
    function getUserGoals(address user) external view returns (uint256[] memory) {
        return GOAL_NFT.getGoalsByOwner(user);
    }

    /**
     * @notice Get supported currencies
     */
    function getSupportedCurrencies() external view returns (address[] memory) {
        return supportedCurrencies;
    }

    /**
     * @notice Get pool stats for a currency
     */
    function getPoolStats(address currency)
        external
        view
        returns (bool active, uint256 totalDeposited)
    {
        CurrencyPool storage pool = currencyPools[currency];
        return (pool.active, pool.totalDeposited);
    }

    /**
     * @notice Get all current APY values
     * @return lite Lite mode APY in basis points
     * @return proLow Pro Low risk APY in basis points
     * @return proMedium Pro Medium risk APY in basis points
     * @return proHigh Pro High risk APY in basis points
     * @return streakBonus Streak bonus APY in basis points
     */
    function getCurrentApys()
        external
        view
        returns (
            uint256 lite,
            uint256 proLow,
            uint256 proMedium,
            uint256 proHigh,
            uint256 streakBonus
        )
    {
        return (liteApy, proLowApy, proMediumApy, proHighApy, streakBonusApy);
    }

    /**
     * @notice Calculate projected interest
     */
    function calculateProjectedInterest(uint256 goalId, uint256 additionalDays)
        external
        view
        returns (uint256)
    {
        address owner = GOAL_NFT.ownerOf(goalId);
        (uint256 principal,,) = SAVINGS_TOKEN.getDepositInfo(owner, goalId);

        if (principal == 0) return 0;

        GoalConfig memory config = goalConfigs[goalId];
        bool hasStreak = GOAL_NFT.hasStreakBonus(goalId);
        uint256 apy = _getApyForGoal(config, hasStreak);

        uint256 timeProjected = additionalDays * 1 days;
        uint256 projectedInterest =
            (principal * apy * timeProjected) / (BASIS_POINTS * SAVINGS_TOKEN.SECONDS_PER_YEAR());

        return projectedInterest;
    }

    // ============ Admin Functions ============

    /**
     * @notice Update reward pool address
     */
    function updateRewardPool(address newRewardPool) external onlyOwner {
        require(newRewardPool != address(0), "Invalid address");
        rewardPool = newRewardPool;
    }

    /**
     * @notice Update treasury address
     */
    function updateTreasury(address newTreasury) external onlyOwner {
        require(newTreasury != address(0), "Invalid address");
        treasury = newTreasury;
    }

    /**
     * @notice Emergency withdraw
     */
    function emergencyWithdraw(address token, uint256 amount) external onlyOwner {
        IERC20(token).safeTransfer(msg.sender, amount);
    }
}
