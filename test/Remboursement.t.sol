// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {Atelier, CarnetPoints} from "../src/Atelier.sol";
import {VulnerableRemboursement} from "../src/VulnerableRemboursement.sol";
import {SecureRemboursement} from "../src/SecureRemboursement.sol";

contract RemboursementTest is Test {
    VulnerableRemboursement initial;
    SecureRemboursement corrige;
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    address ines = makeAddr("ines");

    error CarnetIndisponible();

    function setUp() public {
        initial = new VulnerableRemboursement();
        corrige = new SecureRemboursement();
        initial.attribuer(alice);
        corrige.attribuer(alice);
    }

    // Panne simulée uniquement sur le carnet local de cette instance Forge.
    function simulerPanne(CarnetPoints carnet) internal {
        vm.mockCallRevert(
            address(carnet),
            abi.encodeWithSelector(CarnetPoints.crediter.selector),
            abi.encodeWithSelector(CarnetIndisponible.selector)
        );
    }

    function test_PremierePlaceSansRemboursement() public view {
        assertEq(initial.titulaire(), alice);
        assertEq(corrige.titulaire(), alice);
        assertEq(corrige.enAttente(alice), 0);
    }

    function test_RemboursementNormal() public {
        initial.attribuer(bob);
        corrige.attribuer(bob);
        assertEq(initial.carnet().points(alice), 1);
        assertEq(corrige.carnet().points(alice), 0);
        vm.prank(alice);
        corrige.recuperer();
        assertEq(corrige.carnet().points(alice), 1);
        assertEq(corrige.enAttente(alice), 0);
    }

    function test_PanneAvantEtApres() public {
        simulerPanne(initial.carnet());
        simulerPanne(corrige.carnet());

        vm.expectRevert(CarnetIndisponible.selector);
        initial.attribuer(bob);
        assertEq(initial.titulaire(), alice);
        assertEq(initial.carnet().points(alice), 0);

        corrige.attribuer(bob);
        assertEq(corrige.titulaire(), bob);
        assertEq(corrige.enAttente(alice), 1);
    }

    function test_RepriseSansPerteNiDoubleCredit() public {
        simulerPanne(corrige.carnet());
        corrige.attribuer(bob);
        vm.expectRevert(CarnetIndisponible.selector);
        vm.prank(alice);
        corrige.recuperer();
        assertEq(corrige.enAttente(alice), 1);

        corrige.attribuer(ines);
        assertEq(corrige.titulaire(), ines);
        vm.clearMockedCalls();
        vm.startPrank(alice);
        corrige.recuperer();
        vm.expectRevert(SecureRemboursement.AucunPoint.selector);
        corrige.recuperer();
        vm.stopPrank();

        assertEq(corrige.carnet().points(alice), 1);
        assertEq(corrige.enAttente(bob), 1);
    }

    function test_SoldesIndividuels() public {
        corrige.attribuer(bob);
        vm.expectRevert(SecureRemboursement.AucunPoint.selector);
        vm.prank(bob);
        corrige.recuperer();
        assertEq(corrige.enAttente(alice), 1);
        assertEq(corrige.carnet().points(bob), 0);
    }

    function test_AttributionReservee() public {
        vm.expectRevert(Atelier.AccesRefuse.selector);
        vm.prank(bob);
        corrige.attribuer(ines);
        assertEq(corrige.titulaire(), alice);
    }

    function test_CarnetReserveALAtelier() public {
        CarnetPoints carnet = corrige.carnet();
        vm.expectRevert(CarnetPoints.AtelierRequis.selector);
        carnet.crediter(alice, 1);
        assertEq(carnet.points(alice), 0);
    }

    function test_ChangementInvalideSansCredit() public {
        vm.expectRevert(Atelier.TitulaireInvalide.selector);
        corrige.attribuer(alice);
        vm.expectRevert(Atelier.TitulaireInvalide.selector);
        corrige.attribuer(address(0));
        assertEq(corrige.enAttente(alice), 0);
    }

    function testFuzz_ConservationDesPoints(uint8 tours) public {
        uint256 n = bound(tours, 1, 20);
        simulerPanne(corrige.carnet());
        for (uint256 i; i < n; ++i) {
            corrige.attribuer(bob);
            corrige.attribuer(alice);
        }
        assertEq(corrige.enAttente(alice), n);
        assertEq(corrige.enAttente(bob), n);
        vm.clearMockedCalls();
        vm.prank(alice);
        corrige.recuperer();
        assertEq(corrige.enAttente(alice), 0);
        assertEq(corrige.carnet().points(alice) + corrige.enAttente(bob), 2 * n);
    }
}
