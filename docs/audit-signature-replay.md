# Audit : Signature Replay

Auteur : Setti Mahdi

## Périmètre

- `src/VulnerableSignatureReplay.sol`
- `src/SecureSignatureReplay.sol`
- Tests associés dans `test/`

Contrats de laboratoire, à utiliser uniquement sur une blockchain locale.

## Vulnérabilité principale

**Sévérité : élevée.** Le message signé ne contient que le destinataire et le montant. Une même signature peut donc être utilisée plusieurs fois et vider le contrat.

Défauts liés : pas d'expiration, signature acceptée par un autre contrat ayant le même signataire, signataire `address(0)` accepté, destinataire `address(0)` accepté.

## Preuves

`testSignatureReplay`, `testSignatureNeverExpires`, `testCrossContractReplay`, `testZeroSignerAcceptsForgedSignature`, `testZeroRecipientBurnsFunds`.

## Correction

- Signature structurée (inspirée d'EIP-712) avec `chainId` et adresse du contrat.
- Nonce incrémenté avant l'envoi d'ETH.
- Date limite (`deadline`).
- `ECDSA.recover` d'OpenZeppelin contre les signatures malformées ou malléables.
- Refus du signataire et du destinataire nuls.

## Validation

```bash
forge test --match-contract SignatureReplay -vv
```

Résultat attendu : 23 tests réussis (5 sur la version vulnérable, 18 sur la version corrigée).

## Analyse Slither

Résultats concernant ces deux contrats (rapport complet : `reports/slither-signature-replay.txt`).

| Détecteur | Contrat | Verdict |
|---|---|---|
| arbitrary-send-eth | Secure | Faux positif : destinataire et montant sont couverts par la signature |
| missing-zero-check (constructeur) | Vulnerable | Confirmé, corrigé dans la version Secure |
| missing-zero-check (destinataire) | Vulnerable | Confirmé, corrigé dans la version Secure |
| timestamp | Secure | Risque accepté : le délai de démonstration est d'une heure |
| low-level-calls | Secure | Accepté : le retour est vérifié et le nonce est modifié avant l'appel |

## Limites

- Un seul nonce séquentiel : les signatures doivent être utilisées dans l'ordre.
- Pas de fonction pour annuler une signature avant sa date limite.
- Signataires de type contrat (ERC-1271) non pris en charge.
- Le domaine ne contient ni `name` ni `version`.
