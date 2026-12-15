# Vibe Valley : prototypes 3D de l’acte 1

Cette archive conserve les sources Blender, scripts de génération et exports de travail prévus par [D-047 et D-048](../../docs/DECISIONS.md). Les GLB du garage, du carton et de l’agent capsule sont repris dans le jeu par la [PR #119](https://github.com/vibe-valley-org/vibe-valley/pull/119). Les exports du bureau, du rack, du hub et du bean bag restent des références de travail. Le jeu utilise leurs modèles procéduraux pour la démo.

La collection Blender regroupe quatre bâtiments (bureau, rack, hub, bean bag), une capsule agent avec chapeau et un carton. Les bâtiments ont un socle de 3,8 × 3,8 m pour deux cases de 2 m. La capsule repose au sol. Les exports utilisent des couleurs de sommets (Cloud, beige, Ink, Gold et Lime) et un matériau mat par modèle.

Le garage conserve l’ouverture sectionnelle du V2. Son emprise est de 3,78 × 3,78 m. Le GLB passe de 5 320 à 4 572 triangles, de 52 à 7 maillages et de cinq à un matériau. La structure est fusionnée et les sections mobiles sont synchronisées dans le clip garage_door.

## Vérification

Les sept GLB s’importent sous Godot 4.7.2. Les données de couleur et le clip `garage_door` sont présents. Les réglages d’import du jeu et les crédits des modèles intégrés sont suivis dans la #119 et dans [le registre des assets du jeu](../../game/CREDITS.md). Les aperçus PNG sont des rendus de contrôle Blender.

build_assets.py régénère la collection, ses exports et l’aperçu à partir de la scène par défaut. optimize_garage.py prend comme entrée le garage Blender V2 du commit ecb10ce et remplace ce fichier et son GLB dans le dossier de travail. Utiliser une copie du V2 pour relancer le script.

Ces modèles sont des créations originales de l’équipe, sans ressources externes. Le suivi du décor et de sa mise en place en jeu est dans l’[issue #14](https://github.com/vibe-valley-org/vibe-valley/issues/14).
