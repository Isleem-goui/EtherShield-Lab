// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

contract SecureTxOrigin {
    address public immutable responsable = msg.sender;
    uint256 public seance;

    error AccesRefuse();

    function changerSeance(uint256 numero) external {
        if (msg.sender != responsable) revert AccesRefuse();
        seance = numero;
    }
}
