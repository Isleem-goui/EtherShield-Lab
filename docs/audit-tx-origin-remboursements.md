# M4 · Audit de l’identité de l’appelant et des remboursements

**Périmètre** · Cinq fichiers Solidity du laboratoire, révision [316e61d](https://github.com/Isleem-goui/EtherShield-Lab/commit/316e61d5f22e0fb908ab760b19813e733f42b3f7). Les essais portent sur un numéro de séance et des points fictifs.

| Cas | Résultat de Slither | Preuve par les tests | Sévérité dans ce laboratoire |
|---|---|---|---|
| V-03 · Identité de l’appelant | Une alerte confirmée dans la version initiale, aucune dans la correction | Le numéro passe à 2 dans la première version et reste à 1 dans la seconde | Faible, seule la valeur affichée change |
| V-04 · Disponibilité des réservations | Aucune alerte de disponibilité sur les deux versions | Pendant la panne simulée, seule la version corrigée accepte le changement de titulaire | Moyenne si le carnet devient indisponible, car tous les changements de place sont alors bloqués dans la première version |

## V-03 · Qui a le droit de changer la séance ?

Le [contrôle initial](../src/VulnerableTxOrigin.sol#L13) vérifie qui a commencé la transaction. Or, la règle de l’atelier réserve la modification à un appel direct du responsable. Si un intermédiaire intervient, l’origine reste Alice alors que l’appelant immédiat change.

Slither relève `tx-origin` avec un impact **Medium** et une confiance **Medium**. La sévérité locale est plus faible car le tableau ne gère ni fonds ni droits de propriété. Voir le [relevé des deux analyses](../reports/slither-tx-origin.txt).

**Validation.** Dans [test_ComparaisonAppelIndirect](../test/TxOrigin.t.sol#L50), les deux séances commencent à 1. Forge simule le même appel indirect sur les deux contrats. La [correction](../src/SecureTxOrigin.sol#L11) vérifie `msg.sender`, renvoie `AccesRefuse()` et conserve la valeur 1. L’appel direct d’Alice fonctionne toujours. Les six tests passent.

**Limite.** Un relais autorisé par l’utilisateur reste exclu. Cette règle convient au tableau de l’exercice. Une délégation explicite demanderait une autre politique. [Démonstration du module](tx-origin.md).

## V-04 · Que devient la place si le carnet ne répond plus ?

Dans [Atelier.attribuer](../src/Atelier.sol#L28-L35), le changement de titulaire et le remboursement appartiennent à la même transaction. La [version initiale](../src/VulnerableRemboursement.sol#L9) appelle immédiatement le carnet. Si cette écriture échoue, toute la transaction est annulée.

**Portée de la preuve.** Le test injecte une panne avec `vm.mockCallRevert`. Le carnet fourni est créé par l’atelier et n’expose aucune commande de mise en panne. Le test établit une dépendance à sa disponibilité. Il ne démontre pas qu’un utilisateur peut provoquer cette panne sur le contrat déployé. Les [analyses Slither](../reports/slither-remboursements.txt) ne signalent pas ce scénario.

**Validation.** La [version corrigée](../src/SecureRemboursement.sol#L14-L26) inscrit d’abord un point en attente. Le membre le récupère dans une transaction séparée. Les [tests de remboursement](../test/Remboursement.t.sol) couvrent la panne et la reprise.

| Test | Observation |
|---|---|
| `test_PanneAvantEtApres` | La première version conserve Alice comme titulaire après `CarnetIndisponible()`. La seconde attribue la place à Bob et conserve un point pour Alice. |
| `test_RepriseSansPerteNiDoubleCredit` | La demande échouée laisse un point en attente. Inès obtient la place. Après reprise, Alice récupère son point une seule fois et le crédit de Bob reste disponible. |
| `testFuzz_ConservationDesPoints` | Sur 256 essais, la somme des points récupérés et en attente correspond au nombre de changements simulés. |

**Limite.** Une panne durable retarde toujours la récupération des points. Les réservations peuvent continuer. Les neuf tests passent. [Démonstration du module](remboursements.md).

## Tri des résultats

Les cinq analyses individuelles ont produit deux observations. Les deux versions de remboursement importent également le même fichier de base.

- **Une alerte confirmée** sur `tx.origin`, absente de la version corrigée.
- **Une observation informative** (`unimplemented-functions`, confiance élevée) sur [Atelier analysé isolément](../src/Atelier.sol#L38). La méthode abstraite est volontairement laissée aux deux classes dérivées. Les deux la définissent. Aucune correction requise.
- **Aucun faux positif de sécurité identifié.** L’observation sur la classe abstraite décrit bien le code. La panne simulée est un résultat des tests de comportement, à comptabiliser séparément des alertes Slither.

## Reproduire la vérification

Les essais utilisent Slither 0.11.6, solc 0.8.28, Forge 1.8.6. Depuis la racine du projet, utiliser PowerShell avec les exécutables `slither` et `solc` de ces versions disponibles dans le PATH. Le fichier [slither.config.json](../slither.config.json) exclut les conventions de nommage et les répertoires des bibliothèques, tests et scripts. Avec `fail_on` réglé sur `none`, il faut lire les résultats même si le processus se termine normalement.

```powershell
slither --version
solc --version
$contrats = 'VulnerableTxOrigin','SecureTxOrigin','Atelier','VulnerableRemboursement','SecureRemboursement'
foreach ($nom in $contrats) {
    slither "src/$nom.sol" --compile-force-framework solc --solc-args "--optimize --optimize-runs 200"
}
forge test --offline --match-contract '^(TxOriginTest|RemboursementTest)$' -vv
forge test --offline --match-test 'test_(ComparaisonAppelIndirect|PanneAvantEtApres|RepriseSansPerteNiDoubleCredit)' -vvvv
```

**Résultat Forge** · 15 tests réussis, aucun échec, aucun test ignoré. Les trois tests de fuzzing ont chacun exécuté 256 essais. Les tests utilisent les instances locales de Forge sans nœud externe.
