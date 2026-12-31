// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Script, console} from "forge-std/Script.sol";
import {VulnerableVault} from "../src/VulnerableVault.sol";
import {SecureVault} from "../src/SecureVault.sol";
import {ReentrancyAttacker} from "../src/ReentrancyAttacker.sol";
import {VulnerableAccessControl} from "../src/VulnerableAccessControl.sol";
import {SecureAccessControl} from "../src/SecureAccessControl.sol";

contract DeployReentrancyAccessControl is Script {
    address constant DEPLOYER = 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266;
    address constant ATTACKER = 0x70997970C51812dc3A010C7d01b50e0d17dc79C8;

    function run() external {
        require(block.chainid == 31337, "Reseau local uniquement");

        vm.startBroadcast(DEPLOYER);
        VulnerableVault vulnerableVault = new VulnerableVault();
        SecureVault secureVault = new SecureVault();
        VulnerableAccessControl vulnerableAccess = new VulnerableAccessControl();
        SecureAccessControl secureAccess = new SecureAccessControl();
        vm.stopBroadcast();

        vm.startBroadcast(ATTACKER);
        ReentrancyAttacker attackerVulnerable = new ReentrancyAttacker(address(vulnerableVault));
        ReentrancyAttacker attackerSecure = new ReentrancyAttacker(address(secureVault));
        vm.stopBroadcast();

        console.log("VulnerableVault            ", address(vulnerableVault));
        console.log("SecureVault                ", address(secureVault));
        console.log("VulnerableAccessControl    ", address(vulnerableAccess));
        console.log("SecureAccessControl        ", address(secureAccess));
        console.log("Attaquant (vulnerable)     ", address(attackerVulnerable));
        console.log("Attaquant (corrige)        ", address(attackerSecure));
    }
}
