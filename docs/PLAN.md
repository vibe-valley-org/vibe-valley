# Plan de travail, démo Vibe Valley v1.0

Statut : GDD et profil A validés par Lucas, Mattia et Vitoff le 10 décembre 2026. Les rôles et la date sont actés dans D-025, dans la tâche docs #22, en trois PRs.

Date cible : vendredi 8 janvier 2027.
Économie : profil A, croissance accessible, contrats inclus, sans stock ni crédit.

## 1. Périmètre

- Une entreprise, une chaîne de production.
- Démo 3 actes, 30 à 45 minutes, victoire à l'IPO à 50 % de slopshare.
- Défaite douce, post-mortem et relance.
- Solo, classement local, code de run, carte d'empire.
- FR et EN.
- Windows desktop.
- Pas de serveur, pas de multijoueur, pas de monétisation, pas de plugin, pas d'asset payant.

## 2. Équipe et propriété

| Personne | Chantier | Périmètre | Fichiers |
|---|---|---|---|
| **Lucas** | R2 Simulation et Économie, lead | Formules, tick, bâtiments, contrats, events, sauvegarde, équilibrage, docs, reviews | `game/src/sim/`, `game/src/autoload/`, `game/data/buildings/`, `game/data/contracts/`, `game/data/events/`, `game/tests/`, `docs/` |
| **Mattia** | R1 Rendu et Feel | Projet Godot, caméra, grille, placement, assets, VFX, audio, lisibilité | `game/project.godot`, `game/scenes/main.tscn`, `game/scenes/world/`, `game/src/render/`, `game/assets/3d/`, `game/assets/vfx/`, `game/assets/audio/`, `game/CREDITS.md` |
| **Vitoff** | R3 UI et Contenu et Viral | HUD, menus, i18n, textes, onboarding, carte d'empire, classement, build, itch.io | `game/scenes/ui/`, `game/src/ui/`, `game/assets/ui/`, `game/assets/fonts/`, `game/translations/`, `game/data/text/` |

Règles d'équipe :

- Une review par un des deux autres, 24 h maximum.
- Un fichier, un propriétaire par jour. Un changement croisé passe par une PR avec la review du propriétaire.
- Zéro compétence 3D : assets CC0 uniquement, pas de Blender, pas de rigging.
- Une tâche de plus de 2 heures est découpée.

## 3. Milestones

| Jalon | Date | Critère |
|---|---|---|
| **M1 Prototype** | 18 décembre 2026 | Le projet se lance, la caméra bouge, la grille et le placement fonctionnent, le HUD affiche les ressources, le tick tourne. |
| **M2 Boucle complète** | 23 décembre 2026 | Une run de 10 minutes sans crash, actes 1 et 2, contrats, sauvegarde, onboarding. |
| **M3 Contenu** | 30 décembre 2026 | Acte 3, events, Slop Meter, textes FR, carte d'empire v1. |
| **M4 Démo** | 8 janvier 2027 | EN, équilibrage, carte PNG, classement local, build Windows, 5 playtests. |

La semaine du 24 au 30 décembre est une semaine de fêtes : capacité réduite, pas d'intégration critique, uniquement des tâches solo et du polish.

Si le planning glisse, on coupe dans cet ordre : events avancés (garder 6), audio (garder 5 sons), cosmétiques, polish visuel, textes secondaires. On ne coupe jamais : sauvegarde, onboarding, carte d'empire, build Windows, FR/EN.

## 4. Issues actives

L'ordre est indicatif. On avance selon le temps disponible, sans planning jour par jour.

| Issue | Titre | Qui | Jalon | Taille | État |
|---|---|---|---|---|---|
| #6 | Epic démo v1.0 | Lucas | M4 | L | En cours |
| #1 | Projet Godot et scène principale | Mattia | M1 | M | Done |
| #7 | Resources de bâtiment | Lucas | M1 | S | Backlog |
| #8 | Tick 10 Hz et `SimState` | Lucas | M1 | M | Backlog |
| #16 | HUD 5 ressources | Vitoff | M1 | M | Backlog |
| #22 | `PLAN.md`, `INTERFACES.md`, D-025, D-026 | Lucas | M1 | M | En cours |
| #23 | Chemin Godot portable | Lucas | M1 | S | Done |
| #9 | Formules de production et de vente | Lucas | M2 | M | Backlog |
| #10 | Trois contrats de l'acte 1 | Lucas | M2 | M | Backlog |
| #11 | Sauvegarde versionnée | Lucas | M2 | M | Backlog |
| #12 | Caméra iso et rotation 90° | Mattia | M2 | M | Backlog |
| #13 | Grille et ghost de placement | Mattia | M2 | M | Backlog |
| #14 | Premier bâtiment et agents capsules | Mattia | M2 | M | Backlog |
| #15 | Ambiance acte 1 et VFX | Mattia | M2 | M | Backlog |
| #17 | Panneau bâtiments et tooltips | Vitoff | M2 | M | Backlog |
| #18 | Panneau contrats et notifications | Vitoff | M2 | M | Backlog |
| #19 | i18n CSV FR/EN et textes acte 1 | Vitoff | M2 | M | Backlog |
| #20 | Écran titre, pause et Slop Meter | Vitoff | M2 | M | Backlog |
| #21 | Build Windows et page itch.io | Vitoff | M4 | M | Backlog |

## 5. Dépendances

- #9 dépend de #8 et #22.
- #10 et #11 dépendent de #7 et #8.
- #12 à #15 dépendent de #1.
- #17 à #20 dépendent de #16.
- #18 dépend aussi de #10.
- #21 dépend de M1 à M3.
- #22 dépend de la validation du GDD et du profil A, faite le 10 décembre.

## 6. Backlog à découper après M2

Ces tâches ne sont pas encore des issues. On les découpe quand le GDD et le prototype sont stables.

- 12 events, cartes, choix et effets.
- Actes 2 et 3, transitions, campus, IPO.
- Slop Meter côté simulation et UI, si ce n'est pas couvert par #20.
- Carte d'empire PNG.
- Classement local et code de run.
- Audio et musique, si gardés.
- 5 playtests externes.
- Release candidate, page itch.io et publication.

## 7. Règles de travail

- Une PR par changement. Une issue peut avoir plusieurs PRs si elle contient plusieurs changements.
- Commits conventionnels en français, squash merge.
- Pas de push direct sur `main`.
- Une review par un des deux autres, 24 h maximum. Pas de bypass de la protection de branche.
- Textes via i18n, aucun texte en dur.
- Assets CC0, `CREDITS.md` à jour, aucun plugin.
- Performance : 60 fps, moins de 300 draw calls, moins de 100 000 triangles visibles.
- La simulation tourne à 10 Hz, pas à chaque frame.
- Un `TODO` sans issue associée est interdit.

## 8. Risques

- **Zéro 3D** : on ne modélise pas. Mattia intègre des packs CC0 et recolore à la palette. Date limite pour verrouiller les assets : 18 décembre. Fallback : primitives flat-color.
- **Durée économique** : le profil A est calibré autour de 35 minutes en référence, mais les décisions lentes montent à 49 minutes. À corriger par l'onboarding, l'UI et l'équilibrage après test humain.
- **Semaine de fêtes** : capacité réduite. Aucune intégration critique sur cette semaine.
- **Assets** : pas de recherche d'assets après le 18 décembre, pour ne pas bloquer R1.

## 9. Source de vérité

- Design : `docs/GDD.md`.
- Économie : `docs/proposals/` et le profil A, intégré au GDD dans #22.
- Contrat technique : `docs/INTERFACES.md`.
- Suivi : GitHub Project `Vibe Valley, démo v1.0`.
- Definition of Done de la démo : `docs/ROADMAP.md`, section 8.
