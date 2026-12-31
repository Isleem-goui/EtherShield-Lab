// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {Signatures} from "../../src/basics/Signatures.sol";

contract SignaturesTest is Test {
    Signatures signatures;
    address alice;
    uint256 cleAlice;

    function setUp() public {
        signatures = new Signatures();
        (alice, cleAlice) = makeAddrAndKey("alice");
    }

    function signer(string memory texte) internal view returns (bytes memory) {
        // Reproduire côté signataire le préfixe EIP-191 pour 32 octets.
        bytes32 digest = keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", keccak256(bytes(texte))));
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(cleAlice, digest);
        return abi.encodePacked(r, s, v);
    }

    function test_SignatureValide() public view {
        bytes memory signature = signer("EtherShield");
        assertTrue(signatures.verifier(alice, "EtherShield", signature));
    }

    function test_MessageModifie() public view {
        bytes memory signature = signer("EtherShield");
        assertFalse(signatures.verifier(alice, "EtherShield!", signature));
    }

    function test_AutreSignataire() public {
        address bob = makeAddr("bob");
        bytes memory signature = signer("EtherShield");
        assertFalse(signatures.verifier(bob, "EtherShield", signature));
    }

    function test_SignatureIncomplete() public view {
        assertFalse(signatures.verifier(alice, "EtherShield", hex"1234"));
    }

    function test_AdresseNulleEtSignatureVide() public view {
        assertFalse(signatures.verifier(address(0), "EtherShield", hex""));
    }

    function testFuzz_SignatureValide(string memory texte) public view {
        bytes memory signature = signer(texte);
        assertTrue(signatures.verifier(alice, texte, signature));
    }
}
