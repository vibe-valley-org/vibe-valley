# HUD des ressources, issue #16

Le HUD existant de #24 est complété, sans deuxième scène ni simulation.
`EventBus.resources_changed(snapshot)` alimente `update_resources(snapshot)`.
Le bus est recherché au démarrage ; `bind_resources(source)` permet aussi une liaison explicite.
Sans snapshot, les valeurs restent en attente. Aucun revenu fictif n'est généré.

Contrat de données de `docs/INTERFACES.md` : dictionnaire de nombres finis
`cash`, `compute` (UC/min fournis), `hype`, `reputation`, `slopshare` (0 à 100).
`compute_consumed_per_min` est affiché si fourni. Un snapshot partiel conserve les autres valeurs.
Les champs inconnus ou invalides sont ignorés. Les valeurs sont affichées, jamais recalculées.

Le CSV existant `data/translations.csv` reste la source unique des textes du HUD.
Le HUD utilise cinq cartes claires, des accents vifs, des coins arrondis et des icônes SVG dérivées de Lucide.
Inter est utilisée pour les libellés et JetBrains Mono pour les valeurs, avec leurs licences OFL. Les alertes affichent aussi « ! ».
FR par défaut, EN en fallback. La modification de `project.godot` se limite à ces réglages.
Les scènes et la caméra de Mattia sont conservées. Relecture R1 requise pour l'intégration.

Tests, depuis la racine : importer avec `godot --headless --editor --path game --quit`,
puis `godot --headless --path game --script res://src/ui/tests/hud_smoke.gd`.
Le test utilise un bus factice ; le branchement sur la simulation réelle dépend de #8.

Simulation : issue #8, implémentation dans la PR #32. Review du propriétaire R1 requise avant fusion pour project.godot et CREDITS.md.
