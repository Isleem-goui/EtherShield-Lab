# M2 · Déni de service lors d’un remboursement

**Règle à vérifier.** La dernière place d’un atelier passe d’Alice à Bob. Alice a droit à un point de compensation. Une panne du carnet de points doit laisser Bob prendre sa place sans faire perdre à Alice son crédit.

Le [modèle commun](../src/Atelier.sol) utilise des points fictifs sans valeur monétaire. Seul le responsable change le titulaire. Chaque atelier crée son propre carnet, qui accepte uniquement les écritures de cet atelier.

## Cause et impact

La [version initiale](../src/VulnerableRemboursement.sol) appelle le carnet dans la transaction d’attribution. Si le carnet refuse l’écriture, le revert annule toute la transaction, y compris la modification du titulaire. Un seul service indisponible bloque donc tous les changements après la première attribution.

**Sévérité proposée dans le laboratoire — moyenne.** La fonctionnalité principale peut rester indisponible pendant toute la panne, mais les opérations annulées conservent leur état initial et aucun fonds réel ne circule.

## Correction et preuve

La [version corrigée](../src/SecureRemboursement.sol) applique le principe du retrait différé (*Pull Payment*) à des points. L’attribution augmente uniquement le compteur local de l’ancien titulaire. Chaque membre appelle ensuite `recuperer()` pour son propre solde. Le contrat remet ce solde à zéro avant l’appel au carnet. Si l’appel échoue, le revert restaure le crédit.

| Étape | Remboursement immédiat | Retrait différé |
|---|---|---|
| Alice réserve la place | Alice titulaire | Alice titulaire |
| Le carnet est indisponible et Bob arrive | Attribution annulée, Alice reste titulaire | Bob devient titulaire, un point dû à Alice |
| Alice demande son point pendant la panne | Aucun crédit créé | Échec limité au retrait, point conservé |
| Inès arrive pendant la panne | Le changement reste dépendant du carnet | Inès devient titulaire, un point dû à Bob |
| Le carnet revient | Le responsable doit refaire l’attribution annulée | Alice récupère un point, le crédit de Bob reste disponible |

**Limite.** La correction préserve les réservations. Une panne permanente du carnet laisse les points en attente. Le membre doit également demander leur récupération. Le modèle ne traite ni les paiements en ETH ni la gestion complète des réservations.

## Démonstration de la panne avec Forge

Depuis la racine du projet, après installation de Foundry, des sous-modules et de Solidity 0.8.28, lancer les [tests](../test/Remboursement.t.sol).

```powershell
forge test --offline --match-contract RemboursementTest -vv
forge test --offline --match-test test_PanneAvantEtApres -vvvv
forge test --offline --match-test test_RepriseSansPerteNiDoubleCredit -vvvv
```

Forge simule une indisponibilité du carnet local avec `vm.mockCallRevert`. La première trace montre l’annulation attendue dans la version initiale et la réussite dans la version corrigée. La seconde vérifie la reprise et le refus d’un deuxième retrait. Les neuf tests ont réussi, dont 256 essais de conservation des points sur des séries de changements de titulaire.

## Parcours normal sur Anvil

La panne simulée par Forge reste limitée aux tests. Sur Anvil, on vérifie séparément les deux [déploiements](../script/DeployRemboursement.s.sol) et le retrait différé avec un carnet disponible.

Dans un premier terminal, si le nœud local de l’équipe ne tourne pas déjà, lancer Anvil.

```powershell
anvil --host 127.0.0.1 --chain-id 31337
```

Dans un deuxième terminal PowerShell à la racine du projet, utiliser les comptes fictifs fournis par Anvil.

```powershell
$rpc = "http://127.0.0.1:8545"
if ((cast chain-id --rpc-url $rpc) -ne "31337") { throw "Vérifier Anvil" }
$comptes = cast rpc --rpc-url $rpc eth_accounts | ConvertFrom-Json
$responsable = $comptes[0]
$alice = $comptes[1]
$bob = $comptes[2]
forge script script/DeployRemboursement.s.sol:DeployRemboursement --rpc-url $rpc --sender $responsable --unlocked --broadcast --offline
if ($LASTEXITCODE -ne 0) { throw "Déploiement interrompu" }
$journal = Get-Content -Raw broadcast/DeployRemboursement.s.sol/31337/run-latest.json | ConvertFrom-Json
$atelier = ($journal.transactions | Where-Object contractName -eq 'SecureRemboursement').contractAddress
$carnet = cast call $atelier "carnet()(address)" --rpc-url $rpc
cast send $atelier "attribuer(address)" $alice --from $responsable --unlocked --rpc-url $rpc
cast send $atelier "attribuer(address)" $bob --from $responsable --unlocked --rpc-url $rpc
cast call $atelier "enAttente(address)(uint256)" $alice --rpc-url $rpc
cast send $atelier "recuperer()" --from $alice --unlocked --rpc-url $rpc
cast call $atelier "enAttente(address)(uint256)" $alice --rpc-url $rpc
cast call $carnet "points(address)(uint256)" $alice --rpc-url $rpc
```

Les trois lectures numériques attendues sont **1, 0, 1**. Alice possède d’abord un point en attente, puis zéro après le retrait et enfin un point inscrit au carnet.
