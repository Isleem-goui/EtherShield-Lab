// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

import {Script, console2} from "forge-std/Script.sol";
import {VulnerableRemboursement} from "../src/VulnerableRemboursement.sol";
import {SecureRemboursement} from "../src/SecureRemboursement.sol";

contract DeployRemboursement is Script {
    function run() external {
        require(block.chainid == 31337, "Reseau local uniquement");
        vm.startBroadcast();
        VulnerableRemboursement initial = new VulnerableRemboursement();
        SecureRemboursement corrige = new SecureRemboursement();
        vm.stopBroadcast();

        console2.log("VulnerableRemboursement", address(initial));
        console2.log("SecureRemboursement", address(corrige));
        console2.log("Carnet initial", address(initial.carnet()));
        console2.log("Carnet corrige", address(corrige.carnet()));
    }
}
