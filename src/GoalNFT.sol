// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC721URIStorage} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title GoalNFT
 * @notice ERC721 NFT representing user savings goals
 * @dev Each goal gets a unique NFT that tracks progress and metadata
 */
contract GoalNFT is ERC721, ERC721URIStorage, Ownable {
    uint256 private _nextTokenId;

    // Goal status enum
    enum GoalStatus {
        Active,
        Completed,
        Abandoned
    }

    // Goal metadata
    struct GoalMetadata {
        string goalName;
        uint256 targetAmount;
        uint256 dailyRequired;
        uint256 duration; // in days
        uint256 startDate;
        uint256 endDate;
        uint256 totalSaved;
        uint256 lastDepositDate;
        uint256 depositStreak; // consecutive days of deposits
        GoalStatus status;
    }

    // Mapping: token ID => goal metadata
    mapping(uint256 => GoalMetadata) public goals;

    // Mapping: user address => active goal count
    mapping(address => uint256) public activeGoalCount;

    // Maximum active goals per user
    uint256 public constant MAX_ACTIVE_GOALS = 5;

    event GoalCreated(
        uint256 indexed tokenId,
        address indexed owner,
        string goalName,
        uint256 targetAmount,
        uint256 duration
    );
    event GoalUpdated(uint256 indexed tokenId, uint256 totalSaved, uint256 depositStreak);
    event GoalCompleted(uint256 indexed tokenId, uint256 finalAmount);
    event GoalAbandoned(uint256 indexed tokenId);

    constructor() ERC721("StackSave Goal", "GOAL") Ownable(msg.sender) {}

    /**
     * @notice Mint a new goal NFT
     * @param to User address
     * @param goalName Name of the goal (e.g., "MacBook Pro")
     * @param targetAmount Target amount in USDC (with decimals)
     * @param duration Duration in days
     * @return tokenId The newly minted token ID
     */
    function mintGoal(address to, string memory goalName, uint256 targetAmount, uint256 duration)
        external
        onlyOwner
        returns (uint256)
    {
        require(activeGoalCount[to] < MAX_ACTIVE_GOALS, "Max active goals reached");

        uint256 tokenId = _nextTokenId++;
        _safeMint(to, tokenId);

        uint256 dailyRequired = targetAmount / duration;
        uint256 startDate = block.timestamp;
        uint256 endDate = startDate + (duration * 1 days);

        goals[tokenId] = GoalMetadata({
            goalName: goalName,
            targetAmount: targetAmount,
            dailyRequired: dailyRequired,
            duration: duration,
            startDate: startDate,
            endDate: endDate,
            totalSaved: 0,
            lastDepositDate: 0,
            depositStreak: 0,
            status: GoalStatus.Active
        });

        activeGoalCount[to]++;

        emit GoalCreated(tokenId, to, goalName, targetAmount, duration);
        return tokenId;
    }

    /**
     * @notice Update goal progress after a deposit
     * @param tokenId Goal NFT token ID
     * @param depositAmount Amount deposited
     */
    function updateGoalProgress(uint256 tokenId, uint256 depositAmount) external onlyOwner {
        GoalMetadata storage goal = goals[tokenId];
        require(goal.status == GoalStatus.Active, "Goal is not active");

        goal.totalSaved += depositAmount;

        // Update streak
        uint256 daysSinceLastDeposit = goal.lastDepositDate > 0
            ? (block.timestamp - goal.lastDepositDate) / 1 days
            : 0;

        if (daysSinceLastDeposit == 1) {
            // Consecutive day deposit
            goal.depositStreak++;
        } else if (daysSinceLastDeposit > 1) {
            // Streak broken
            goal.depositStreak = 1;
        } else if (goal.lastDepositDate == 0) {
            // First deposit
            goal.depositStreak = 1;
        }

        goal.lastDepositDate = block.timestamp;

        emit GoalUpdated(tokenId, goal.totalSaved, goal.depositStreak);

        // Check if goal is completed
        if (goal.totalSaved >= goal.targetAmount) {
            _completeGoal(tokenId);
        }
    }

    /**
     * @notice Mark goal as completed
     * @param tokenId Goal NFT token ID
     */
    function _completeGoal(uint256 tokenId) internal {
        GoalMetadata storage goal = goals[tokenId];
        require(goal.status == GoalStatus.Active, "Goal is not active");

        goal.status = GoalStatus.Completed;
        address owner = ownerOf(tokenId);
        activeGoalCount[owner]--;

        emit GoalCompleted(tokenId, goal.totalSaved);
    }

    /**
     * @notice Mark goal as abandoned (early withdrawal)
     * @param tokenId Goal NFT token ID
     */
    function abandonGoal(uint256 tokenId) external onlyOwner {
        GoalMetadata storage goal = goals[tokenId];
        require(goal.status == GoalStatus.Active, "Goal is not active");

        goal.status = GoalStatus.Abandoned;
        address owner = ownerOf(tokenId);
        activeGoalCount[owner]--;

        emit GoalAbandoned(tokenId);
    }

    /**
     * @notice Get goal metadata
     * @param tokenId Goal NFT token ID
     * @return Goal metadata struct
     */
    function getGoal(uint256 tokenId) external view returns (GoalMetadata memory) {
        require(_ownerOf(tokenId) != address(0), "Goal does not exist");
        return goals[tokenId];
    }

    /**
     * @notice Get goal progress percentage
     * @param tokenId Goal NFT token ID
     * @return Progress percentage (0-100)
     */
    function getGoalProgress(uint256 tokenId) external view returns (uint256) {
        GoalMetadata memory goal = goals[tokenId];
        if (goal.targetAmount == 0) return 0;
        return (goal.totalSaved * 100) / goal.targetAmount;
    }

    /**
     * @notice Check if user has a streak bonus (7+ consecutive days)
     * @param tokenId Goal NFT token ID
     * @return Whether user has streak bonus
     */
    function hasStreakBonus(uint256 tokenId) external view returns (bool) {
        return goals[tokenId].depositStreak >= 7;
    }

    /**
     * @notice Get all token IDs owned by an address
     * @param owner Address to query
     * @return Array of token IDs
     */
    function getGoalsByOwner(address owner) external view returns (uint256[] memory) {
        uint256 balance = balanceOf(owner);
        uint256[] memory tokenIds = new uint256[](balance);
        uint256 currentIndex = 0;

        for (uint256 i = 0; i < _nextTokenId; i++) {
            if (_ownerOf(i) == owner) {
                tokenIds[currentIndex] = i;
                currentIndex++;
                if (currentIndex == balance) break;
            }
        }

        return tokenIds;
    }

    /**
     * @notice Check if goal deadline has passed
     * @param tokenId Goal NFT token ID
     * @return Whether deadline has passed
     */
    function isDeadlinePassed(uint256 tokenId) external view returns (bool) {
        return block.timestamp > goals[tokenId].endDate;
    }

    // Override required functions
    function tokenURI(uint256 tokenId) public view override(ERC721, ERC721URIStorage) returns (string memory) {
        return super.tokenURI(tokenId);
    }

    function supportsInterface(bytes4 interfaceId) public view override(ERC721, ERC721URIStorage) returns (bool) {
        return super.supportsInterface(interfaceId);
    }
}
