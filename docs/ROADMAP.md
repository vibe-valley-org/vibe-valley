# Roadmap 3 semaines

Objectif : une démo Windows jouable, stable, drôle, en 21 jours.
Rythme : 10 à 20 h par personne et par semaine, soit 90 à 180 h au total.

## 0. Périmètre verrouillé

- Une seule entreprise, une chaîne de production mondiale.
- Défaite douce, avec post-mortem et relance.
- Slop Meter global.
- Solo, classement local et codes de run, pas de serveur.
- Démo 3 actes, 30 à 45 minutes, victoire à l'IPO. L'acte 4 et la Singularité sont hors démo.

## 1. Principes

- On construit d'abord la simulation, puis le rendu, puis le polish.
- Chaque jour produit quelque chose de visible ou de testable.
- Une fonctionnalité non finie au jour 7 est coupée ou simplifiée, pas repoussée en silence.
- Le vendredi, on ne code pas de nouveauté : on stabilise, on teste, on corrige.
- Si le planning glisse, on coupe dans cet ordre : events avancés, audio, cosmétiques, polish visuel.

## 2. Les trois rôles

Chacun garde un chapeau principal, mais tout le monde touche à tout.

| Rôle | Chapeau | Responsabilités |
|---|---|---|
| R1 | Rendu et Feel | Caméra, grille, placement, assets, VFX, audio, lisibilité |
| R2 | Simulation et Économie | Tick, ressources, formules, contrats, events, sauvegarde |
| R3 | UI et Contenu et Viral | HUD, onboarding, i18n, textes, carte de partage, build |

Règle de conflit : un seul propriétaire par fichier et par jour. Le propriétaire est celui qui a l'issue ouverte. Les autres proposent en PR.

## 3. Semaine 1, prototype jouable

| Jour | R1 Rendu et Feel | R2 Simulation et Économie | R3 UI et Contenu et Viral | Livrable du jour |
|---|---|---|---|---|
| J1 | Créer le projet Godot, la scène principale, la caméra isométrique fixe | Créer les classes de ressources et le tick à 10 Hz | Créer le dépôt, les labels, le board, la première issue | Le projet se lance, la caméra bouge |
| J2 | Grille de 32 x 32, surbrillance de case, fantôme de placement | Formules de cash, compute, hype, réputation | HUD minimal avec les 5 ressources | On pose un cube et les chiffres bougent |
| J3 | Placement valide et invalide, rotation 90°, annulation | Chaîne bureau, rack, hub, production et vente | Panneau de bâtiments, tooltips, coûts | Première boucle économique jouable |
| J4 | Assets low-poly gratuits, premier bâtiment habillé, agents capsules | Contrats, récompenses, échecs, refresh | Panneau de contrats, notifications | On accepte un contrat et on le réussit |
| J5 | Ambiance acte 1, lumière, ombres blob, premier VFX | Actes 1 et 2, seuils, déblocages | Onboarding en 5 étapes, textes FR | On passe de l'acte 1 à l'acte 2 |
| J6 | Sons de placement, vente, erreur | Sauvegarde et chargement versionnés | i18n CSV, écran de titre, menu pause | On peut sauvegarder et reprendre |
| J7 | Corrections visuelles, stabilité | Corrections de formules, mode debug | Playtest interne, liste de bugs | Tag `v0.0.1`, prototype stable |

Critère de fin de semaine 1 : une run de 10 minutes est possible, sans crash, avec les actes 1 et 2.

## 4. Semaine 2, boucle complète

| Jour | R1 Rendu et Feel | R2 Simulation et Économie | R3 UI et Contenu et Viral | Livrable du jour |
|---|---|---|---|---|
| J8 | Datacenter, ambiance acte 3 | Acte 3, réputation, PR, sous-station | Écran d'acte, transitions | L'acte 3 est jouable |
| J9 | VFX d'events, secousses, confettis | 12 events, choix, effets | Cartes d'events, textes drôles | Les events rythment la run |
| J10 | Slop Meter visible, bâtiments qui changent de couleur | Qualité et volume, synergies | Slider, indicateurs, aide | Le curseur change vraiment le jeu |
| J11 | Captures d'écran, cadre simple | Seed, run stats, export des statistiques | Carte d'empire PNG, classement local et code de run | Une run produit une carte partageable |
| J12 | Audio, musique d'acte, mix | Équilibrage des coûts et des gains | Textes EN, relecture | Le jeu est jouable en anglais |
| J13 | Polish visuel, lisibilité, couleurs | Run complète de 30 à 45 minutes, victoire IPO, courbe | Onboarding final, tooltips | Une run complète sans blocage |
| J14 | Corrections, captures | Corrections, sauvegarde | Playtest 5 personnes, retours | Tag `v0.1.0`, boucle validée |

Critère de fin de semaine 2 : une run complète de 30 à 45 minutes, avec victoire à l'IPO ou défaite, carte d'empire et sauvegarde.

## 5. Semaine 3, démo publiable

| Jour | R1 Rendu et Feel | R2 Simulation et Économie | R3 UI et Contenu et Viral | Livrable du jour |
|---|---|---|---|---|
| J15 | Optimisation, instancing, draw calls | Corrections d'équilibrage | Accessibilité, taille de texte, contraste | 60 fps stable |
| J16 | Derniers assets, cohérence visuelle | Tests de sauvegarde, migrations | Textes définitifs FR et EN | Le jeu est cohérent |
| J17 | Captures, trailer 15 secondes | Build Windows, test sur machine propre | Page itch.io, description, GIF | Un build distribuable |
| J18 | Corrections visuelles | Corrections de crash | Kit presse, 5 screenshots, pitch | Build candidat |
| J19 | Test à froid, 3 personnes externes | Analyse des bugs, priorisation | Corrections de textes | Liste de bugs bloquants vide |
| J20 | Release candidate | Release candidate | Release candidate | Tag `v1.0.0-rc` |
| J21 | Publication | Publication | Publication, post-mortem | Démo `v1.0.0` |

Critère de fin de semaine 3 : un build Windows qui se lance sur une machine vierge, sans crash, avec les textes FR et EN.

## 6. Rituels

- **Lundi, 30 minutes** : choisir les issues de la semaine, assigner les chapeaux, vérifier les dépendances.
- **Chaque jour, 10 minutes** : chacun dit ce qu'il a fini, ce qu'il commence, ce qui bloque.
- **Vendredi, 45 minutes** : playtest, bugs, décisions de coupe, tag de version.
- **Dimanche, 15 minutes** : mettre à jour `docs/DECISIONS.md` et le board.

## 7. Règles de coupe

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

## 8. Definition of Done de la démo

- Le jeu se lance sur une machine Windows sans Godot installé.
- Une run complète dure entre 30 et 45 minutes.
- La victoire à l'IPO et la défaite douce sont possibles.
- La sauvegarde fonctionne après fermeture du jeu.
- Les textes sont disponibles en FR et EN.
- La carte d'empire est exportable en PNG.
- 60 fps sur une machine de milieu de gamme.
- Zéro crash sur 10 runs.
- Trois personnes extérieures ont joué sans aide.
