# EtherShield

### Laboratoire de sécurité des Smart Contracts Ethereum

Projet réalisé dans le cadre du module Blockchain et Cybersécurité.

Année universitaire 2026-2027

[M1 · Fondamentaux Ethereum](docs/01-fondamentaux-ethereum.md) — Tests Forge et démonstration des quatre contrats sur Anvil.

## 1. Présentation du projet

EtherShield est un projet qui consiste à étudier les principales
vulnérabilités des smart contracts Ethereum développés en Solidity.

L'objectif est de comprendre comment une erreur de programmation
peut affecter le fonctionnement d'un smart contract et mettre en
danger les fonds des utilisateurs.

Pour chaque vulnérabilité, nous allons développer un contrat
volontairement vulnérable, étudier son comportement à travers
des tests, puis proposer une version corrigée.

Les expérimentations seront réalisées sur une blockchain locale
à l'aide d'Anvil, avec des comptes de test et de l'ETH fictif.

## 2. Membres de l'équipe

| Nom et prénom | Travail prévu |
|---|---|
| Goui Islem | tx.origin, Denial of Service et déploiement local |
| Dekhil Iheb | Reentrancy, Access Control et tests d'invariants |
| Salem Hafedh | Front-running / MEV, reproduction et démonstration |
| Setti Mahdi | Signature Replay et analyse statique avec Slither |

La rédaction du rapport d'audit et la préparation de la soutenance
seront réalisées en groupe.

## 3. Objectifs

- Comprendre le fonctionnement d'Ethereum et de l'EVM.
- Manipuler les transactions, le gas, le stockage et les événements.
- Identifier les erreurs de sécurité dans les smart contracts.
- Étudier les vulnérabilités dans un environnement local.
- Réaliser une analyse statique du code.
- Proposer des corrections adaptées à chaque vulnérabilité.
- Vérifier les corrections à l'aide de tests automatisés.

## 4. Technologies utilisées

| Outil | Utilisation |
|---|---|
| Solidity | Développement des smart contracts |
| Foundry | Environnement de développement |
| Forge | Compilation et tests automatisés |
| Anvil | Blockchain Ethereum locale |
| Cast | Interaction avec les contrats |
| OpenZeppelin | Bibliothèques de contrats sécurisés |
| Slither | Analyse statique du code |
| Git et GitHub | Gestion des versions et travail en équipe |

## 5. Vulnérabilités étudiées

| Vulnérabilité | Problème étudié | Protection envisagée |
|---|---|---|
| Reentrancy | Appels multiples lors d'un retrait | Checks-Effects-Interactions et ReentrancyGuard |
| Access Control | Accès non autorisé à des fonctions sensibles | Gestion des rôles et des permissions |
| tx.origin | Mauvaise identification de l'appelant | Vérification de msg.sender |
| Signature Replay | Réutilisation d'une signature valide | Nonce, expiration et séparation de domaine |
| Front-running / MEV | Influence de l'ordre des transactions | Commit-Reveal |
| Denial of Service | Blocage d'une opération par un appel externe | Pull Payment |

## 6. Organisation du projet

Structure prévue du dépôt.

```text
EtherShield-Lab/
├── src/               Smart contracts
├── test/              Tests unitaires et tests de sécurité
├── script/            Scripts de déploiement
├── docs/              Documentation et rapport d'audit
├── reports/           Résultats des analyses
├── lib/               Dépendances du projet
├── foundry.toml       Configuration de Foundry
├── foundry.lock       Versions des dépendances
└── README.md
```

## 7. Installation et utilisation

### Prérequis

- Git
- Foundry
- Python 3
- Slither pour l'analyse statique

### Cloner le dépôt

```bash
git clone --recurse-submodules https://github.com/Isleem-goui/EtherShield-Lab.git
cd EtherShield-Lab
```

### Compiler les contrats

```bash
forge build
```

### Exécuter les tests

```bash
forge test
```

### Afficher les résultats détaillés

```bash
forge test -vv
```

### Démarrer la blockchain locale

```bash
anvil
```

### Reentrancy et Access Control

- [Démonstration sur Anvil](docs/demo-reentrancy-access-control.md)
- [Audit et résultats Slither](docs/audit-reentrancy-access-control.md)

### Identité de l’appelant et disponibilité des réservations

- [Identité de l’appelant et contrôle des droits](docs/tx-origin.md)
- [Déni de service et remboursement différé](docs/remboursements.md)
- [Audit M4, résultats Slither et validation Forge](docs/audit-tx-origin-remboursements.md)
- [Audit Signature Replay et analyse Slither](docs/audit-signature-replay.md)

### Hafedh Salem · Front-running / MEV

Depuis la racine, lancer `python script/demo_hafedh.py` pour exécuter les tests Forge
et la démonstration sur une instance locale temporaire d’Anvil.

À offres égales, le premier participant à soumettre son offre gagne.
Inverser les transactions change donc le gagnant. Avec Commit-Reveal, les
montants restent cachés pendant les engagements. En cas d’égalité, le premier
engagement gagne, quel que soit l’ordre des révélations.

## 8. Méthodologie de travail

Pour chaque vulnérabilité, nous suivrons les étapes suivantes.

1. Étudier le fonctionnement du contrat.
2. Identifier le problème de sécurité.
3. Observer son impact dans un environnement local.
4. Analyser les résultats obtenus.
5. Développer une version corrigée du contrat.
6. Vérifier la correction avec des tests de non-régression.
7. Documenter les résultats et les limites de la solution.

Des tests de fuzzing et des invariants seront également utilisés
pour vérifier certaines propriétés des contrats.

## 9. Rapport d'audit

### M6 · Identité et remboursements

[Rapport du volet Islem](docs/rapport-islem.md) · [Déroulé de la soutenance](docs/soutenance-islem.md)

Après `forge build`, lancer `python script/demo_islem.py` depuis la racine. Le script démarre et arrête sa propre instance Anvil locale. Les simulations d’appel indirect et de panne s’exécutent dans Forge.

Le rapport collectif regroupera les résultats obtenus pour chaque
vulnérabilité.

- Description de la vulnérabilité
- Niveau de sévérité
- Cause du problème
- Impact sur le contrat
- Preuves et résultats des tests
- Correction proposée
- Validation de la correction
- Limites résiduelles

## 10. Périmètre de sécurité

Ce projet est réalisé uniquement dans un cadre pédagogique.

Tous les tests seront effectués sur des contrats développés par
notre équipe et déployés sur un réseau Ethereum local.

Aucune clé privée réelle, aucun fonds réel et aucun contrat tiers
ne seront utilisés.
