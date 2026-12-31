# M6 · Identité et disponibilité dans EtherShield

**Périmètre du volet d’Islem Goui** · Fondamentaux Ethereum, contrôle de l’appelant et remboursements différés. Les résultats portent sur les contrats de la [révision 621b7f8](https://github.com/Isleem-goui/EtherShield-Lab/commit/621b7f83c97021d055302bac79e7fb0d216319aa), avec Solidity 0.8.28 et Foundry 1.8.6.

| Question étudiée | Observation initiale | Décision retenue |
|---|---|---|
| Qui peut modifier le numéro de séance ? | La version initiale accepte un appel indirect quand Alice a commencé la transaction. | Vérifier l’appelant immédiat. |
| La place peut-elle changer de titulaire pendant une panne du carnet ? | Le remboursement immédiat annule aussi l’attribution. | Séparer le changement de titulaire de la récupération des points. |

Les deux exercices portent sur des données fictives. Le premier concerne l’intégrité du tableau et le second la disponibilité des réservations. Le [guide des fondamentaux](01-fondamentaux-ethereum.md) présente séparément le stockage, les événements, les transactions, le gas, les dépôts et les signatures.

## V-03 · Autorisation d’un changement de séance

**Sévérité locale faible.** Une modification injustifiée change un numéro affiché. Le contrat ne contient ni fonds ni mécanisme de transfert de propriété.

Lors de l’appel direct sur Anvil, Alice est à la fois à l’origine de la transaction et l’appelante immédiate. Les deux versions enregistrent la séance 1. Cette vérification seule ne permet pas de départager les contrats.

Dans [la comparaison Forge](../test/TxOrigin.t.sol), le relais simulé devient l’appelant immédiat. La version qui compare `tx.origin` au responsable accepte le passage de 1 à 2. [La correction](../src/SecureTxOrigin.sol) compare `msg.sender` au responsable et renvoie `AccesRefuse()`. Le tableau reste à 1.

**Limite.** La règle choisie exclut également les relais légitimes. Le responsable est le déployeur. Un déploiement indirect demanderait de préciser cette règle.

## V-04 · Dépendance du système de réservation

**Sévérité locale moyenne sous hypothèse de panne.** Après la première attribution, une indisponibilité du carnet empêche tout remplacement dans la version initiale. Le test simule ce défaut de service. Il ne démontre pas qu’un usager peut mettre le carnet en panne.

Le remboursement immédiat et la modification du titulaire partagent la même transaction. Un échec du premier annule la seconde. [La correction](../src/SecureRemboursement.sol) comptabilise localement le point dû à Alice. Seule sa demande de récupération dépend ensuite du carnet.

| État observé avec Forge | Titulaire corrigé | Points d’Alice en attente | Points inscrits pour Alice |
|---|---|---:|---:|
| Bob prend la place pendant la panne | Bob | 1 | 0 |
| Alice tente de récupérer son point | Bob | 1 | 0 |
| Inès prend la place puis le carnet revient et Alice récupère son point | Inès | 0 | 1 |

Une seconde récupération échoue avec `AucunPoint()`. Le point dû à Bob reste disponible. [Tests de panne et de reprise](../test/Remboursement.t.sol).

**Limite.** Les changements de place restent possibles pendant une panne prolongée, mais les membres doivent attendre le retour du carnet pour récupérer leurs points.

## Ce que montrent les outils

L’[audit Slither](audit-tx-origin-remboursements.md) classe l’emploi de `tx.origin` avec un impact et une confiance moyens. La gravité locale tient compte du faible enjeu du tableau. L’observation sur la méthode abstraite d’Atelier est informative. La dépendance au carnet est mise en évidence par le test de panne, sans alerte Slither correspondante.

Les deux campagnes d’invariants comparent le contrat à un modèle mis à jour après chaque action. Chacune comporte 128 séquences de 100 appels, avec zéro échec inattendu du gestionnaire de test.

| Invariant | Propriété vérifiée |
|---|---|
| [Numéro de séance](../test/SecureTxOriginInvariant.t.sol) | Le responsable reste identique et le tableau conserve le dernier numéro autorisé malgré les refus. |
| [Comptabilité par membre](../test/SecureRemboursementInvariant.t.sol) | Pour chaque membre, les points inscrits et les points en attente correspondent aux compensations dues. Le titulaire reste celui prévu par le modèle. |

Les séquences finies donnent des preuves de test, sans garantie exhaustive. Les refus attendus sont contrôlés explicitement.

## Refaire les mesures

Depuis un clone avec sous-modules initialisés, à la racine du dépôt, exécuter les commandes suivantes. Le premier build prépare le compilateur s’il manque.

```powershell
forge build
forge test --offline --fuzz-seed 12345 -vv
python script/demo_islem.py
```

| Suites | Tests réussis |
|---|---:|
| Fondamentaux | 18 |
| Identité et remboursements | 15 |
| Deux invariants et deux tests de régression associés | 4 |
| Autres suites du groupe sur cette révision | 29 |
| **Ensemble du dépôt** | **66 sur 66** |

Aucun échec ni test ignoré sur les 13 suites. Le [déroulé de soutenance](soutenance-islem.md) indique quelles valeurs observer. Les chiffres de cette section incluent les autres travaux déjà intégrés au dépôt.
