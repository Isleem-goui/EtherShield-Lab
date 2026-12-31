// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {VulnerableTxOrigin} from "../src/VulnerableTxOrigin.sol";
import {SecureTxOrigin} from "../src/SecureTxOrigin.sol";

contract TxOriginTest is Test {
    VulnerableTxOrigin initial;
    SecureTxOrigin corrige;

    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    address relais = makeAddr("relais");

    function setUp() public {
        vm.startPrank(alice, alice);
        initial = new VulnerableTxOrigin();
        corrige = new SecureTxOrigin();
        vm.stopPrank();
    }

    function test_ResponsableCommun() public view {
        assertEq(initial.responsable(), alice);
        assertEq(corrige.responsable(), alice);
    }

    function test_AppelDirectAutorise() public {
        vm.startPrank(alice, alice);
        initial.changerSeance(2);
        corrige.changerSeance(2);
        vm.stopPrank();

        assertEq(initial.seance(), 2);
        assertEq(corrige.seance(), 2);
    }

    function test_AutreCompteRefuse() public {
        vm.startPrank(bob, bob);
        vm.expectRevert(VulnerableTxOrigin.AccesRefuse.selector);
        initial.changerSeance(3);
        vm.expectRevert(SecureTxOrigin.AccesRefuse.selector);
        corrige.changerSeance(3);
        vm.stopPrank();

        assertEq(initial.seance(), 0);
        assertEq(corrige.seance(), 0);
    }

    function test_ComparaisonAppelIndirect() public {
        vm.startPrank(alice, alice);
        initial.changerSeance(1);
        corrige.changerSeance(1);
        vm.stopPrank();

        // Forge simule l'appelant immédiat puis l'origine de la transaction.
        vm.startPrank(relais, alice);
        initial.changerSeance(2);
        vm.expectRevert(SecureTxOrigin.AccesRefuse.selector);
        corrige.changerSeance(2);
        vm.stopPrank();

        assertEq(initial.seance(), 2);
        assertEq(corrige.seance(), 1);
    }

    function testFuzz_ResponsableIndependantDeOrigine(address origine, uint256 numero) public {
        vm.prank(alice, origine);
        corrige.changerSeance(numero);
        assertEq(corrige.seance(), numero);
    }

    function testFuzz_RefusSansModification(address appelant, address origine) public {
        vm.assume(appelant != alice);
        vm.prank(alice, alice);
        corrige.changerSeance(7);

        vm.expectRevert(SecureTxOrigin.AccesRefuse.selector);
        vm.prank(appelant, origine);
        corrige.changerSeance(8);

        assertEq(corrige.seance(), 7);
    }
}
