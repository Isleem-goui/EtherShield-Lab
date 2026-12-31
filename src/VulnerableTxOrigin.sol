// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

// Exercice local : un numéro de séance sans valeur financière.
contract VulnerableTxOrigin {
    address public immutable responsable = msg.sender;
    uint256 public seance;

    error AccesRefuse();

    function changerSeance(uint256 numero) external {
        // Erreur volontaire : l'origine ne désigne pas toujours l'appelant direct.
        if (tx.origin != responsable) revert AccesRefuse();
        seance = numero;
    }
}
