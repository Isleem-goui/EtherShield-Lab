// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {SecureTxOrigin} from "../src/SecureTxOrigin.sol";

contract SeanceHandler is Test {
    SecureTxOrigin private immutable tableau;
    address private immutable responsable;
    address private immutable relais = makeAddr("relais");
    uint256 public seanceAttendue;

    constructor(SecureTxOrigin cible, address alice) {
        tableau = cible;
        responsable = alice;
    }

    function autoriser(uint256 numero, address origine) external {
        vm.prank(responsable, origine);
        tableau.changerSeance(numero);
        seanceAttendue = numero;
    }

    function refuser(address appelant, address origine, uint256 numero) external {
        if (appelant == responsable) appelant = relais;
        verifierRefus(appelant, origine, numero);
    }

    // Tirer deux adresses au hasard ne suffit pas pour couvrir ce cas précis.
    function appelIndirect(uint256 numero) external {
        verifierRefus(relais, responsable, numero);
    }

    function verifierRefus(address appelant, address origine, uint256 numero) private {
        vm.expectRevert(SecureTxOrigin.AccesRefuse.selector);
        vm.prank(appelant, origine);
        tableau.changerSeance(numero);
    }
}

contract SecureTxOriginInvariantTest is Test {
    address private alice = makeAddr("alice");
    SecureTxOrigin private tableau;
    SeanceHandler private actions;

    function setUp() public {
        vm.prank(alice, alice);
        tableau = new SecureTxOrigin();
        actions = new SeanceHandler(tableau, alice);
        targetContract(address(actions));
    }

    function invariant_DerniereSeanceAutorisee() public view {
        assertEq(tableau.responsable(), alice);
        assertEq(tableau.seance(), actions.seanceAttendue());
    }

    function test_RefusEntreDeuxChangementsValides() public {
        actions.autoriser(5, alice);
        actions.appelIndirect(42);
        assertEq(tableau.seance(), 5);
        actions.autoriser(9, alice);
        assertEq(tableau.seance(), 9);
    }
}
