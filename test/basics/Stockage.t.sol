// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {Stockage} from "../../src/basics/Stockage.sol";

contract StockageTest is Test {
    Stockage stockage;

    function setUp() public {
        stockage = new Stockage();
    }

    function test_ValeurInitiale() public view {
        assertEq(stockage.valeur(), 0);
    }

    function test_MiseAJour() public {
        stockage.modifierValeur(10);
        assertEq(stockage.valeur(), 10);

        stockage.modifierValeur(25);
        assertEq(stockage.valeur(), 25);
    }

    function test_Evenement() public {
        address alice = makeAddr("alice");
        stockage.modifierValeur(10);

        vm.expectEmit(true, false, false, true, address(stockage));
        emit Stockage.ValeurModifiee(alice, 10, 25);

        vm.prank(alice);
        stockage.modifierValeur(25);
    }
}
