# Audit : Reentrancy et Access Control

| N° | Vulnérabilité | Contrat | Sévérité | État |
|---|---|---|---|---|
| V-01 | Reentrancy | `VulnerableVault` | Critique | Corrigée |
| V-02 | Contrôle d'accès absent | `VulnerableAccessControl` | Élevée | Corrigée |

La sévérité combine l'impact et la probabilité.

## V-01 : Reentrancy

**Sévérité : Critique.** N'importe qui peut attaquer, et tous les fonds sont touchés.

**Description.** Pendant qu'il reçoit son paiement, un contrat peut rappeler `withdraw()` et se faire payer plusieurs fois.

**Cause.** Dans [VulnerableVault](../src/VulnerableVault.sol), l'ETH part (ligne 19) avant la remise à zéro du solde (ligne 22). Pendant l'envoi, le coffre croit encore devoir l'argent.

**Impact.** L'attaquant dépose 1 ETH et repart avec 6. La victime perd ses 5 ETH, alors que son solde affiche toujours 5.

**Preuve.** `testReentrancyAttack`, `testVictimCannotWithdrawAfterAttack` et `testAttackerCollectsProfit`.

**Correctif.** [SecureVault](../src/SecureVault.sol) a deux protections :

- Checks-Effects-Interactions : le solde passe à zéro avant l'envoi ;
- `nonReentrant` d'OpenZeppelin : un deuxième appel est refusé pendant le premier.

**Validation.** Le même contrat d'attaque échoue et le coffre garde 5 ETH (`testReentrancyBlocked`). Chaque protection a son test : `testBalanceIsClearedBeforeTransfer` et `testReentrantCallIsRejectedByGuard`. L'invariant `invariant_VaultIsSolvent` vérifie sur 12 800 appels aléatoires que le coffre détient ce qu'il doit. La même propriété casse sur la version vulnérable (`testSolvencyBreaksOnVulnerableVault`).

**Limite.** Le verrou protège ce contrat seulement, pas un ensemble de contrats qui partagent un état.

## V-02 : Contrôle d'accès absent

**Sévérité : Élevée.** N'importe qui peut attaquer, mais ce contrat ne détient pas d'ETH.

**Description.** N'importe qui peut changer les frais et l'adresse de la trésorerie.

**Cause.** Dans [VulnerableAccessControl](../src/VulnerableAccessControl.sol), `setFee()` et `setTreasury()` ne vérifient pas `msg.sender`.

**Impact.** L'attaquant met les frais à 999 % et devient la trésorerie. Dans un vrai protocole, il recevrait les frais futurs.

**Preuve.** `testUnauthorizedCanChangeFee`, `testUnauthorizedCanChangeTreasury` et `testFuzz_AnyoneCanChangeParameters`.

**Correctif.** [SecureAccessControl](../src/SecureAccessControl.sol) utilise les rôles d'OpenZeppelin, un par paramètre : `FEE_MANAGER_ROLE` et `TREASURY_MANAGER_ROLE`. Les frais sont limités à 100 % et l'adresse nulle est refusée.

**Validation.** Sans le rôle, l'appel échoue avec `AccessControlUnauthorizedAccount` (`testUnauthorizedCannotChangeFee`, `testUnauthorizedCannotChangeTreasury`). Un gestionnaire ne peut pas modifier l'autre paramètre, ni donner des rôles, et un rôle retiré ne sert plus.

**Limite.** Le déployeur reçoit tous les rôles au départ. En production, il faudrait les donner à des comptes différents.

## Analyse Slither

Slither 0.11.6 signale 8 constats. La sortie complète est dans [reports/slither-reentrancy-access-control.txt](../reports/slither-reentrancy-access-control.txt).

| Détecteur | Emplacement | Verdict | Raison |
|---|---|---|---|
| reentrancy-eth | `VulnerableVault.withdraw` | Confirmé | V-01 |
| reentrancy-events | `VulnerableVault.withdraw` | Confirmé | Conséquence de V-01 |
| missing-zero-check | `VulnerableAccessControl.setTreasury` | Confirmé | Adresse nulle acceptée, refusée dans la version corrigée |
| low-level-calls (3) | Envois d'ETH avec `call` | Faux positif | Le résultat de `call` est vérifié à chaque fois |
| missing-inheritance (2) | `VulnerableVault`, `SecureVault` | Accepté | `IVault` sert seulement au contrat d'attaque |

Slither ne signale pas V-02 : il ne sait pas qui devrait avoir le droit d'appeler `setFee()`. Seuls la lecture du code et les tests la montrent.
