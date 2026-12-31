// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {SecureVault} from "../src/SecureVault.sol";
import {ReentrancyAttacker} from "../src/ReentrancyAttacker.sol";

contract ReentrantProbe {
    SecureVault vault;
    uint256 public balanceSeen = type(uint256).max;
    bytes4 public reentryError;

    constructor(SecureVault _vault) {
        vault = _vault;
    }

    function run() external payable {
        vault.deposit{value: msg.value}();
        vault.withdraw();
    }

    receive() external payable {
        balanceSeen = vault.balances(address(this));
        try vault.withdraw() {}
        catch (bytes memory err) {
            reentryError = bytes4(err);
        }
    }
}

contract RefusesEther {
    function deposit(SecureVault vault) external payable {
        vault.deposit{value: msg.value}();
    }

    function withdraw(SecureVault vault) external {
        vault.withdraw();
    }
}

contract SecureReentrancyTest is Test {
    SecureVault vault;
    address victim = makeAddr("victim");
    address hacker = makeAddr("hacker");

    function setUp() public {
        vault = new SecureVault();

        hoax(victim, 5 ether);
        vault.deposit{value: 5 ether}();
    }

    function testReentrancyBlocked() public {
        vm.startPrank(hacker);
        vm.deal(hacker, 1 ether);
        ReentrancyAttacker attacker = new ReentrancyAttacker(address(vault));

        vm.expectRevert(bytes("Transfer failed"));
        attacker.attack{value: 1 ether}();
        vm.stopPrank();

        assertEq(address(vault).balance, 5 ether);
        assertEq(vault.balances(victim), 5 ether);
        assertEq(hacker.balance, 1 ether);
    }

    function testBalanceIsClearedBeforeTransfer() public {
        ReentrantProbe probe = new ReentrantProbe(vault);
        probe.run{value: 1 ether}();

        assertEq(probe.balanceSeen(), 0);
    }

    function testReentrantCallIsRejectedByGuard() public {
        ReentrantProbe probe = new ReentrantProbe(vault);
        probe.run{value: 1 ether}();

        assertEq(probe.reentryError(), ReentrancyGuard.ReentrancyGuardReentrantCall.selector);
        assertEq(address(probe).balance, 1 ether);
        assertEq(address(vault).balance, 5 ether);
    }

    function testNormalWithdrawal() public {
        vm.prank(victim);
        vault.withdraw();

        assertEq(victim.balance, 5 ether);
        assertEq(vault.balances(victim), 0);
    }

    function testDoubleWithdrawalRejected() public {
        vm.startPrank(victim);
        vault.withdraw();

        vm.expectRevert(bytes("No balance"));
        vault.withdraw();
        vm.stopPrank();
    }

    function testRefusedPaymentKeepsBalance() public {
        RefusesEther user = new RefusesEther();
        user.deposit{value: 1 ether}(vault);

        vm.expectRevert(bytes("Transfer failed"));
        user.withdraw(vault);

        assertEq(vault.balances(address(user)), 1 ether);
    }

    function testFuzz_DepositAndWithdraw(uint96 amount) public {
        vm.assume(amount > 0);
        address user = makeAddr("user");

        hoax(user, amount);
        vault.deposit{value: amount}();
        assertEq(vault.balances(user), amount);

        vm.prank(user);
        vault.withdraw();
        assertEq(vault.balances(user), 0);
        assertEq(user.balance, amount);
    }
}
