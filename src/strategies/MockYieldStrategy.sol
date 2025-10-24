// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IYieldStrategy} from "../interfaces/IYieldStrategy.sol";

/**
 * @title MockYieldStrategy
 * @notice Mock yield strategy for testing with configurable APY
 * @dev For testing only - simulates yield generation without actual DeFi integration
 */
contract MockYieldStrategy is IYieldStrategy, Ownable {
    using SafeERC20 for IERC20;

    IERC20 public immutable USDC;

    uint256 private totalDeposited;
    uint256 private depositTimestamp;
    uint256 public immutable MOCK_APY; // Configurable APY per strategy instance

    event Deposited(uint256 amount);
    event Withdrawn(uint256 amount);
    event YieldHarvested(uint256 amount);

    constructor(address _usdc, uint256 _apy) Ownable(msg.sender) {
        require(_usdc != address(0), "Invalid USDC");
        require(_apy > 0, "Invalid APY");
        USDC = IERC20(_usdc);
        MOCK_APY = _apy;
        depositTimestamp = block.timestamp;
    }

    function deposit(uint256 amount) external onlyOwner returns (bool) {
        require(amount > 0, "Amount must be > 0");

        USDC.safeTransferFrom(msg.sender, address(this), amount);
        totalDeposited += amount;

        emit Deposited(amount);
        return true;
    }

    function withdraw(uint256 amount) external onlyOwner returns (bool) {
        require(amount > 0, "Amount must be > 0");
        require(amount <= getTotalBalance(), "Insufficient balance");

        USDC.safeTransfer(msg.sender, amount);

        // Update totalDeposited proportionally
        if (amount >= totalDeposited) {
            totalDeposited = 0;
        } else {
            totalDeposited -= amount;
        }

        emit Withdrawn(amount);
        return true;
    }

    function getTotalBalance() public view returns (uint256) {
        // Simulate yield: balance = principal + (time elapsed * APY)
        uint256 timeElapsed = block.timestamp - depositTimestamp;
        uint256 yield = (totalDeposited * MOCK_APY * timeElapsed) / (10000 * 365 days);
        return totalDeposited + yield;
    }

    function getCurrentApy() external view returns (uint256) {
        return MOCK_APY;
    }

    function getYieldEarned() external view returns (uint256) {
        uint256 totalBalance = getTotalBalance();
        if (totalBalance > totalDeposited) {
            return totalBalance - totalDeposited;
        }
        return 0;
    }

    function emergencyWithdrawAll() external onlyOwner {
        uint256 balance = USDC.balanceOf(address(this));
        if (balance > 0) {
            USDC.safeTransfer(msg.sender, balance);
            totalDeposited = 0;
        }
    }

    function harvestYield(address recipient, uint256 amount) external onlyOwner {
        require(recipient != address(0), "Invalid recipient");
        require(amount <= USDC.balanceOf(address(this)), "Insufficient balance");

        USDC.safeTransfer(recipient, amount);
        emit YieldHarvested(amount);
    }

    // Helper function to fund mock yield
    function fundYield(uint256 amount) external {
        USDC.safeTransferFrom(msg.sender, address(this), amount);
    }
}
