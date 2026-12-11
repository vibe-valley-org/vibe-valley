# Vibe Valley : prototypes 3D de l’acte 1

La collection Blender regroupe quatre bâtiments (bureau, rack, hub, bean bag), une capsule agent avec chapeau et un carton. Les bâtiments ont un socle de 3,8 × 3,8 m pour deux cases de 2 m. La capsule repose au sol. Les exports utilisent des couleurs de sommets (Cloud, beige, Ink, Gold et Lime) et un matériau mat par modèle.

Le garage conserve l’ouverture sectionnelle du V2. Son emprise est de 3,78 × 3,78 m. Le GLB passe de 5 320 à 4 572 triangles, de 52 à 7 maillages et de cinq à un matériau. La structure est fusionnée et les sections mobiles sont synchronisées dans le clip garage_door.

## Vérification

Les sept GLB s’importent sous Godot 4.7.2. Les données de couleur et le clip garage_door sont présents. Au moment de l’intégration, activer vertex_color_use_as_albedo sur le matériau et vérifier visuellement la palette, l’orientation et le placement dans la scène de jeu. Les aperçus PNG sont des rendus de contrôle Blender.

build_assets.py régénère la collection, ses exports et l’aperçu à partir de la scène par défaut. optimize_garage.py prend comme entrée le garage Blender V2 du commit ecb10ce et remplace ce fichier et son GLB dans le dossier de travail. Utiliser une copie du V2 pour relancer le script.

Ces modèles originaux sont une proposition de direction artistique, sans ressources externes. L’intégration et le stockage des sources et GLB restent à valider avec Mattia. L’issue #14 prévoit un pack CC0 et doit être mise à jour par l’équipe si elle retient ce pipeline.
