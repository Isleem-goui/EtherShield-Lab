# M1 · Fondamentaux Ethereum

Ce laboratoire utilise quatre contrats sur Anvil. La même adresse sert à écrire une valeur, à déposer des ETH fictifs et à lire les résultats. Le dernier exemple vérifie une signature sans transférer de fonds.

## Ce que vérifient les tests

| Contrat | Observation | Tests |
|---|---|---:|
| [Identite](../src/basics/Identite.sol) | En appel direct, les deux adresses sont identiques. Avec un intermédiaire, seul l’appelant immédiat change. | [2](../test/basics/Identite.t.sol) |
| [Stockage](../src/basics/Stockage.sol) | La valeur initiale est zéro. Chaque modification conserve la nouvelle valeur et journalise l’auteur et les deux valeurs. | [3](../test/basics/Stockage.t.sol) |
| [Payable](../src/basics/Payable.sol) | Chaque compte dispose de son propre crédit. Le test de transfert refusé vérifie que le crédit est conservé. | [7](../test/basics/Payable.t.sol) |
| [Signatures](../src/basics/Signatures.sol) | Une signature valide correspond à un texte et à une adresse. Un changement de texte ou de signataire fait échouer la vérification. | [6](../test/basics/Signatures.t.sol) |

Depuis la racine du dépôt avec les sous-modules installés, Foundry et Solidity 0.8.28, exécuter les commandes suivantes. Les tests Forge fonctionnent sans nœud Anvil.

```powershell
forge build
forge test --match-path "test/basics/*.t.sol" -vv
forge test --match-path "test/basics/*.t.sol" --gas-report
```

La vérification du module a donné **18 tests réussis sur 18**. Les deux tests de fuzzing ont effectué 256 essais chacun, sur le montant du retrait total et sur le texte signé.

## Démonstration sur Anvil

### 1. Démarrer le réseau local

Dans un premier terminal, démarrer une instance de test et la laisser ouverte. Si une instance de l’équipe fonctionne déjà sur ce port, la conserver. Utiliser uniquement les comptes fictifs d’Anvil.

```powershell
anvil --host 127.0.0.1 --chain-id 31337
```

### 2. Déployer et retrouver les quatre contrats

Dans un deuxième terminal PowerShell à la racine du projet, lancer le [script de déploiement](../script/DeployBasics.s.sol). Garder ce terminal pour les étapes suivantes. Après un redémarrage du nœud sans sauvegarde, refaire le déploiement et relire les adresses.

```powershell
$rpc="http://127.0.0.1:8545"
if ((cast chain-id --rpc-url $rpc) -ne '31337') { throw "Vérifier Anvil" }
$comptes=cast rpc --rpc-url $rpc eth_accounts | ConvertFrom-Json
$deployer=$comptes[0]
$alice=$comptes[1]
forge script script/DeployBasics.s.sol:DeployBasics --rpc-url $rpc --sender $deployer --unlocked --broadcast
if ($LASTEXITCODE -ne 0) { throw "Déploiement interrompu" }
$journal = Get-Content -Raw broadcast/DeployBasics.s.sol/31337/run-latest.json | ConvertFrom-Json
$adresses = @{}
foreach ($tx in $journal.transactions) {
    $adresses[$tx.contractName] = $tx.contractAddress
    $code = cast code $tx.contractAddress --rpc-url $rpc
    if (!$code -or $code -eq '0x') { throw "Code absent" }
}
if ($adresses.Count -ne 4) { throw "Quatre contrats attendus" }
$idContrat = $adresses['Identite']
$stockage = $adresses['Stockage']
$caisse = $adresses['Payable']
$signatures = $adresses['Signatures']
```

### 3. Comparer les deux adresses et modifier le stockage

```powershell
cast send $idContrat "enregistrer()" --from $alice --unlocked --rpc-url $rpc
cast call $idContrat "dernierAppelant()(address)" --rpc-url $rpc
cast call $idContrat "derniereOrigine()(address)" --rpc-url $rpc
cast call $stockage "valeur()(uint256)" --rpc-url $rpc
cast send $stockage "modifierValeur(uint256)" 100 --from $alice --unlocked --rpc-url $rpc
cast call $stockage "valeur()(uint256)" --rpc-url $rpc
```

### 4. Déposer deux ETH fictifs et en retirer un

```powershell
cast send $caisse "deposer()" --value 2ether --from $alice --unlocked --rpc-url $rpc
cast balance $caisse --ether --rpc-url $rpc
cast send $caisse "retirer(uint256)" 1000000000000000000 --from $alice --unlocked --rpc-url $rpc
cast balance $caisse --ether --rpc-url $rpc
```

### 5. Lire une empreinte et vérifier le rejet d’une signature incomplète

```powershell
cast call $signatures "empreinte(string)(bytes32)" EtherShield --rpc-url $rpc
cast call $signatures "verifier(address,string,bytes)(bool)" $alice EtherShield 0x1234 --rpc-url $rpc
```

Pour le cas valide, le test Forge signe avec une clé fictive créée en mémoire. Le contrat et le test calculent séparément l’empreinte du texte. Le préfixe EIP-191 porte sur les 32 octets du hash Keccak du texte. Signer directement le texte brut donnerait une empreinte différente. Le contrat vérifie la signature sans consommer de nonce. Il ne suffit donc pas pour autoriser un paiement unique.

## Résultats d’une exécution locale

Les quatre créations ont produit quatre adresses distinctes contenant du bytecode. Sur une instance neuve, les quatre transactions suivantes ont toutes renvoyé le statut 1.

| Transaction | Résultat lu après la transaction | Gas utilisé |
|---|---|---:|
| `enregistrer()` | Les deux adresses correspondent à Alice | 66 813 |
| `modifierValeur(100)` | Passage de 0 à 100 | 45 255 |
| `deposer()` avec 2 ETH | Solde du contrat de 2 ETH | 44 912 |
| `retirer(10^18)` | Solde du contrat de 1 ETH | 35 206 |

La lecture de `verifier` avec `0x1234` renvoie `false`. Les mesures de gas dépendent du compilateur et de l’état de départ. Pour comparer deux exécutions, repartir d’un contrat fraîchement déployé.

## Comment lire les résultats

- **EVM et transactions.** Forge compile le Solidity en bytecode. L’EVM exécute ce code. Avec `cast send`, Anvil inclut une transaction dans un bloc. Avec `cast call`, on simule un appel sans enregistrer de changement.
- **Stockage et événements.** La valeur 100 reste disponible après la transaction. Le reçu contient l’événement `ValeurModifiee`, qui permet de retrouver l’ancienne valeur. Le champ `gasUsed` mesure le travail effectué. Multiplié par `effectiveGasPrice`, il donne les frais en wei.
- **Appelant.** `msg.sender` désigne l’appelant immédiat et `tx.origin` le compte qui a lancé la transaction. Le contrat observe les deux adresses sans les utiliser pour accorder des droits.
- **Paiements.** Un ETH vaut 10¹⁸ wei. `msg.value` indique le montant reçu. Un transfert sans données appelle `receive()`. Le retrait débite le crédit puis émet `Retrait` avant l’appel externe. Cet ordre corrige l’avertissement Forge sur l’ordre des événements. Si le transfert échoue, le revert annule le débit et l’événement.
