# Roadmap 4 semaines

Objectif : une démo Windows jouable, stable et drôle, le vendredi 8 janvier 2027.
Rythme : 10 à 20 h par personne et par semaine. La semaine du 24 au 30 décembre est une semaine de fêtes, à capacité réduite.

## 0. Périmètre verrouillé

- Profil A : croissance accessible, contrats inclus, sans stock ni crédit.
- Une seule entreprise, une chaîne de production mondiale.
- Défaite douce, avec post-mortem et relance.
- Slop Meter global.
- Solo, classement local et codes de run, pas de serveur.
- Démo 3 actes, 30 à 45 minutes, victoire à l'IPO à 50 % de slopshare.
- L'acte 4, la Singularité, le prestige et le défi hebdomadaire sont hors démo.

## 1. Principes

- On construit d'abord la simulation, puis le rendu, puis le polish.
- Pas de planning jour par jour : chaque semaine a un jalon et des tâches, pas un calendrier heure par heure.
- Une fonctionnalité non finie à la revue de jalon est coupée ou simplifiée, pas repoussée en silence.
- Si le planning glisse, on coupe dans cet ordre : events avancés, audio, cosmétiques, polish visuel, textes secondaires.
- On ne coupe jamais : sauvegarde, onboarding, carte d'empire, build Windows, textes FR et EN.

## 2. Équipe et rôles

| Personne | Chapeau | Responsabilités |
|---|---|---|
| **Lucas** | R2 Simulation et Économie, lead | Tick, ressources, formules, contrats, events, sauvegarde, équilibrage, docs, reviews |
| **Mattia** | R1 Rendu et Feel | Projet Godot, caméra, grille, placement, assets, VFX, audio, lisibilité |
| **Vitoff** | R3 UI et Contenu et Viral | HUD, onboarding, i18n, textes, carte de partage, classement, build, itch.io |

Règle de conflit : un seul propriétaire par fichier et par jour. Le propriétaire est celui qui a l'issue ouverte. Les autres proposent en PR.

## 3. Milestones

| Jalon | Date | Critère |
|---|---|---|
| **M1 Prototype** | 18 décembre 2026 | Le projet se lance, la caméra bouge, la grille et le placement fonctionnent, le HUD affiche les ressources, le tick tourne. |
| **M2 Boucle complète** | 23 décembre 2026 | Une run de 10 minutes sans crash, actes 1 et 2, contrats, sauvegarde, onboarding. |
| **M3 Contenu** | 30 décembre 2026 | Acte 3, events, Slop Meter, textes FR, carte d'empire v1. Capacité réduite. |
| **M4 Démo** | 8 janvier 2027 | EN, équilibrage, carte PNG, classement local, build Windows, 5 playtests. |

## 4. Semaines

### Semaine 1, du 11 au 18 décembre : M1 Prototype

- R1 : projet Godot, scène principale, caméra isométrique, grille, ghost de placement.
- R2 : Resources de bâtiment, tick 10 Hz, `SimState`, formules de base.
- R3 : HUD des 5 ressources, i18n FR et EN, panneau bâtiments.
- Sortie : une boucle courte qui affiche les chiffres, sans contrat ni event.

### Semaine 2, du 19 au 23 décembre : M2 Boucle complète

- R1 : premier bâtiment habillé, ambiance acte 1, VFX.
- R2 : vente, contrats, sauvegarde versionnée, actes 1 et 2.
- R3 : panneau contrats, notifications, onboarding.
- Sortie : une run de 10 minutes, sans crash, avec sauvegarde.

### Semaine de fêtes, du 24 au 30 décembre : M3 Contenu

- Capacité réduite, aucune intégration critique.
- R2 : acte 3, events, Slop Meter.
- R1 : ambiance actes 2 et 3, audio si gardé.
- R3 : textes FR définitifs, carte d'empire v1.
- Sortie : le contenu de la démo est visible, sans nouveau système lourd.

### Semaine 4, du 31 décembre au 8 janvier : M4 Démo

- R2 : équilibrage, corrections de formules, tests de sauvegarde.
- R1 : polish, optimisation, captures.
- R3 : EN, classement local, carte PNG, build Windows, page itch.io.
- Sortie : tag `v1.0.0`, démo publiable.

## 5. Rituels

- **Lundi, 30 minutes** : choisir les issues de la semaine, assigner les chapeaux, vérifier les dépendances.
- **Chaque jour, 10 minutes** : chacun dit ce qu'il a fini, ce qu'il commence, ce qui bloque.
- **Vendredi, 45 minutes** : playtest, bugs, décisions de coupe, tag de version.
- **Dimanche, 15 minutes** : mettre à jour `docs/DECISIONS.md` et le board.

## 6. Règles de coupe

Si une semaine glisse, on coupe dans cet ordre :

1. Les events avancés, on garde les 6 plus lisibles.
2. L'audio, on garde 5 sons essentiels.
3. Les cosmétiques.
4. Le polish visuel non essentiel.
5. Une partie des textes secondaires.

On ne coupe jamais :

- La sauvegarde.
- L'onboarding.
- La carte d'empire.
- Le build Windows.
- Les textes FR et EN.

## 7. Definition of Done de la démo

- Le jeu se lance sur une machine Windows sans Godot installé.
- Une run complète dure entre 30 et 45 minutes.
- La victoire à l'IPO à 50 % de slopshare et la défaite douce sont possibles.
- La sauvegarde fonctionne après fermeture du jeu.
- Les textes sont disponibles en FR et EN.
- La carte d'empire est exportable en PNG.
- 60 fps sur une machine de milieu de gamme.
- Zéro crash sur 10 runs.
- Trois personnes extérieures ont joué sans aide.
