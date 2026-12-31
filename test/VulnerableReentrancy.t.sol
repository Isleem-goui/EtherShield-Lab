// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {VulnerableVault} from "../src/VulnerableVault.sol";
import {ReentrancyAttacker} from "../src/ReentrancyAttacker.sol";

contract VulnerableReentrancyTest is Test {
    VulnerableVault vault;
    ReentrancyAttacker attacker;

    address victim = makeAddr("victim");
    address hacker = makeAddr("hacker");

    function setUp() public {
        vault = new VulnerableVault();

        vm.prank(hacker);
        attacker = new ReentrancyAttacker(address(vault));

        hoax(victim, 5 ether);
        vault.deposit{value: 5 ether}();

        vm.deal(hacker, 1 ether);
    }

    function testReentrancyAttack() public {
        vm.prank(hacker);
        attacker.attack{value: 1 ether}();

        assertEq(address(vault).balance, 0);
        assertEq(address(attacker).balance, 6 ether);
    }

    function testVictimCannotWithdrawAfterAttack() public {
        vm.prank(hacker);
        attacker.attack{value: 1 ether}();

        assertEq(vault.balances(victim), 5 ether);

        vm.prank(victim);
        vm.expectRevert(bytes("Transfer failed"));
        vault.withdraw();
    }

    function testAttackerCollectsProfit() public {
        vm.startPrank(hacker);
        attacker.attack{value: 1 ether}();
        attacker.collect();
        vm.stopPrank();

        assertEq(hacker.balance, 6 ether);
    }
}
