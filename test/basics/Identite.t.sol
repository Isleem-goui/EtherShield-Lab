// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {Identite} from "../../src/basics/Identite.sol";

contract Intermediaire {
    function appeler(Identite cible) external {
        cible.enregistrer();
    }
}

contract IdentiteTest is Test {
    Identite identite;
    Intermediaire intermediaire;
    address alice = makeAddr("alice");

    function setUp() public {
        identite = new Identite();
        intermediaire = new Intermediaire();
    }

    function test_AppelDirect() public {
        vm.prank(alice, alice);
        identite.enregistrer();

        assertEq(identite.dernierAppelant(), alice);
        assertEq(identite.derniereOrigine(), alice);
    }

    function test_AppelIndirect() public {
        vm.prank(alice, alice);
        intermediaire.appeler(identite);

        assertEq(identite.dernierAppelant(), address(intermediaire));
        assertEq(identite.derniereOrigine(), alice);
    }
}
