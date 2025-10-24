// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title IYieldStrategy
 * @notice Interface for yield generation strategies
 * @dev Allows pluggable yield strategies (Aave, Compound, Moonwell, etc.)
 */
interface IYieldStrategy {
    /**
     * @notice Deposit USDC to earn yield
     * @param amount Amount of USDC to deposit
     * @return success Whether deposit was successful
     */
    function deposit(uint256 amount) external returns (bool success);

    /**
     * @notice Withdraw USDC from yield protocol
     * @param amount Amount of USDC to withdraw
     * @return success Whether withdrawal was successful
     */
    function withdraw(uint256 amount) external returns (bool success);

    /**
     * @notice Get total balance including earned yield
     * @return Total USDC balance (principal + yield)
     */
    function getTotalBalance() external view returns (uint256);

    /**
     * @notice Get current APY from the yield protocol
     * @return APY in basis points (e.g., 800 = 8%)
     */
    function getCurrentApy() external view returns (uint256);

    /**
     * @notice Get yield earned so far
     * @return Total yield earned in USDC
     */
    function getYieldEarned() external view returns (uint256);

    /**
     * @notice Emergency withdraw all funds
     * @dev Only callable by owner in emergencies
     */
    function emergencyWithdrawAll() external;

    /**
     * @notice Harvest yield and send to recipient
     * @param recipient Address to receive harvested yield
     * @param amount Amount of yield to harvest
     */
    function harvestYield(address recipient, uint256 amount) external;
}
