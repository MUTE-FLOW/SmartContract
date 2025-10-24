// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/**
 * @title MockIDRX
 * @notice Mock IDRX token for testing purposes
 * @dev IDRX is an IDR-pegged stablecoin (Indonesian Rupiah)
 * @dev Using 6 decimals for consistency with USDC and stablecoin standards
 */
contract MockIDRX is ERC20 {
    constructor() ERC20("Mock IDRX", "IDRX") {
        // Mint 15 billion IDRX for testing (~$1M USD equivalent at 15,000 IDR/USD)
        _mint(msg.sender, 15_000_000_000 * 10 ** decimals());
    }

    function decimals() public pure override returns (uint8) {
        return 6; // Using 6 decimals like USDC for consistency
    }

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}
