// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "./MockAToken.sol";
import "./interfaces/IAavePool.sol";

/**
 * @title MockAavePool
 * @notice Mock Aave Pool for testing yield strategies
 * @dev Simulates Aave v3 Pool behavior with automatic yield generation
 */
contract MockAavePool is IAavePool {
    using SafeERC20 for IERC20;

    // Mapping: asset => aToken
    mapping(address => MockAToken) public aTokens;

    // Mapping: asset => total supplied
    mapping(address => uint256) public totalSupplied;

    event AssetRegistered(address indexed asset, address indexed aToken);
    event Supplied(address indexed asset, address indexed user, uint256 amount);
    event Withdrawn(address indexed asset, address indexed user, uint256 amount);

    /**
     * @notice Register a new asset with its corresponding aToken
     * @param asset Underlying asset (USDC, IDRX, etc.)
     * @param name aToken name (e.g., "Aave USDC")
     * @param symbol aToken symbol (e.g., "aUSDC")
     */
    function registerAsset(address asset, string memory name, string memory symbol) external {
        require(asset != address(0), "Invalid asset");
        require(address(aTokens[asset]) == address(0), "Asset already registered");

        MockAToken aToken = new MockAToken(name, symbol);
        aTokens[asset] = aToken;

        emit AssetRegistered(asset, address(aToken));
    }

    /**
     * @notice Supply asset to the pool (like Aave supply)
     * @param asset The address of the underlying asset
     * @param amount The amount to supply
     * @param onBehalfOf The address that will receive aTokens
     * @param referralCode Referral code (unused in mock)
     */
    function supply(
        address asset,
        uint256 amount,
        address onBehalfOf,
        uint16 referralCode
    ) external override {
        referralCode; // Silence unused parameter warning

        require(amount > 0, "Amount must be > 0");
        require(address(aTokens[asset]) != address(0), "Asset not registered");

        MockAToken aToken = aTokens[asset];

        // Transfer underlying asset from user to pool
        IERC20(asset).safeTransferFrom(msg.sender, address(this), amount);

        // Mint aTokens to user (1:1 initially, then accrues interest)
        aToken.mint(onBehalfOf, amount);

        totalSupplied[asset] += amount;

        emit Supplied(asset, onBehalfOf, amount);
    }

    /**
     * @notice Withdraw asset from the pool (like Aave withdraw)
     * @param asset The address of the underlying asset
     * @param amount The amount to withdraw (use type(uint256).max for all)
     * @param to The address that will receive the asset
     * @return The actual amount withdrawn
     */
    function withdraw(
        address asset,
        uint256 amount,
        address to
    ) external override returns (uint256) {
        require(address(aTokens[asset]) != address(0), "Asset not registered");

        MockAToken aToken = aTokens[asset];
        uint256 userBalance = aToken.balanceOf(msg.sender);

        // If amount is max, withdraw all
        uint256 withdrawAmount = amount == type(uint256).max ? userBalance : amount;

        require(withdrawAmount > 0, "Amount must be > 0");
        require(withdrawAmount <= userBalance, "Insufficient aToken balance");

        // Check pool has enough liquidity
        uint256 availableLiquidity = IERC20(asset).balanceOf(address(this));
        require(withdrawAmount <= availableLiquidity, "Insufficient pool liquidity");

        // Burn aTokens from user
        aToken.burn(msg.sender, withdrawAmount);

        // Transfer underlying asset to recipient
        IERC20(asset).safeTransfer(to, withdrawAmount);

        if (totalSupplied[asset] >= withdrawAmount) {
            totalSupplied[asset] -= withdrawAmount;
        } else {
            totalSupplied[asset] = 0;
        }

        emit Withdrawn(asset, to, withdrawAmount);

        return withdrawAmount;
    }

    /**
     * @notice Get the normalized income (liquidity index) of a reserve
     * @param asset The address of the underlying asset
     * @return The liquidity index (in ray precision)
     */
    function getReserveNormalizedIncome(address asset) external view override returns (uint256) {
        require(address(aTokens[asset]) != address(0), "Asset not registered");
        return aTokens[asset].getCurrentLiquidityIndex();
    }

    /**
     * @notice Get aToken address for an asset
     * @param asset The underlying asset address
     * @return The aToken address
     */
    function getAToken(address asset) external view returns (address) {
        return address(aTokens[asset]);
    }

    /**
     * @notice Fund the pool with extra tokens to simulate yield
     * @dev Helper for testing - adds liquidity to pay out yield
     * @param asset The asset to fund
     * @param amount The amount to add
     */
    function fundYield(address asset, uint256 amount) external {
        require(address(aTokens[asset]) != address(0), "Asset not registered");
        IERC20(asset).safeTransferFrom(msg.sender, address(this), amount);
    }

    /**
     * @notice Get pool liquidity for an asset
     * @param asset The asset to query
     * @return Available liquidity
     */
    function getAvailableLiquidity(address asset) external view returns (uint256) {
        return IERC20(asset).balanceOf(address(this));
    }
}
