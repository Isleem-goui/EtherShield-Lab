# M2 · Qui peut changer le numéro de séance ?

Le responsable d’un atelier doit pouvoir changer le numéro affiché. Si un autre contrat appelle le tableau, le tableau doit refuser la modification, même si le responsable a lancé la transaction. Cet exemple ne reçoit aucun fonds.

## Comparaison des contrats

Les deux versions enregistrent le déployeur comme responsable et commencent à la séance 0.

- [Version initiale](../src/VulnerableTxOrigin.sol) — Le contrôle compare le responsable à `tx.origin`. Cette valeur reste la même au fil des appels d’une transaction.
- [Version corrigée](../src/SecureTxOrigin.sol) — Le contrôle compare le responsable à `msg.sender`, l’appelant immédiat du tableau. En cas de refus, `AccesRefuse()` interrompt la modification.

## Résultat observé

Le [test de comparaison](../test/TxOrigin.t.sol) fixe d’abord les deux tableaux à 1. Forge simule ensuite un appel dont le relais est l’appelant immédiat et Alice l’origine. Les deux tableaux reçoivent la même demande.

| Appelant immédiat | Origine | Demande | Version initiale | Version corrigée |
|---|---|---|---|---|
| Alice | Alice | Passer à 1 | 1 | 1 |
| Relais simulé | Alice | Passer à 2 | 2 | Refus, reste à 1 |

Un test distinct vérifie que Bob agissant seul est refusé par les deux versions. Tester uniquement Alice et Bob en appel direct aurait donc laissé passer le défaut.

**Impact dans le laboratoire** — La valeur affichée peut changer sans appel direct du responsable. La portée est limitée à l’intégrité d’un numéro fictif. Aucun transfert d’ETH ni changement de propriétaire n’est possible dans cet exemple.

**Limite** — La règle choisie exclut les relais, même légitimes. Le déployeur devient responsable. Avec une fabrique de contrats, cette fabrique serait le responsable. Le cas testé utilise un déploiement direct.

## Reproduire les tests

Depuis la racine du projet, avec les dépendances installées et Solidity 0.8.28 disponible localement, exécuter dans PowerShell les commandes suivantes.

```powershell
forge test --offline --match-contract "^TxOriginTest$" -vv
forge test --offline --match-test test_ComparaisonAppelIndirect -vvvv
```

Les six tests ont réussi, dont deux tests de fuzzing de 256 essais chacun. Ils vérifient séparément que le responsable est accepté quelle que soit l’origine simulée et qu’un autre appelant ne modifie pas l’état. Les tests Forge utilisent leurs propres instances.

## Vérifier le déploiement local

Dans un premier terminal, lancer Anvil si le nœud de laboratoire n’est pas déjà actif.

```powershell
anvil --host 127.0.0.1 --chain-id 31337
```

Dans un deuxième terminal à la racine du dépôt, utiliser uniquement le compte fictif du nœud local. Le [script](../script/DeployTxOrigin.s.sol) crée deux contrats et affiche leurs adresses.

```powershell
$rpc = "http://127.0.0.1:8545"
if ((cast chain-id --rpc-url $rpc) -ne '31337') { throw 'Vérifier Anvil' }
$deployer = (cast rpc --rpc-url $rpc eth_accounts | ConvertFrom-Json)[0]
forge script script/DeployTxOrigin.s.sol:DeployTxOrigin --rpc-url $rpc --sender $deployer --unlocked --broadcast --offline
if ($LASTEXITCODE -ne 0) { throw 'Déploiement interrompu' }
$journal = Get-Content -Raw broadcast/DeployTxOrigin.s.sol/31337/run-latest.json | ConvertFrom-Json
foreach ($tx in $journal.transactions) {
    $responsable = cast call $tx.contractAddress "responsable()(address)" --rpc-url $rpc
    if ($responsable -ne $deployer) { throw 'Responsable inattendu' }
    Write-Output "$($tx.contractName) — responsable vérifié"
}
```

Le contrôle sur Anvil a confirmé que les deux adresses de contrat sont distinctes et que le même compte de test est responsable des deux tableaux.
