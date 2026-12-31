// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

import {Script, console2} from "forge-std/Script.sol";
import {Identite} from "../src/basics/Identite.sol";
import {Stockage} from "../src/basics/Stockage.sol";
import {Payable} from "../src/basics/Payable.sol";
import {Signatures} from "../src/basics/Signatures.sol";

contract DeployBasics is Script {
    function run() external {
        require(block.chainid == 31337, "Reseau local uniquement");

        vm.startBroadcast();

        Identite identite = new Identite();
        Stockage stockage = new Stockage();
        Payable caisse = new Payable();
        Signatures signatures = new Signatures();

        vm.stopBroadcast();

        console2.log("Identite", address(identite));
        console2.log("Stockage", address(stockage));
        console2.log("Payable", address(caisse));
        console2.log("Signatures", address(signatures));
    }
}
