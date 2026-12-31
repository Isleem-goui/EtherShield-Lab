// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

contract Stockage {
    uint256 public valeur;

    event ValeurModifiee(address indexed auteur, uint256 ancienneValeur, uint256 nouvelleValeur);

    function modifierValeur(uint256 nouvelleValeur) external {
        uint256 ancienneValeur = valeur;
        valeur = nouvelleValeur;

        emit ValeurModifiee(msg.sender, ancienneValeur, nouvelleValeur);
    }
}
