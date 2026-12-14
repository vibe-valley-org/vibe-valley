# HUD des ressources, issue #16

Le HUD existant de #24 est complÃ©tÃ©, sans deuxiÃ¨me scÃ¨ne ni simulation.
`EventBus.resources_changed(snapshot)` alimente `update_resources(snapshot)`.
Le bus est recherchÃ© au dÃ©marrage ; `bind_resources(source)` permet aussi une liaison explicite.
Sans snapshot, les valeurs restent en attente. Aucun revenu fictif n'est gÃ©nÃ©rÃ©.

Contrat de donnÃ©es de `docs/INTERFACES.md` : dictionnaire de nombres finis
`cash`, `compute` (UC/min fournis), `hype`, `reputation`, `slopshare` (0 Ã  100).
`compute_consumed_per_min` est affichÃ© si fourni. Un snapshot partiel conserve les autres valeurs.
Les champs inconnus ou invalides sont ignorÃ©s. Les valeurs sont affichÃ©es, jamais recalculÃ©es.

Le CSV existant `data/translations.csv` reste la source unique des textes du HUD.
Le HUD utilise cinq cartes claires, des accents vifs, des coins arrondis et des icÃ´nes SVG originales.
La police Bricolage Grotesque est embarquÃ©e avec sa licence OFL. Les alertes affichent aussi Â« ! Â».
FR par dÃ©faut, EN en fallback. La modification de `project.godot` se limite Ã  ces rÃ©glages.
Les scÃ¨nes et la camÃ©ra de Mattia sont conservÃ©es. Relecture R1 requise pour l'intÃ©gration.

Tests, depuis la racine : importer avec `godot --headless --editor --path game --quit`,
puis `godot --headless --path game --script res://src/ui/tests/hud_smoke.gd`.
Le test utilise un bus factice ; le branchement sur la simulation rÃ©elle dÃ©pend de #8.

Simulation : issue #8, implémentation dans la PR #32. Review du propriétaire R1 requise avant fusion pour project.godot et CREDITS.md.

## Ce que dit chaque chiffre, ajout de décembre 2026

Le HUD seul ne suffit pas : il donne des valeurs, pas des causes. Trois ajouts
couvrent ce manque, sans changer le contrat de données.

- `src/ui/chain_panel.gd` affiche quatre débits (bureaux, hub, compute, marché)
  et une phrase de diagnostic qui nomme le goulot dominant. Il ne calcule rien :
  il lit `slop_per_min`, `sold_per_min`, `waste_per_min`, `demand_per_min`,
  `compute_per_min` et `compute_consumed_per_min`, puis compte les bâtiments.
- Le panneau de construction donne pour chaque bâtiment son rôle en une phrase
  et son couple entrée / sortie, au lieu d'une seule ligne d'effet.
- Le Slop Meter n'est plus nommé « Volume ». Il affiche plus de volume à gauche,
  plus de qualité à droite, et un aperçu chiffré du réglage courant fourni par
  `GameState.get_meter_preview`, qui appelle `Economy`.

Le tutoriel suit le même principe : chaque étape dit pourquoi elle existe, pas
seulement ce qu'il faut cliquer. Les textes sont dans `data/translations.csv`,
clés `chain.*`, `build_panel.role.*`, `build_panel.out.*`, `menu.slop_*` et
`onboarding.step.*`.
