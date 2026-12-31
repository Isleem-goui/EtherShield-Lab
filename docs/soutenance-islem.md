# Soutenance · Démonstration d’Islem en cinq minutes

**Avant la présentation.** Dans un clone avec sous-modules, vérifier que Python 3.11, Forge, Cast et Anvil sont accessibles. Exécuter `forge build` puis répéter la démonstration une fois avant de passer hors ligne.

```powershell
python script/demo_islem.py
```

Le [script](../script/demo_islem.py) crée une copie temporaire des sources et utilise les bibliothèques installées. Il lance Anvil sur un port libre de la boucle locale, chaîne 31337, et utilise ses comptes de test. Il arrête cette instance à la fin. Aucune clé à saisir. Un échec de déploiement, de lecture ou de test interrompt la démonstration.

## 0 à 1 minute · Identifier les instances

Montrer les quatre adresses affichées par les deux scripts de déploiement. Chaque paire a le même responsable. Les numéros de bloc et les adresses peuvent changer. Dans le terminal, distinguer les transactions qui consomment du gas des lectures qui consultent l’état.

## 1 à 2 minutes · Comparer les identités

Les deux tableaux affichent 1 après la transaction directe sur Anvil. Pour montrer la différence, ouvrir la trace Forge dans un second terminal.

```powershell
forge test --offline --match-test test_ComparaisonAppelIndirect -vvvv
```

Repérer le refus `AccesRefuse()` et les deux lectures finales **2 et 1**. Expliquer pourquoi vérifier uniquement les appels directs aurait laissé passer le défaut.

## 2 à 4 minutes · Suivre un point

Sur Anvil, Bob prend la place d’Alice. Dans la version corrigée, le carnet affiche d’abord 0 et l’atelier doit 1 point à Alice. Après sa demande, le crédit en attente revient à 0 et le carnet affiche 1.

Pour étudier une panne, passer aux instances de test Forge. Ces tests créent leurs propres contrats et simulent l’indisponibilité du carnet en mémoire.

```powershell
forge test --offline --match-test 'test_(PanneAvantEtApres|RepriseSansPerteNiDoubleCredit)' -vvvv
```

Montrer `CarnetIndisponible()`, puis comparer les titulaires. Alice conserve la place dans la version initiale. Bob la reçoit dans la version corrigée. Expliquer pourquoi le refus du second retrait protège le compteur.

## 4 à 5 minutes · Justifier les conclusions

Ouvrir le [tableau d’audit](audit-tx-origin-remboursements.md) et le [bilan des invariants](rapport-islem.md). Slither a repéré le contrôle d’identité. Le scénario de panne dépend d’une hypothèse vérifiée avec Forge. Terminer en précisant qu’une panne permanente retarde encore la récupération des points.

Pour une vérification rapide des deux invariants durant les questions, utiliser la même graine que dans le rapport.

```powershell
forge test --offline --match-contract '^(SecureTxOriginInvariantTest|SecureRemboursementInvariantTest)$' --fuzz-seed 12345 -vv
```
