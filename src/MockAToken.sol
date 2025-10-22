// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title MockAToken
 * @notice Mock Aave aToken (interest-bearing token) for testing
 * @dev Simulates aUSDC/aIDRX behavior with automatic yield accrual
 */
contract MockAToken is ERC20, Ownable {
    uint256 public liquidityIndex = 1e27; // Ray precision (Aave standard)
    uint256 public lastUpdateTimestamp;
    uint256 public constant MOCK_APY = 600; // 6% APY in basis points

    mapping(address => uint256) private scaledBalances;
    uint256 private totalScaledSupply;

    event LiquidityIndexUpdated(uint256 newIndex);

    constructor(string memory name, string memory symbol)
        ERC20(name, symbol)
        Ownable(msg.sender)
    {
        lastUpdateTimestamp = block.timestamp;
    }

    /**
     * @notice Mint aTokens (called by MockAavePool on supply)
     * @param account Address to mint to
     * @param amount Amount to mint
     */
    function mint(address account, uint256 amount) external onlyOwner {
        require(account != address(0), "Invalid address");

        updateLiquidityIndex();

        // Convert amount to scaled balance
        uint256 scaledAmount = (amount * 1e27) / liquidityIndex;
        scaledBalances[account] += scaledAmount;
        totalScaledSupply += scaledAmount;

        emit Transfer(address(0), account, amount);
    }

    /**
     * @notice Burn aTokens (called by MockAavePool on withdraw)
     * @param account Address to burn from
     * @param amount Amount to burn
     */
    function burn(address account, uint256 amount) external onlyOwner {
        require(account != address(0), "Invalid address");

        updateLiquidityIndex();

        // Convert amount to scaled balance
        uint256 scaledAmount = (amount * 1e27) / liquidityIndex;
        require(scaledBalances[account] >= scaledAmount, "Insufficient balance");

        scaledBalances[account] -= scaledAmount;
        totalScaledSupply -= scaledAmount;

        emit Transfer(account, address(0), amount);
    }

    /**
     * @notice Get balance with accrued interest
     * @param account Address to query
     * @return Balance including yield
     */
    function balanceOf(address account) public view override returns (uint256) {
        uint256 currentIndex = getCurrentLiquidityIndex();
        return (scaledBalances[account] * currentIndex) / 1e27;
    }

    /**
     * @notice Get scaled balance (without interest)
     * @param account Address to query
     * @return Scaled balance
     */
    function scaledBalanceOf(address account) external view returns (uint256) {
        return scaledBalances[account];
    }

    /**
     * @notice Get total supply with accrued interest
     * @return Total supply including yield
     */
    function totalSupply() public view override returns (uint256) {
        uint256 currentIndex = getCurrentLiquidityIndex();
        return (totalScaledSupply * currentIndex) / 1e27;
    }

    /**
     * @notice Update liquidity index to accrue interest
     */
    function updateLiquidityIndex() public {
        liquidityIndex = getCurrentLiquidityIndex();
        lastUpdateTimestamp = block.timestamp;
        emit LiquidityIndexUpdated(liquidityIndex);
    }

    /**
     * @notice Calculate current liquidity index with accrued interest
     * @return Current liquidity index
     */
    function getCurrentLiquidityIndex() public view returns (uint256) {
        if (totalScaledSupply == 0) return liquidityIndex;

        uint256 timeElapsed = block.timestamp - lastUpdateTimestamp;
        if (timeElapsed == 0) return liquidityIndex;

        // Calculate interest: index * (1 + APY * time / year)
        // APY is in basis points, so divide by 10000
        uint256 interestRate = (MOCK_APY * 1e27 * timeElapsed) / (10000 * 365 days);
        uint256 newIndex = liquidityIndex + (liquidityIndex * interestRate) / 1e27;

        return newIndex;
    }

    /**
     * @notice Override transfer to work with scaled balances
     */
    function transfer(address to, uint256 amount) public override returns (bool) {
        updateLiquidityIndex();

        uint256 scaledAmount = (amount * 1e27) / liquidityIndex;
        require(scaledBalances[msg.sender] >= scaledAmount, "Insufficient balance");

        scaledBalances[msg.sender] -= scaledAmount;
        scaledBalances[to] += scaledAmount;

        emit Transfer(msg.sender, to, amount);
        return true;
    }

    /**
     * @notice Override transferFrom to work with scaled balances
     */
    function transferFrom(address from, address to, uint256 amount) public override returns (bool) {
        updateLiquidityIndex();

        uint256 scaledAmount = (amount * 1e27) / liquidityIndex;
        require(scaledBalances[from] >= scaledAmount, "Insufficient balance");

        // Check allowance
        uint256 currentAllowance = allowance(from, msg.sender);
        require(currentAllowance >= amount, "Insufficient allowance");

        scaledBalances[from] -= scaledAmount;
        scaledBalances[to] += scaledAmount;

        if (currentAllowance != type(uint256).max) {
            _approve(from, msg.sender, currentAllowance - amount);
        }

        emit Transfer(from, to, amount);
        return true;
    }
}
