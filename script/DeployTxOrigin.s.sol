// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

import {Script, console2} from "forge-std/Script.sol";
import {VulnerableTxOrigin} from "../src/VulnerableTxOrigin.sol";
import {SecureTxOrigin} from "../src/SecureTxOrigin.sol";

contract DeployTxOrigin is Script {
    function run() external {
        require(block.chainid == 31337, "Reseau local uniquement");

        vm.startBroadcast();
        VulnerableTxOrigin initial = new VulnerableTxOrigin();
        SecureTxOrigin corrige = new SecureTxOrigin();
        vm.stopBroadcast();

        console2.log("VulnerableTxOrigin", address(initial));
        console2.log("SecureTxOrigin", address(corrige));
        console2.log("Responsable", corrige.responsable());
    }
}
