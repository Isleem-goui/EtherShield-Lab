// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

import {Atelier} from "./Atelier.sol";

contract VulnerableRemboursement is Atelier {
    function _rembourser(address ancien) internal override {
        // Couplage volontaire : la réservation dépend de la disponibilité du carnet.
        carnet.crediter(ancien, 1);
    }
}
