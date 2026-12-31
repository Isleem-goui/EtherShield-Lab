// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

contract Identite {
    address public dernierAppelant;
    address public derniereOrigine;

    event AppelEnregistre(address appelant, address origine);

    function enregistrer() external {
        dernierAppelant = msg.sender;
        derniereOrigine = tx.origin;

        emit AppelEnregistre(dernierAppelant, derniereOrigine);
    }
}
