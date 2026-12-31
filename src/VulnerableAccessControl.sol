// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

contract VulnerableAccessControl {
    uint256 public fee = 1;
    address public treasury;

    event FeeUpdated(uint256 oldFee, uint256 newFee);
    event TreasuryUpdated(address indexed oldTreasury, address indexed newTreasury);

    function setFee(uint256 newFee) external {
        emit FeeUpdated(fee, newFee);
        fee = newFee;
    }

    function setTreasury(address newTreasury) external {
        emit TreasuryUpdated(treasury, newTreasury);
        treasury = newTreasury;
    }
}
