// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {SecureVault} from "../src/SecureVault.sol";
import {VulnerableVault} from "../src/VulnerableVault.sol";

interface IVault {
    function deposit() external payable;
    function withdraw() external;
    function balances(address user) external view returns (uint256);
}

contract ReentrantUser {
    IVault private immutable vault;

    constructor(IVault _vault) {
        vault = _vault;
    }

    function deposit() external payable {
        vault.deposit{value: msg.value}();
    }

    function withdraw() external {
        vault.withdraw();
    }

    receive() external payable {
        try vault.withdraw() {} catch {}
    }
}

contract VaultHandler is Test {
    IVault public immutable vault;
    ReentrantUser public immutable attacker;
    address[3] public users;

    constructor(IVault _vault) {
        vault = _vault;
        attacker = new ReentrantUser(_vault);
        users = [makeAddr("alice"), makeAddr("bob"), makeAddr("carol")];
    }

    function deposit(uint256 userSeed, uint256 amount) external {
        amount = bound(amount, 1, 10 ether);
        hoax(users[userSeed % users.length], amount);
        vault.deposit{value: amount}();
    }

    function withdraw(uint256 userSeed) external {
        address user = users[userSeed % users.length];
        if (vault.balances(user) == 0) return;

        vm.prank(user);
        vault.withdraw();
    }

    function attackerDeposit(uint256 amount) external {
        amount = bound(amount, 1, 10 ether);
        vm.deal(address(this), amount);
        attacker.deposit{value: amount}();
    }

    function attackerWithdraw() external {
        if (vault.balances(address(attacker)) == 0) return;
        attacker.withdraw();
    }

    function totalOwed() external view returns (uint256 total) {
        total = vault.balances(address(attacker));
        for (uint256 i = 0; i < users.length; i++) {
            total += vault.balances(users[i]);
        }
    }
}

contract SecureVaultInvariantTest is Test {
    SecureVault public vault;
    VaultHandler public handler;

    function setUp() public {
        vault = new SecureVault();
        handler = new VaultHandler(IVault(address(vault)));

        targetContract(address(handler));
    }

    function invariant_VaultIsSolvent() public view {
        assertEq(address(vault).balance, handler.totalOwed());
    }

    function testSolvencyBreaksOnVulnerableVault() public {
        VulnerableVault vulnerable = new VulnerableVault();
        VaultHandler campaign = new VaultHandler(IVault(address(vulnerable)));

        campaign.deposit(0, 5 ether);
        campaign.attackerDeposit(1 ether);
        assertEq(address(vulnerable).balance, campaign.totalOwed());

        campaign.attackerWithdraw();
        assertLt(address(vulnerable).balance, campaign.totalOwed());
    }
}
