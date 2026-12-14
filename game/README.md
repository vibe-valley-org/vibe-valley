# Projet Godot

Projet Godot 4 de Vibe Valley, initialisé le jour 1 de la roadmap.

## Prérequis

- Godot 4.7.2 stable, édition standard (pas .NET). Le projet refuse de s'ouvrir avec une version mineure différente.
- Git et Git LFS.
- Windows 10 ou 11.

## Ouvrir et lancer

1. Ouvrir `game/project.godot` dans Godot.
2. Lancer avec F5, ou en ligne de commande : `godot --path game`.

Commandes en jeu :

- A et E tournent la caméra isométrique par paliers de 90°.
- ZQSD ou les flèches déplacent la caméra sur la carte.
- La molette zoome sur trois niveaux.
- Le clic droit glissé déplace la caméra à la souris.

Le premier import génère `data/translations.fr.translation` et `data/translations.en.translation` depuis `data/translations.csv`. Ces deux fichiers sont ignorés par Git. L'éditeur peut afficher une erreur de chargement au tout premier lancement : elle disparaît ensuite.

## Création du projet

Procédure de la création initiale, gardée pour référence. Sur une autre machine, cloner le dépôt et ouvrir `game/project.godot` suffit.

1. Télécharger Godot 4.x stable depuis le site officiel.
2. Lancer Godot, puis **New Project**.
3. Chemin : le dossier `game/` à la racine du dépôt cloné.
4. Nom : `Vibe Valley`.
5. Renderer : **Forward+**.
6. Version control : **Git**.
7. Créer le projet.

## Dossiers à créer

```text
game/
├── assets/
│   ├── 3d/buildings/
│   ├── 3d/props/
│   ├── 3d/characters/
│   ├── audio/music/
│   ├── audio/sfx/
│   ├── fonts/
│   ├── textures/
│   ├── ui/icons/
│   └── vfx/
├── data/
├── scenes/
└── src/
    ├── sim/
    ├── render/
    └── ui/
```

## Réglages du projet

Dans **Project Settings** :

- Display, Window, Size : 1920 x 1080.
- Display, Window, Stretch, Mode : `canvas_items`.
- Display, Window, Stretch, Aspect : `expand`.
- Display, Window, V-Sync : activé.
- Rendering, Textures, Default Texture Filter : `Nearest` pour le low-poly, ou `Linear` si les textures sont lissées.
- Rendering, Anti Aliasing, MSAA 3D : `2x`.
- Physics, Common, Physics Ticks per Second : 60.
- Application, Run, Main Scene : `res://scenes/main.tscn`.
- Application, Config, Name : `Vibe Valley`.
- Internationalization, Locale, Fallback : `en`.

La simulation tourne à 10 Hz via un `Timer`, indépendamment des physics ticks.

## Première scène

`scenes/main.tscn` doit contenir :

```text
Main (Node3D)
├── WorldEnvironment
├── DirectionalLight3D
├── CameraRig (Node3D)
│   └── Camera3D (orthogonal)
├── Grid (Node3D)
├── Buildings (Node3D)
├── Agents (Node3D)
└── HUD (CanvasLayer)
```

La caméra est orthogonale, inclinée à 35°, avec une rotation par paliers de 90°.

## Export Windows

1. Installer les templates d'export Godot 4.x.
2. **Project, Export, Add, Windows Desktop**.
3. Nom du binaire : `VibeValley.exe`.
4. Architecture : x86_64.
5. Mode d'embed : PCK embarqué.
6. Dossier de sortie : `builds/windows/`.
7. Tester sur une machine sans Godot.

## Tests headless

`game/tests/run_all.sh` lance toute la suite et sort avec un code non nul si un
test échoue.

```bash
bash game/tests/run_all.sh
```

Le script se place dans `game/`, découvre `tests/test_*.gd`,
`src/render/tests/test_*.gd` et `src/ui/tests/*.gd`, puis choisit le mode de
lancement d'après la première ligne du fichier : un test `extends Node` passe par
`tests/run_node_test.gd`, un test `extends SceneTree` se lance directement. La
dernière ligne affiche `RESULTAT: N/N OK`. Utilisable tel quel en CI.

`game/tests/check_rules.sh` vérifie les règles du dépôt sans lancer Godot :
tiret cadratin, tabulations, `print()` hors tests, `TODO` sans issue, `.uid`
manquants, autoloads autorisés, secrets ou artefacts versionnés, fichiers de
plus de 2 Mo.

```bash
bash game/tests/check_rules.sh
```

Les deux scripts tournent dans le workflow `.github/workflows/tests.yml`, qui
exige aussi un titre de pull request conventionnel.

## Conventions

- GDScript uniquement, 4 espaces, pas de tabulations.
- La simulation ne référence aucun noeud.
- Les données de gameplay sont des `Resource`.
- Les textes passent par l'i18n.
- Les assets sont notés dans `CREDITS.md`.

## Premier commit attendu

```text
tech: initialise le projet Godot et la structure de dossiers
```

## Notes

- Ne pas committer `.godot/`, `export/` ni `builds/`.
- Activer Git LFS avant d'importer les premiers `.glb`, `.png` et `.ogg`.
- Vérifier que le projet s'ouvre sur une autre machine avant de continuer.
