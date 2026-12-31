// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

contract Payable {
    mapping(address => uint256) public soldes;

    error MontantNul();
    error SoldeInsuffisant();
    error TransfertEchoue();

    event Depot(address indexed compte, uint256 montant);
    event Retrait(address indexed compte, uint256 montant);

    function deposer() public payable {
        if (msg.value == 0) revert MontantNul();

        soldes[msg.sender] += msg.value;

        emit Depot(msg.sender, msg.value);
    }

    receive() external payable {
        deposer();
    }

    function retirer(uint256 montant) external {
        if (montant == 0) revert MontantNul();
        if (montant > soldes[msg.sender]) revert SoldeInsuffisant();

        soldes[msg.sender] -= montant;

        (bool succes,) = payable(msg.sender).call{value: montant}("");
        if (!succes) revert TransfertEchoue();

        emit Retrait(msg.sender, montant);
    }
}
