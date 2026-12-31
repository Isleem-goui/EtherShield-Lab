// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";

contract Signatures {
    // Le message signé est le hash du texte, soit 32 octets.
    function empreinte(string calldata texte) public pure returns (bytes32) {
        return MessageHashUtils.toEthSignedMessageHash(keccak256(bytes(texte)));
    }

    function verifier(address signataire, string calldata texte, bytes calldata signature)
        external
        pure
        returns (bool)
    {
        (address auteur, ECDSA.RecoverError erreur,) = ECDSA.tryRecover(empreinte(texte), signature);
        return erreur == ECDSA.RecoverError.NoError && auteur == signataire;
    }
}
