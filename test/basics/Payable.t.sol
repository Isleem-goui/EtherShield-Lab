// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {Payable} from "../../src/basics/Payable.sol";

contract PayableTest is Test {
    Payable caisse;
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");

    function setUp() public {
        caisse = new Payable();
        vm.deal(alice, 10 ether);
    }

    function test_Depot() public {
        vm.expectEmit(true, false, false, true, address(caisse));
        emit Payable.Depot(alice, 2 ether);

        vm.prank(alice);
        caisse.deposer{value: 2 ether}();

        assertEq(caisse.soldes(alice), 2 ether);
        assertEq(address(caisse).balance, 2 ether);
        assertEq(alice.balance, 8 ether);
    }

    function test_EnvoiDirectEtCumul() public {
        vm.startPrank(alice);

        caisse.deposer{value: 1 ether}();

        (bool succes,) = address(caisse).call{value: 2 ether}("");

        vm.stopPrank();

        assertTrue(succes);
        assertEq(caisse.soldes(alice), 3 ether);
        assertEq(address(caisse).balance, 3 ether);
    }

    function test_RetraitPartiel() public {
        vm.startPrank(alice);

        caisse.deposer{value: 3 ether}();

        vm.expectEmit(true, false, false, true, address(caisse));
        emit Payable.Retrait(alice, 1 ether);

        caisse.retirer(1 ether);

        vm.stopPrank();

        assertEq(caisse.soldes(alice), 2 ether);
        assertEq(address(caisse).balance, 2 ether);
        assertEq(alice.balance, 8 ether);
    }

    function test_MontantsNuls() public {
        vm.expectRevert(Payable.MontantNul.selector);
        caisse.deposer();

        vm.expectRevert(Payable.MontantNul.selector);
        caisse.retirer(0);
    }

    function test_SoldesSepares() public {
        vm.prank(alice);
        caisse.deposer{value: 2 ether}();

        vm.expectRevert(Payable.SoldeInsuffisant.selector);

        vm.prank(bob);
        caisse.retirer(1 ether);

        assertEq(caisse.soldes(alice), 2 ether);
        assertEq(caisse.soldes(bob), 0);
    }

    function test_TransfertRefuseConserveLeSolde() public {
        vm.deal(address(this), 1 ether);

        caisse.deposer{value: 1 ether}();

        vm.expectRevert(Payable.TransfertEchoue.selector);
        caisse.retirer(1 ether);

        assertEq(caisse.soldes(address(this)), 1 ether);
        assertEq(address(caisse).balance, 1 ether);
    }

    function testFuzz_RetraitTotal(uint256 montant) public {
        montant = bound(montant, 1, 10 ether);

        vm.startPrank(alice);

        caisse.deposer{value: montant}();
        caisse.retirer(montant);

        vm.stopPrank();

        assertEq(caisse.soldes(alice), 0);
        assertEq(address(caisse).balance, 0);
        assertEq(alice.balance, 10 ether);
    }
}
