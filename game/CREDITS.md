# Crédits assets

Chaque asset tiers utilisé dans le jeu doit être listé ici. Un asset sans ligne dans ce fichier ne rentre pas dans le build.

| Asset | Auteur | Licence | URL | Modifications |
|---|---|---|---|---|
| Bricolage Grotesque | The Bricolage Grotesque Project Authors | SIL OFL 1.1 | https://github.com/google/fonts/tree/main/ofl/bricolagegrotesque | Aucune ; non utilisée par les scènes actuelles, remplacée par Inter et JetBrains Mono |
| Inter | The Inter Project Authors | SIL OFL 1.1 | https://github.com/rsms/inter | Aucune ; fichier renommé, graisse 600 obtenue par variation |
| JetBrains Mono | The JetBrains Mono Project Authors | SIL OFL 1.1 | https://github.com/JetBrains/JetBrainsMono | Aucune ; fichier renommé, graisse 600 obtenue par variation |
| Icônes HUD cash, compute, hype, réputation, slopshare | Lucide Contributors | ISC | https://lucide.dev | Icônes Lucide recolorées et exportées en SVG pour le HUD |
| Rack GPU, mesh procédural | Équipe Vibe Valley | Création originale du projet | src/render/buildings/rack_view.gd | Mesh généré par script, palette Cloud, beige, Ink, Cash Gold et Slop Lime de la charte |
| Garage de l'acte 1, GLB | Équipe Vibe Valley | Création originale du projet | assets/3d/buildings/bld_garage_a.glb | Modélisé sous Blender puis optimisé, 4 572 triangles, 7 maillages, 1 matériau, porte sectionnelle animée par le clip garage_door. Emprise dans le jeu 3,78 x 3,78 m pour 2,29 m de haut, palette à corriger sur l'acte 1 |
| Carton, GLB | Équipe Vibe Valley | Création originale du projet | assets/3d/props/prop_carton_a.glb | Modélisé sous Blender, 88 triangles, 1 matériau, couleurs de sommets |
| Agent capsule avec chapeau, GLB | Équipe Vibe Valley | Création originale du projet | assets/3d/characters/chr_agent_capsule_a.glb | Modélisé sous Blender, 208 triangles, 1 matériau, posé au sol, couleurs de sommets |

Les sources `.blend` et les scripts `build_assets.py` et `optimize_garage.py` ne sont pas encore sur `main` : ils arrivent avec l'archive de `prototypes/acte1`. Les quatre autres modèles de la collection (bureau, rack, hub, bean bag) restent procéduraux et ne rentrent pas dans ce registre tant qu'ils ne sont pas importés.


## Règles

- Licence acceptée : CC0, OFL, CC-BY avec attribution, ISC pour Lucide (charte UI).
- Licence refusée : inconnue, non commerciale, pas de dérivés.
- Indiquer les modifications (recolor, scale, fusion).
- Conserver une copie de la licence avec les polices dans `assets/fonts/` pour OFL, avec les icônes pour ISC.

- Poignée du Slop Meter : création originale Vibe Valley, [dépôt du projet](https://github.com/vibe-valley-org/vibe-valley).
