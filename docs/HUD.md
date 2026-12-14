# HUD des ressources, issue #16

Le HUD existant de #24 est complété, sans deuxième scène ni simulation.
`EventBus.resources_changed(snapshot)` alimente `update_resources(snapshot)`.
Le bus est recherché au démarrage ; `bind_resources(source)` permet aussi une liaison explicite.
Sans snapshot, les valeurs restent en attente. Aucun revenu fictif n'est généré.
Une carte absente du snapshot n'affiche ni valeur ni alerte.

Contrat de données de `docs/INTERFACES.md` : dictionnaire de nombres finis
`cash`, `compute` (UC/min fournis), `hype`, `reputation`, `slopshare` (0 à 100).
`compute_consumed_per_min` est affiché si fourni. Un snapshot partiel conserve les autres valeurs.
Les champs inconnus ou invalides sont ignorés. Les valeurs sont affichées, jamais recalculées.

Le CSV existant `data/translations.csv` reste la source unique des textes du HUD.
Le HUD utilise cinq cartes claires, des accents vifs, des coins arrondis et des icônes SVG originales.
Les polices embarquées sont Inter pour les libellés et JetBrains Mono pour les valeurs, toutes deux sous licence OFL.
Les alertes affichent aussi « ! ».

Les nombres suivent la locale et une seule échelle compacte, la plus grande applicable : `k` à partir de 10 000, `M` à partir d'un million, `Md` à partir d'un milliard.
Chaque ressource garde ses décimales : deux pour la trésorerie, une pour les autres.
Au-delà de 10^15, la valeur garde tous ses chiffres, groupés selon la locale.
La locale suit le système, avec l'anglais en fallback ; `project.godot` ne force aucune langue.

Les scènes et la caméra de Mattia sont conservées. Relecture R1 requise pour l'intégration.

Tests, depuis la racine : importer avec `godot --headless --editor --path game --quit`,
puis `godot --headless --path game --script res://src/ui/tests/hud_smoke.gd`.
Le test utilise un bus factice ; le branchement sur la simulation réelle dépend de #8.
`godot --headless --path game --script res://tests/test_translations.gd` vérifie que le CSV couvre les données et le HUD.

Simulation : issue #8, implémentation dans la PR #32. Review du propriétaire R1 requise avant fusion pour project.godot et CREDITS.md.
