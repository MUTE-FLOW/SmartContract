// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title IAavePool
 * @notice Simplified interface for Aave v3 Pool
 * @dev Based on Aave v3 documentation
 */
interface IAavePool {
    /**
     * @notice Supplies an amount of underlying asset into the reserve
     * @param asset The address of the underlying asset to supply
     * @param amount The amount to be supplied
     * @param onBehalfOf The address that will receive the aTokens
     * @param referralCode Code used to register the integrator
     */
    function supply(address asset, uint256 amount, address onBehalfOf, uint16 referralCode) external;

    /**
     * @notice Withdraws an amount of underlying asset from the reserve
     * @param asset The address of the underlying asset to withdraw
     * @param amount The underlying amount to be withdrawn
     * @param to The address that will receive the underlying
     * @return The final amount withdrawn
     */
    function withdraw(address asset, uint256 amount, address to) external returns (uint256);

    /**
     * @notice Returns the state and configuration of the reserve
     * @param asset The address of the underlying asset of the reserve
     * @return liquidityIndex The liquidity index of the reserve
     */
    function getReserveNormalizedIncome(address asset) external view returns (uint256 liquidityIndex);
}

/**
 * @title IAToken
 * @notice Interface for Aave interest-bearing token
 */
interface IAToken {
    /**
     * @notice Returns the amount of tokens owned by account
     * @param account The address to query
     * @return The amount of tokens
     */
    function balanceOf(address account) external view returns (uint256);

    /**
     * @notice Returns scaled balance (without interest)
     * @param account The address to query
     * @return The scaled balance
     */
    function scaledBalanceOf(address account) external view returns (uint256);
}
