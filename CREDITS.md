# Crédits

Tout asset entré dans `game/assets/` doit figurer ici, avec son auteur, sa licence et sa source, avant la fusion de la PR qui l'importe. La règle complète est dans D-033 (décisions du 14 décembre).

## Assets externes

Aucun pour l'instant. Le projet n'accepte que du CC0, de l'OFL, ou du contenu produit par l'équipe.

## Modèles 3D maison

Prototypes de l'acte 1, encore hors du jeu, dans `prototypes/acte1/`. Les sources `.blend` sont versionnées dans le dépôt.

| Fichier | Contenu | Triangles | Auteur | Licence |
|---|---|---:|---|---|
| `bld_bureau_agent_a.glb` | Bureau d'agent | 396 | Vitoff22, équipe Vibe Valley | Contenu original de l'équipe |
| `bld_rack_gpu_a.glb` | Rack GPU | 572 | Vitoff22, équipe Vibe Valley | Contenu original de l'équipe |
| `bld_hub_distribution_a.glb` | Hub de distribution | 384 | Vitoff22, équipe Vibe Valley | Contenu original de l'équipe |
| `bld_bean_bag_a.glb` | Bean bag | 284 | Vitoff22, équipe Vibe Valley | Contenu original de l'équipe |
| `chr_agent_capsule_a.glb` | Agent, capsule avec chapeau | 208 | Vitoff22, équipe Vibe Valley | Contenu original de l'équipe |
| `prop_carton_a.glb` | Carton | 88 | Vitoff22, équipe Vibe Valley | Contenu original de l'équipe |
| `bld_garage_02_porte_corrigee.glb` | Garage de l'acte 1, porte sectionnelle | 4 572 | Vitoff22, équipe Vibe Valley | Contenu original de l'équipe |

Pipeline : `prototypes/acte1/build_assets.py` regénère la collection, `optimize_garage.py` produit le garage optimisé. Les `.blend` de travail restent dans `prototypes/acte1/` ; seuls les GLB validés rejoignent `game/assets/models/`.
