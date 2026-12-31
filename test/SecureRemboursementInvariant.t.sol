// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {CarnetPoints} from "../src/Atelier.sol";
import {SecureRemboursement} from "../src/SecureRemboursement.sol";

contract RemboursementHandler is Test {
    SecureRemboursement private immutable atelier;
    CarnetPoints private immutable carnet;
    address private immutable responsable;
    address[3] public membres;
    address public titulaireAttendu;
    bool private enPanne;

    // Le modèle compte les changements de place sans lire les soldes du contrat.
    mapping(address => uint256) public dusCumules;
    mapping(address => uint256) public dejaRecuperes;

    error CarnetIndisponible();

    constructor(SecureRemboursement cible, address admin) {
        atelier = cible;
        carnet = cible.carnet();
        responsable = admin;
        membres = [makeAddr("alice"), makeAddr("bob"), makeAddr("ines")];
    }

    function attribuer(uint256 choix) external {
        uint256 i = choix % membres.length;
        if (membres[i] == titulaireAttendu) i = (i + 1) % membres.length;

        vm.prank(responsable);
        atelier.attribuer(membres[i]);

        if (titulaireAttendu != address(0)) dusCumules[titulaireAttendu]++;
        titulaireAttendu = membres[i];
    }

    function changerDisponibilite() external {
        enPanne = !enPanne;
        if (enPanne) {
            vm.mockCallRevert(
                address(carnet),
                abi.encodeWithSelector(CarnetPoints.crediter.selector),
                abi.encodeWithSelector(CarnetIndisponible.selector)
            );
        } else {
            vm.clearMockedCalls();
        }
    }

    function recuperer(uint256 choix) external {
        address membre = membres[choix % membres.length];
        bool vide = dusCumules[membre] == dejaRecuperes[membre];

        if (vide) {
            vm.expectRevert(SecureRemboursement.AucunPoint.selector);
        } else if (enPanne) {
            vm.expectRevert(CarnetIndisponible.selector);
        }

        vm.prank(membre);
        atelier.recuperer();
        if (!vide && !enPanne) dejaRecuperes[membre] = dusCumules[membre];
    }
}

contract SecureRemboursementInvariantTest is Test {
    SecureRemboursement private atelier;
    RemboursementHandler private actions;

    function setUp() public {
        atelier = new SecureRemboursement();
        actions = new RemboursementHandler(atelier, address(this));
        targetContract(address(actions));
    }

    function invariant_AttributionEtPointsParMembre() public view {
        assertEq(atelier.titulaire(), actions.titulaireAttendu());
        for (uint256 i; i < 3; ++i) {
            address membre = actions.membres(i);
            uint256 inscrits = atelier.carnet().points(membre);
            assertEq(inscrits, actions.dejaRecuperes(membre));
            assertEq(inscrits + atelier.enAttente(membre), actions.dusCumules(membre));
        }
    }

    function test_CumulPendantPannePuisReprise() public {
        actions.attribuer(0);
        actions.changerDisponibilite();
        actions.attribuer(1);
        actions.recuperer(0);
        actions.attribuer(0);
        actions.attribuer(2);
        invariant_AttributionEtPointsParMembre();
        assertEq(atelier.enAttente(actions.membres(0)), 2);

        actions.changerDisponibilite();
        actions.recuperer(0);
        actions.recuperer(0);
        invariant_AttributionEtPointsParMembre();
        assertEq(atelier.carnet().points(actions.membres(0)), 2);
        assertEq(atelier.enAttente(actions.membres(1)), 1);
    }
}
