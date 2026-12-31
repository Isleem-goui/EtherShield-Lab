# Démonstration : Reentrancy et Access Control

Tout se passe sur Anvil, avec les comptes de test publics et de l'ETH fictif. Les commandes sont pour PowerShell.

## 1. Préparer

```powershell
git submodule update --init
forge build
forge test
```

Résultat attendu : 29 tests réussis.

## 2. Déployer

Terminal 1, à laisser ouvert :

```powershell
anvil
```

Terminal 2 :

```powershell
forge script script/DeployReentrancyAccessControl.s.sol --rpc-url http://127.0.0.1:8545 --unlocked --sender 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266 --broadcast
```

Le script refuse toute autre blockchain que celle d'Anvil (31337). Sur un Anvil neuf, les adresses sont toujours celles-ci :

```powershell
$ADMIN     = "0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266"
$ATTAQUANT = "0x70997970C51812dc3A010C7d01b50e0d17dc79C8"
$VICTIME   = "0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC"

$VAULT_V   = "0x5FbDB2315678afecb367f032d93F642f64180aa3"
$VAULT_S   = "0xe7f1725E7734CE288F8367e1Bb143E90bb3F0512"
$ACCES_V   = "0x9fE46736679d2D9a65F0992F2272dE9f3c7fa6e0"
$ACCES_S   = "0xCf7Ed3AccA5a467e9e704C703E8D87F634fB0Fc9"
$ATTAQUE_V = "0x8464135c8F25Da09e49BC8782676a84730C318bC"
$ATTAQUE_S = "0x71C95911E9a5D330f4D621842EC243EE1343292e"
```

## 3. Reentrancy

Avant correction :

```powershell
cast send $VAULT_V "deposit()" --value 5ether --from $VICTIME --unlocked
cast send $ATTAQUE_V "attack()" --value 1ether --from $ATTAQUANT --unlocked
cast balance $VAULT_V --ether
cast balance $ATTAQUE_V --ether
```

Le coffre contient 0 ETH et le contrat d'attaque 6 ETH.

Après correction, avec le même contrat d'attaque :

```powershell
cast send $VAULT_S "deposit()" --value 5ether --from $VICTIME --unlocked
cast send $ATTAQUE_S "attack()" --value 1ether --from $ATTAQUANT --unlocked
cast balance $VAULT_S --ether
```

L'attaque est refusée avec `Transfer failed` et le coffre garde 5 ETH.

## 4. Access Control

Avant correction, l'attaquant met les frais à 999 % :

```powershell
cast send $ACCES_V "setFee(uint256)" 999 --from $ATTAQUANT --unlocked
cast call $ACCES_V "fee()(uint256)"
```

Après correction, il est refusé et les frais restent à 1 :

```powershell
cast send $ACCES_S "setFee(uint256)" 99 --from $ATTAQUANT --unlocked
cast call $ACCES_S "fee()(uint256)"
```

L'erreur `0xe2517d3f` est `AccessControlUnauthorizedAccount`. L'administrateur, lui, peut changer les frais :

```powershell
cast send $ACCES_S "setFee(uint256)" 10 --from $ADMIN --unlocked
cast call $ACCES_S "fee()(uint256)"
```
