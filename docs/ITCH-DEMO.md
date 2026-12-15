# Vibe Valley · Brouillon itch.io

Conserver la visibilité **Draft**. Plateforme Windows x86-64, jeu téléchargeable, genre Simulation, langues français et anglais. Ne joindre que le ZIP validé à trois.

## FR

**Un garage, un rack GPU et une ambition démesurée.**

À vous de bâtir une entreprise de création de contenu IA. Installez vos premiers bureaux, assurez les livraisons et décrochez des contrats. Allez-vous sacrifier la qualité pour vendre plus de slops ? Gardez un œil sur votre réputation, vos agents et votre trésorerie pour atteindre Slop City et entrer en Bourse.

Décompressez l’archive et lancez VibeValley.exe. Choisissez votre langue dans Options. Utilisez la souris pour construire et Échap pour fermer un panneau ou mettre le jeu en pause.

## EN

**One garage, one GPU rack and wildly unrealistic ambitions.**

Build an AI content business from your garage. Set up desks, keep deliveries moving and land your first contracts. Will you trade quality for more slop? Watch your reputation, staff and cash as you grow into Slop City and take your company public.

Extract the archive and launch VibeValley.exe. Choose your language in Options. Use the mouse to build and press Escape to close a panel or pause.

## Préparation interne

1. Sur le commit retenu, installer Godot 4.7.2 avec ses modèles Windows et lancer `bash game/tests/run_all.sh`.
2. Depuis la racine, lancer `python tools/package_windows.py --godot godot4`. Le paramètre accepte aussi le chemin du binaire console Windows. L'export vérifie le pack de ressources puis le contenu effectivement embarqué dans `VibeValley.exe` avant de créer le ZIP. Avec `--audit-only`, seul le pack séparé est contrôlé. Le contrôle recherche les tests, certains fichiers sensibles et des signatures de clés connues. Compléter par une revue humaine du contenu.
3. Vérifier le SHA-256 de `builds/windows/VibeValley-Windows.zip` et extraire l’archive dans un dossier vide sur un PC Windows sans Godot. Vérifier les quatre notices, le démarrage hors ligne, l’absence du debug et des raccourcis temporaires puis suivre [le protocole](PLAYTEST-DEMO.md).
4. Renouveler les cinq captures du build retenu. Les [images de référence](media/playtest/) montrent la branche de démo antérieure aux nouvelles interfaces. Ordre proposé pour la galerie : boucle-acte-1, construction, contrats, sauvegardes, titre.
5. Conserver la fiche en brouillon. Reporter dans #21 le SHA Git, le SHA-256, le résultat Windows et les éventuels blocages. Ne pas annoncer de durée avant #46.
