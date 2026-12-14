# Crédits

Tout asset entré dans `game/assets/` doit figurer ici, avec son auteur, sa licence et sa source, avant la fusion de la PR qui l'importe. La règle complète est dans D-033 (décisions du 14 décembre).

## Assets externes

Aucun pour l'instant. Le projet n'accepte que du CC0, de l'OFL, ou du contenu produit par l'équipe.

## Modèles 3D maison

Sources `.blend` versionnées dans `prototypes/acte1/`. La colonne « Dans le jeu » donne le chemin du GLB quand il est importé, et reste vide tant que l'asset n'est que prototypé.

| Fichier | Dans le jeu | Contenu | Triangles | Auteur | Licence |
|---|---|---|---:|---|---|
| `bld_garage_02_porte_corrigee.glb` | `assets/3d/buildings/bld_garage_a.glb` | Garage de l'acte 1, porte sectionnelle | 4 572 | Vitoff22, équipe Vibe Valley | Contenu original de l'équipe |
| `prop_carton_a.glb` | `assets/3d/props/prop_carton_a.glb` | Carton | 88 | Vitoff22, équipe Vibe Valley | Contenu original de l'équipe |
| `chr_agent_capsule_a.glb` | `assets/3d/characters/chr_agent_capsule_a.glb` | Agent, capsule avec chapeau | 208 | Vitoff22, équipe Vibe Valley | Contenu original de l'équipe |
| `bld_bureau_agent_a.glb` | non importé (procédural) | Bureau d'agent | 396 | Vitoff22, équipe Vibe Valley | Contenu original de l'équipe |
| `bld_rack_gpu_a.glb` | non importé (procédural) | Rack GPU | 572 | Vitoff22, équipe Vibe Valley | Contenu original de l'équipe |
| `bld_hub_distribution_a.glb` | non importé (procédural) | Hub de distribution | 384 | Vitoff22, équipe Vibe Valley | Contenu original de l'équipe |
| `bld_bean_bag_a.glb` | non importé (procédural) | Bean bag | 284 | Vitoff22, équipe Vibe Valley | Contenu original de l'équipe |

Pipeline : `prototypes/acte1/build_assets.py` regénère la collection, `optimize_garage.py` produit le garage optimisé. Les `.blend` de travail restent dans `prototypes/acte1/` ; seuls les GLB validés rejoignent `game/assets/3d/`.

Mesures relevées dans Godot 4.7.2, pas dans Blender : le garage importé fait 6,00 × 6,00 m pour 3,63 m de haut. L'emprise de 3,78 m annoncée par le README des prototypes ne correspond pas au GLB.
