// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

import {Atelier} from "./Atelier.sol";

contract SecureRemboursement is Atelier {
    mapping(address => uint256) public enAttente;

    error AucunPoint();

    event PointDu(address indexed membre);
    event PointsRecuperes(address indexed membre, uint256 nombre);

    function _rembourser(address ancien) internal override {
        enAttente[ancien] += 1;
        emit PointDu(ancien);
    }

    function recuperer() external {
        uint256 nombre = enAttente[msg.sender];
        if (nombre == 0) revert AucunPoint();

        // Si le carnet est indisponible, le revert rétablit le crédit.
        enAttente[msg.sender] = 0;
        emit PointsRecuperes(msg.sender, nombre);
        carnet.crediter(msg.sender, nombre);
    }
}
