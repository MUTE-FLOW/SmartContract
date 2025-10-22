// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "../interfaces/IYieldStrategy.sol";
import "../interfaces/IAavePool.sol";

/**
 * @title AaveYieldStrategy
 * @notice Yield strategy using Aave v3 lending protocol
 * @dev Deposits USDC to Aave, earns lending APY, withdraws on demand
 */
contract AaveYieldStrategy is IYieldStrategy, Ownable {
    using SafeERC20 for IERC20;

    IERC20 public immutable usdc;
    IAavePool public immutable aavePool;
    IAToken public immutable aUSDC; // Aave interest-bearing token

    uint256 private initialDeposit; // Track initial deposit for yield calculation

    // Events
    event Deposited(uint256 amount, uint256 totalBalance);
    event Withdrawn(uint256 amount, uint256 totalBalance);
    event YieldHarvested(uint256 yieldAmount);

    /**
     * @notice Constructor
     * @param _usdc USDC token address
     * @param _aavePool Aave v3 Pool address
     * @param _aUSDC Aave USDC (aUSDC) token address
     */
    constructor(address _usdc, address _aavePool, address _aUSDC) Ownable(msg.sender) {
        require(_usdc != address(0), "Invalid USDC");
        require(_aavePool != address(0), "Invalid Aave Pool");
        require(_aUSDC != address(0), "Invalid aUSDC");

        usdc = IERC20(_usdc);
        aavePool = IAavePool(_aavePool);
        aUSDC = IAToken(_aUSDC);
    }

    /**
     * @notice Deposit USDC to Aave
     * @param amount Amount of USDC to deposit
     * @return success Whether deposit was successful
     */
    function deposit(uint256 amount) external onlyOwner returns (bool success) {
        require(amount > 0, "Amount must be > 0");

        // Transfer USDC from caller (StackSave contract)
        usdc.safeTransferFrom(msg.sender, address(this), amount);

        // Approve Aave Pool
        usdc.approve(address(aavePool), amount);

        // Supply to Aave (receive aUSDC in return)
        aavePool.supply(address(usdc), amount, address(this), 0);

        initialDeposit += amount;

        emit Deposited(amount, getTotalBalance());
        return true;
    }

    /**
     * @notice Withdraw USDC from Aave
     * @param amount Amount of USDC to withdraw
     * @return success Whether withdrawal was successful
     */
    function withdraw(uint256 amount) external onlyOwner returns (bool success) {
        require(amount > 0, "Amount must be > 0");
        require(amount <= getTotalBalance(), "Insufficient balance");

        // Withdraw from Aave (aUSDC is burned, receive USDC)
        uint256 withdrawn = aavePool.withdraw(address(usdc), amount, address(this));

        // Transfer USDC back to caller (StackSave contract)
        usdc.safeTransfer(msg.sender, withdrawn);

        // Update tracking (reduce proportionally)
        if (withdrawn >= initialDeposit) {
            initialDeposit = 0;
        } else {
            initialDeposit -= withdrawn;
        }

        emit Withdrawn(withdrawn, getTotalBalance());
        return true;
    }

    /**
     * @notice Get total balance including earned yield
     * @return Total USDC balance (aUSDC represents USDC 1:1 + interest)
     */
    function getTotalBalance() public view returns (uint256) {
        return aUSDC.balanceOf(address(this));
    }

    /**
     * @notice Get current APY from Aave
     * @dev This is a simplified version - in production, fetch from Aave oracle
     * @return APY in basis points (e.g., 800 = 8%)
     */
    function getCurrentAPY() external pure returns (uint256) {
        // In production, fetch real-time APY from Aave
        // For now, return conservative estimate
        return 600; // 6% APY (conservative estimate for USDC lending)
    }

    /**
     * @notice Get yield earned so far
     * @return Total yield earned in USDC
     */
    function getYieldEarned() public view returns (uint256) {
        uint256 currentBalance = getTotalBalance();
        if (currentBalance > initialDeposit) {
            return currentBalance - initialDeposit;
        }
        return 0;
    }

    /**
     * @notice Emergency withdraw all funds
     * @dev Only callable by owner in emergencies
     */
    function emergencyWithdrawAll() external onlyOwner {
        uint256 balance = getTotalBalance();
        if (balance > 0) {
            aavePool.withdraw(address(usdc), type(uint256).max, msg.sender);
            initialDeposit = 0;
        }
    }

    /**
     * @notice Harvest yield and send to treasury/reward pool
     * @dev Allows platform to claim yield spread
     * @param recipient Address to receive harvested yield
     * @param amount Amount of yield to harvest
     */
    function harvestYield(address recipient, uint256 amount) external onlyOwner {
        require(recipient != address(0), "Invalid recipient");
        uint256 availableYield = getYieldEarned();
        require(amount <= availableYield, "Insufficient yield");

        // Withdraw yield from Aave
        aavePool.withdraw(address(usdc), amount, recipient);

        // Don't reduce initialDeposit since this is only yield

        emit YieldHarvested(amount);
    }
}
