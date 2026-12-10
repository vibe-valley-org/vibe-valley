# Workflow d'équipe

Ce document décrit comment les trois personnes travaillent ensemble, avec ou sans assistant IA. La démo est visée pour le 8 janvier 2027.

## 1. Organisation GitHub

- Dépôt du jeu : `vibe-valley`.
- Dépôt de la charte : `vibe-valley-brand`.
- Un board GitHub Projects avec cinq colonnes : `Backlog`, `Ready`, `In progress`, `Review`, `Done`.
- Quatre milestones : `M1 Prototype`, `M2 Boucle complète`, `M3 Contenu`, `M4 Démo`.
- Une issue par tâche, jamais une issue fourre-tout.

### Labels

| Label | Usage |
|---|---|
| `type:feat` | Nouvelle fonctionnalité |
| `type:fix` | Correction |
| `type:art` | Asset, rendu, VFX |
| `type:audio` | Son, musique |
| `type:ui` | Interface, UX |
| `type:docs` | Documentation |
| `type:tech` | Architecture, outillage |
| `prio:must` | Indispensable à la démo |
| `prio:should` | Important mais coupable |
| `prio:could` | Bonus |
| `size:S` | Moins de 2 h |
| `size:M` | 2 à 4 h |
| `size:L` | 4 à 8 h, à découper |
| `blocked` | Dépend d'une autre issue |

### Modèle d'issue

```text
Contexte
Pourquoi cette tâche existe, en 2 phrases.

Objectif
Ce qui doit marcher à la fin, en 1 phrase.

Critères d'acceptation
- [ ] ...
- [ ] ...

Contraintes
Assets, dépendances, fichiers concernés.

Tests manuels
1. ...
2. ...

Notes
Captures, liens, décisions.
```

## 2. Rôles

Les rôles sont des chapeaux, pas des castes. Chacun peut prendre n'importe quelle issue, mais une issue a un seul propriétaire à la fois.

| Chapeau | Propriétaire | Décisions |
|---|---|---|
| Rendu et Feel | R1, Mattia | Caméra, assets, VFX, audio, lisibilité |
| Simulation et Économie | R2, Lucas | Formules, tick, contrats, events, save |
| UI et Contenu et Viral | R3, Vitoff | HUD, textes, onboarding, partage, build |

En cas de désaccord : le propriétaire du chapeau tranche, et la décision est notée dans `docs/DECISIONS.md`.

## 3. Branches et commits

- `main` est protégée. Personne ne pousse directement dessus.
- Une branche par issue : `feat/agent-desk`, `fix/hype-decay`, `art/garage-assets`, `docs/prompt`.
- Une PR par changement. Une issue peut avoir plusieurs PRs si elle contient plusieurs changements.
- PR petite, moins de 300 lignes hors assets.
- Merge en squash, avec un message conventionnel.
- Commits conventionnels en français :

```text
feat: ajoute le bureau d'agent
fix: corrige la décroissance de la hype
art: importe les bâtiments du garage
docs: précise la formule de slopshare
tech: isole le tick de simulation
```

- Un commit par comportement vérifié. Pas de commit géant en fin de journée.
- Ne jamais committer un fichier de secrets, un export lourd ou un cache Godot.

## 4. Pull requests

Une PR doit contenir :

- Le lien de l'issue.
- Ce qui a été fait, en 3 puces.
- Comment tester, en 3 étapes.
- Une capture ou un GIF si le changement est visuel.
- Les tests manuels effectués.
- Les documents mis à jour.

Règles de revue :

- Un reviewer minimum, différent de l'auteur.
- Le reviewer vérifie le critère d'acceptation, pas le style.
- Pas de refactor cosmétique en review si le critère est rempli.
- 24 heures maximum avant première réponse.
- Pas de bypass de la protection de branche : si personne ne peut relire, la PR attend.

## 5. Protocole avec les assistants IA

1. Ouvrir l'issue avant de parler à l'IA.
2. Coller dans l'IA : le prompt de session, l'issue, le critère d'acceptation.
3. Demander un plan en 3 étapes. Valider ou corriger.
4. Demander le code fichier par fichier.
5. Lancer le jeu et vérifier le critère.
6. Committer.
7. Mettre à jour l'issue avec ce qui a été fait et ce qui reste.

Règles :

- Un assistant ne touche pas à un fichier qu'une autre personne est en train de modifier.
- Un assistant ne prend pas de décision de game design sans validation humaine.
- Un assistant ne rajoute pas de dépendance.
- Un assistant qui propose une fonctionnalité hors GDD reçoit : « hors scope, on note ».
- Les prompts qui fonctionnent sont versionnés dans `docs/PROMPT-DEEPSEEK.md`.

## 6. Routine

### Lundi

- 30 minutes : choisir 5 à 7 issues pour la semaine.
- Assigner les chapeaux.
- Vérifier les dépendances et les blocages.

### Chaque jour

- 10 minutes : ce qui est fini, ce qui commence, ce qui bloque.
- Une issue passe en `In progress` dès qu'on commence.
- Une issue passe en `Review` dès qu'une PR est ouverte.

### Vendredi

- 45 minutes : playtest de la build de la semaine.
- Lister les bugs, couper ce qui ne rentre pas.
- Mettre à jour `docs/DECISIONS.md`.
- Taguer la version : `v0.0.1`, `v0.1.0`, `v1.0.0-rc`, `v1.0.0`.

## 7. Definition of Ready

Une issue est prête quand :

- Le contexte et l'objectif sont clairs.
- Les critères d'acceptation sont vérifiables.
- Les dépendances sont identifiées.
- La taille est S ou M. Une issue L doit être découpée.
- Le chapeau propriétaire est assigné.

## 8. Definition of Done

Une issue est terminée quand :

- Le critère d'acceptation est vérifié manuellement.
- Le jeu compile et se lance.
- Les tests manuels sont notés dans la PR.
- Les textes passent par l'i18n.
- La performance reste dans le budget.
- La documentation est à jour.
- La PR est mergée sur `main`.

## 9. Gestion des conflits

- Un fichier, un propriétaire par jour.
- Avant de commencer, faire un `git pull` et vérifier le board.
- Si deux personnes touchent le même fichier, la deuxième attend ou découpe autrement.
- Si un désaccord bloque plus de 15 minutes, on tranche par défaut : la solution qui sort le plus vite la démo.
- Le désaccord et la décision sont notés dans `docs/DECISIONS.md`.

## 10. Hébergement et accès

Les deux dépôts sont hébergés dans l'org `vibe-valley-org`. Un owner de l'org gère les accès dans Settings, Collaborators and teams. Chaque personne doit avoir le rôle Write pour pousser du code. Les issues, labels et milestones vivent dans le dépôt jeu.
