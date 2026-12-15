# Interfaces Vibe Valley

Statut : contrat de travail entre R1, R2 et R3. Version 1.0, 10 décembre 2026.

But : permettre aux trois chantiers de coder en parallèle sans appel direct entre UI, rendu et simulation. Toute communication passe par `EventBus`.

## 1. Propriété

| Élément | Propriétaire | Rôle |
|---|---|---|
| `GameState` | R2 | Wrapper mince autour de la simulation pure. Expose un snapshot en lecture seule. |
| `EventBus` | R2 | Signaux entre simulation, rendu et UI. Aucun appel direct entre les trois. |
| `SaveManager` | R2 | Sauvegarde versionnée, 3 slots, backup. R2 uniquement. |
| `SimState` | R2 | Classes pures, testables sans Godot. |
| `src/render/` | R1 | Caméra, grille, placement, vues des bâtiments. |
| `src/ui/` | R3 | HUD, menus, tooltips, i18n, carte d'empire. |

Fichiers :

- R1 : `game/project.godot`, `game/scenes/main.tscn`, `game/scenes/world/`, `game/src/render/`, `game/assets/3d/`, `game/assets/vfx/`, `game/assets/audio/`, `game/CREDITS.md`.
- R2 : `game/src/sim/`, `game/src/autoload/`, `game/data/buildings/`, `game/data/contracts/`, `game/data/events/`, `game/tests/`.
- R3 : `game/scenes/ui/`, `game/src/ui/`, `game/assets/ui/`, `game/assets/fonts/`, `game/translations/`, `game/data/text/`.
- Docs : `docs/`, `README.md`, `AGENTS.md`, via PR.

Un fichier, un propriétaire par jour. Un changement dans le dossier d'un autre passe par une PR avec la review du propriétaire du fichier.

## 2. Règles de flux

- UI vers simulation : `EventBus` uniquement. Pas de `GameState.set_cash` depuis l'UI.
- Simulation vers UI et rendu : `EventBus` uniquement. La simulation ne connaît aucun noeud.
- Rendu vers simulation : `EventBus` uniquement. Le rendu ne décide jamais d'un coût ou d'une production.
- Rendu vers UI : `EventBus` uniquement, pour les infos de sélection et de caméra.
- `GameState` est lu par R1 et R3, écrit par R2.
- `SaveManager` est appelé par R2 sur `save_requested` ou `load_requested`. R3 ne touche jamais aux fichiers de sauvegarde.
- Aucun texte affiché en dur. Les payloads portent des clés i18n, jamais des phrases.

## 3. Signaux

Tous les signaux sont définis dans `EventBus`. Les identifiants sont en anglais.

| Signal | Payload | Émetteur | Consommateurs | Quand |
|---|---|---|---|---|
| `build_mode_requested` | `building_id: StringName` | R3 | R1 | clic sur un bâtiment du panneau |
| `build_mode_cancelled` | aucun | R3 ou R1 | R1 | Échap, clic droit, annulation |
| `placement_confirmed` | `building_id: StringName, cell: Vector2i` | R1 | R2 | clic sur une case valide |
| `placement_rejected` | `reason: StringName` | R2 | R1, R3 | case occupée, hors carte, cash, acte verrouillé |
| `building_placed` | `building_id: StringName, cell: Vector2i, level: int` | R2 | R1, R3 | après validation et débit |
| `building_selected` | `building_id: StringName, cell: Vector2i` | R1 | R3 | survol ou clic sur un bâtiment |
| `building_deselected` | aucun | R1 | R3 | la souris quitte le bâtiment |
| `building_upgrade_requested` | `building_id: StringName, cell: Vector2i` | R1 ou R3 | R2 | prompt E ou panneau |
| `upgrade_rejected` | `reason: StringName` | R2 | R1, R3 | niveau max, cash, verrou |
| `building_upgraded` | `building_id: StringName, cell: Vector2i, level: int` | R2 | R1, R3 | après validation et débit |
| `tick_advanced` | `tick: int` | R2 | R1, R3 | 10 Hz |
| `resources_changed` | `snapshot: Dictionary` | R2 | R1, R3 | tick ou changement |
| `contract_offered` | `contract_id: StringName` | R2 | R3 | offres initiales, refresh ou fin de contrat |
| `contract_accepted` | `contract_id: StringName` | R3 | R2 | clic accepter |
| `contract_declined` | `contract_id: StringName` | R3 | R2 | clic refuser |
| `contract_abandon_requested` | `contract_id: StringName` | R3 | R2 | clic abandonner |
| `contract_completed` | `contract_id: StringName, success: bool` | R2 | R3 | réussite, échec ou abandon |
| `event_triggered` | `event_id: StringName` | R2 | R3 | event |
| `event_choice_made` | `event_id: StringName, choice_id: StringName` | R3 | R2 | choix dans la carte |
| `event_resolved` | `event_id: StringName, choice_id: StringName, applied: bool` | R2 | R3 | après application des effets ; `applied` est faux si aucun effet n'a été appliqué (protection ou cible absente) |
| `save_requested` | `slot: int` | R3 | R2 | menu ou sauvegarde auto |
| `game_saved` | `slot: int, success: bool` | R2 | R3 | après écriture |
| `load_requested` | `slot: int` | R3 | R2 | menu |
| `game_loaded` | `slot: int, success: bool` | R2 | R3 | après lecture |
| `load_failed` | `slot: int, reason: StringName, backup_available: bool` | R2 | R3 | chargement refusé : raison machine et présence d'un backup |
| `new_run_requested` | `seed: int` | R3 | R2 | écran titre |
| `run_started` | `seed: int` | R2 | R1, R3 | après reset |
| `run_finished` | `victory: bool, stats: Dictionary` | R2 | R3 | IPO, faillite ou shutdown |
| `free_mode_requested` | aucun | R3 | R2 | bouton « continuer en libre » de l'écran de fin |
| `free_mode_started` | aucun | R2 | R1, R3 | passage en mode libre accepté après une victoire |
| `speed_changed` | `speed: float` | R3 | R2 | 1x, 2x, 4x, pause |
| `slop_meter_changed` | `value: int` | R3 | R2 | slider 0 à 100 |
| `camera_orientation_changed` | `quarter_turns: int` | R1 | R3 | rotation A ou E, quarts comptés vers la droite |

Notes :

- `resources_changed` est émis à chaque tick ou changement réel. En pause, il est émis une fois au passage en pause, puis seulement sur changement.
- `speed_changed` et `slop_meter_changed` sont émis par R3. Exception : au reset d'une run, R2 les réémet pour resynchroniser R3.
- `run_started` permet aussi à R3 de relire `snapshot.speed` et `snapshot.slop_meter`.

## 4. Snapshot des ressources

`GameState.get_snapshot()` et `resources_changed(snapshot)` renvoient un `Dictionary` en lecture seule. Les clés sont stables.

| Clé | Type | Usage |
|---|---|---|
| `tick` | int | debug, animations |
| `act` | int | HUD, déblocages |
| `victory` | bool | HUD et fin de run, IPO atteinte |
| `finished` | bool | HUD et fin de run, défaite |
| `cash` | float | HUD |
| `commercial_revenue` | float | HUD et debug, recettes commerciales cumulées |
| `compute` | float | HUD, UC/min fournis |
| `hype` | float | HUD |
| `reputation` | float | HUD |
| `slopshare` | float | HUD et objectif |
| `cash_per_min` | float | HUD et debug, net par minute |
| `compute_per_min` | float | HUD et debug, UC/min fournis |
| `compute_consumed_per_min` | float | debug, UC/min consommés |
| `slop_per_min` | float | HUD et debug, slops/min produits |
| `demand_per_min` | float | debug, slops/min demandés |
| `sold_per_min` | float | HUD et debug, slops/min vendus |
| `waste_per_min` | float | debug, slops/min détruits |
| `price_per_unit` | float | debug, prix d'une unité |
| `revenue_per_min` | float | debug, recettes par minute |
| `upkeep_per_min` | float | debug, charges par minute |
| `quality` | float | debug, qualité courante |
| `slop_meter` | int | HUD |
| `speed` | float | HUD |
| `seed` | int | carte d'empire |
| `run_time_s` | float | HUD et stats |
| `compute_ratio` | float | debug, ratio compute fourni sur besoin, plafonné à 1 |
| `synergy_bonus` | float | debug, bonus d'adjacence total des bâtiments actifs |

Aucun consommateur ne modifie le dictionnaire. R3 formate les nombres, R1 utilise `act`, `speed` et `tick` pour les effets.

`GameState.get_buildings()` renvoie une copie du tableau des `BuildingInstance` de la run pour R1 et R3, avec `id`, `cell`, `footprint`, `level`, `active` et `burnout`. Le tableau et les instances sont en lecture seule : R1 et R3 ne doivent ni ajouter, ni retirer, ni modifier un bâtiment. R1 recharge les vues sur `run_started` et les met à jour sur `building_placed` et `building_upgraded`.

`GameState.get_purchase_cost(building_id)` renvoie le coût réel de la prochaine copie, inflation comprise. R1 l'affiche sur le ghost et R3 dans le panneau : ni l'un ni l'autre ne recalcule ce prix.

`GameState.get_contract_offers()` renvoie une copie des dictionnaires d'offres de contrat, avec `contract_id`, `quota`, `prime`, `locked`, `reason` et `data` (Resource `ContractData` partagée en lecture seule). `GameState.get_active_contract()` renvoie une copie du dictionnaire du contrat actif, avec `contract_id`, `quota`, `prime`, `progress`, `deadline_tick`, `remaining_ticks`, `quality_min` et `data`. R3 utilise `remaining_ticks` pour le compte à rebours et lit le reste sans le modifier.

`GameState.get_active_event()` renvoie une copie de l'event actif, avec `event_id`, `started_tick` et `data` (Resource `EventData` en lecture seule). `GameState.get_event_data(event_id)` renvoie une copie de l'`EventData` du catalogue, utile pour un event instantané déjà résolu. R3 lit les clés i18n et les choix sans modifier les Resources.

## 5. Flux de construction

1. R3 émet `build_mode_requested(building_id)`.
2. R1 entre en mode placement et affiche le ghost.
3. R1 émet `placement_confirmed(building_id, cell)` sur une case valide.
4. R2 vérifie : case libre, dans la carte, acte débloqué, cash suffisant.
5. R2 débite le cash, crée le bâtiment, puis émet `building_placed` et `resources_changed`.
6. R1 crée la vue sur `building_placed`. R3 met à jour le HUD sur `resources_changed`.
7. Si R2 refuse, il émet `placement_rejected(reason)` et ne débite rien.

Raisons : `occupied`, `out_of_bounds`, `not_enough_cash`, `act_locked`, `locked`.
`locked` couvre un identifiant inconnu, le plafond de bâtiments de l'acte, l'unicité et la réputation insuffisante.
R3 traduit la raison avec une clé i18n, par exemple `ui.reason.occupied`.

Amélioration :

1. R1 ou R3 émet `building_upgrade_requested`.
2. R2 vérifie le niveau, le cash et le verrou.
3. R2 débite, appelle `SimState.upgrade_building(cell)`, émet `building_upgraded` ou `upgrade_rejected`.
4. R1 met à jour la vue. R3 met à jour le HUD.

Veille : `GameState.set_building_active(cell, active)` met le bâtiment en veille ou le réveille et émet `resources_changed`. Le signal UI viendra avec le panneau bâtiments #17.

## 6. Flux contrats et events

Contrats :

1. R2 émet `contract_offered(contract_id)` pour chaque offre.
2. R3 affiche les cartes avec `GameState.get_contract_offers()`.
3. R3 émet `contract_accepted` ou `contract_declined`.
4. R2 démarre ou retire le contrat.
5. R2 émet `contract_completed(contract_id, success)`.
6. R3 affiche le toast et met à jour le HUD via `resources_changed`.

Abandon : R3 émet `contract_abandon_requested(contract_id)`, R2 applique la pénalité et émet `contract_completed(contract_id, false)`.

Après une réussite, un échec ou un abandon, R2 rafraîchit les trois offres et les réémet.

Les contrats ne sont pas encore sauvegardés en v1. #45 les ajoute en v2.

Events :

1. R2 émet `event_triggered(event_id)`.
2. R3 lit `GameState.get_active_event()` ou `GameState.get_event_data(event_id)` et affiche la carte et les choix.
3. R3 émet `event_choice_made(event_id, choice_id)`.
4. R2 applique les effets et émet `event_resolved(event_id, choice_id, applied)`.
5. R3 ferme la carte et met à jour le HUD via `resources_changed`.

Un event sans choix est résolu dans le tick avec `choice_id = auto`. Si l'event a des choix et que `EconomyProfile.choice_events_enabled` est vrai, R2 suspend le tick et les contrats jusqu'à `event_choice_made`. Le profil de démo active les choix avec la carte #55. Les tests sans interface les désactivent explicitement. `applied` vaut `false` quand aucun effet n'a été appliqué, par exemple quand les protections ont bloqué l'event ou qu'aucun bureau actif n'était disponible.

Les events ne sont pas encore sauvegardés en v1. #45 les ajoute en v2.

## 7. Flux sauvegarde et run

Sauvegarde :

1. R3 émet `save_requested(slot)` ou `load_requested(slot)`.
2. R2 appelle `SaveManager`.
3. R2 émet `game_saved` ou `game_loaded` avec le succès.
4. Sur un chargement refusé, R2 émet aussi `load_failed(slot, reason, backup_available)` : R3 traduit `reason` et propose le backup si `backup_available`.
5. R3 affiche un toast. R3 ne lit jamais le fichier.

Run :

1. R3 émet `new_run_requested(seed)`.
2. R2 réinitialise la simulation et émet `run_started(seed)`.
3. R1 vide les vues. R3 vide le HUD et affiche le seed.
4. R2 émet `run_finished(victory, stats)` à l'IPO, à la faillite ou au shutdown.
5. R3 affiche la carte d'empire et le post-mortem.
6. Optionnel, après une victoire : R3 émet `free_mode_requested`, R2 appelle `GameState.enter_free_mode()`, émet `free_mode_started` et lève le gel.

`stats` : `seed`, `act`, `cash`, `commercial_revenue`, `reputation`, `slopshare`, `run_time_s`, `buildings`, `agents`, `victory`.

Après une victoire, `victory` passe à vrai et le tick s'arrête : `finished` reste faux, `run_finished` n'est émis qu'une fois et toutes les entrées joueur sont ignorées (placement, amélioration, contrats, slop meter). Le mode libre n'est disponible que sur action explicite : `GameState.enter_free_mode()` renvoie vrai, le tick et les entrées repartent, `is_run_over()` reste vrai pour l'écran de fin. Un second appel renvoie faux et n'émet pas `free_mode_started`. Après une défaite, `finished` passe à vrai, le tick s'arrête et le mode libre est refusé.

## 8. Données de gameplay

Les données vivent dans des `Resource` sous `game/data/`, écrites par R2.

`BuildingData` :

- `id: StringName`
- `i18n_key: StringName`
- `view_id: StringName`
- `cost: int`
- `base_production: float`
- `production_kind: String`, une valeur de `none`, `slop`, `compute`, `hub`, `quality`, `reputation`, `synergy`
- `compute_consumption: float`
- `upkeep_per_min: float`
- `unlock_act: int`
- `unlock_revenue: float`
- `unlock_reputation: float`
- `max_level: int`, plafond absolu. Le plafond par acte (2, 4, 5) est appliqué par la progression.
- `footprint: Vector2i`
- `synergy_tags: Array[StringName]`
- `synergy_target: StringName`
- `synergy_bonus: float`
- `synergy_max_count: int`, nombre maximum de voisins de ce type comptés pour un même receveur. Le bonus est plafonné par receveur et par type de source, deux voisins maximum.
- `is_unique: bool`

`BuildingInstance` (runtime, `RefCounted`) :

- `id: StringName`, `cell: Vector2i`, `footprint: Vector2i`, `level: int`, `active: bool`, `burnout: bool`.

`BuildingLibrary` :

- `buildings: Array[BuildingData]`, liste ordonnée pour le panneau de construction et les vues.
- `get_by_id(id: StringName) -> BuildingData`.

`EconomyProfile` :

- `id: StringName`
- `economy_version: String`
- `map_size: Vector2i`
- `price_base`, `market_size`, `ipo_share`, `ipo_min_reputation`
- `demand_by_act: Array[float]`
- `quality_base`, `quality_slope`, `studio_quality_bonus`, `studio_quality_cap`
- `volume_intercept`, `volume_slope`
- `price_quality_intercept`, `price_quality_divisor`
- `demand_hype_slope`, `demand_reputation_intercept`, `demand_reputation_divisor`
- `hype_half_life_seconds`, `hype_per_unit`
- `reputation_quality_center`, `reputation_quality_divisor`
- `production_growth`, `upkeep_growth`, `upgrade_cost_growth`
- `building_caps: Array[int]`, `max_levels: Array[int]`
- `act2_revenue`, `act3_revenue`, `act3_min_reputation`
- `inflation`, `fail_negative_cash_seconds`, `fail_zero_reputation_seconds`
- `event_gravity`, gravité des réductions et des amendes
- `choice_events_enabled: bool`, autorise le tirage des events à choix. Faux tant que #55 n'est pas livrée.

`Economy` :

- `Economy.new(profile: EconomyProfile, library: BuildingLibrary)`.
- Fonctions pures : compute, qualité, prix, demande, ventes, déchets, hype, réputation, slopshare, IPO, coûts et synergie. Aucun noeud Godot.

`ContractData` :

- `id: StringName`, `i18n_key: StringName`, `slot: int`
- `act_min: int`, `duration_s: float`, `fraction: float`
- `min_quality: float`, `min_reputation: float`, `max_reputation: float`, `min_hype: float`
- `bonus_rate: float`, `hype_reward: float`, `reputation_success: float`, `reputation_failure: float`
- `is_available(act, reputation, hype) -> bool` et `locked_reason(...) -> StringName`.

`ContractLibrary` :

- `contracts: Array[ContractData]`
- `get_by_id(id: StringName) -> ContractData`.
- `get_by_slot(slot: int) -> Array[ContractData]`, dans l'ordre de priorité du slot.

`ContractManager` :

- Cycle de vie pur, sans noeud ni signal.
- `offers` : trois offres avec `contract_id`, `quota`, `prime`, `locked` et `reason`.
- `active` : un seul contrat actif, quota, prime, progression, échéance et qualité minimale.
- `accept`, `decline`, `abandon`, `advance`, `refresh_offers`, `reference_rate`.
- `accept` revalide les conditions H et R à l'acceptation, pas seulement au refresh.
- `advance` renvoie les résultats de réussite ou d'échec ; `GameState` applique les effets et émet les signaux.
- `abandon` renvoie le même type de résultat qu'un échec, avec `abandoned: true`.

`EventEffect` :

- `kind: String`, une valeur de `none`, `production_multiplier`, `compute_multiplier`, `demand_multiplier`, `quality_bonus`, `hype`, `reputation`, `fine`, `subsidy`, `burnout`.
- `value: float`, `duration_s: float`.
- `condition_kind: String`, une valeur de `none`, `reputation_below`, `reputation_below_without_pr2`, avec `condition_value: float`.

`EventChoice` :

- `id: StringName`, `i18n_key: StringName`, `effects: Array[EventEffect]`.

`EventData` :

- `id: StringName`, `i18n_key: StringName`, `effects: Array[EventEffect]`, `choices: Array[EventChoice]`.
- `has_choices() -> bool`.

`EventLibrary` :

- `events: Array[EventData]`, `get_by_id(id: StringName) -> EventData`.

`EventManager` :

- Cycle de vie pur, sans noeud ni signal.
- Cadence : premier event à 180 s, puis un toutes les 120 à 180 s, jamais le même deux fois de suite. Les events à choix sont exclus du tirage tant que `choice_events_enabled` est faux.
- Gravité : `EconomyProfile.event_gravity` s'applique aux multiplicateurs inférieurs à 1 et aux amendes, pas aux bonus.
- `trigger`, `advance`, `choose`, `get_modifiers`, `get_active_event`, `is_waiting`.
- `advance` et `choose` renvoient les résultats ; `GameState` applique les effets et émet les signaux.

R3 peut lire ces Resources pour afficher les coûts et les effets, mais ne les modifie pas. R1 lit `view_id` pour choisir la scène visuelle. Les textes sont des clés i18n, jamais des phrases.

## 9. i18n

- Fichier : `game/data/translations.csv`, colonnes `key,fr,en`.
- FR par défaut, EN en fallback.
- Domaines : `ui.*`, `building.*`, `contract.*`, `event.*`, `tutorial.*`.
- Les raisons de refus sont des clés : `ui.reason.occupied`, `ui.reason.out_of_bounds`, `ui.reason.not_enough_cash`, `ui.reason.act_locked`, `ui.reason.max_level`.
- Aucun texte en dur dans les scènes, les scripts ou les Resources.

## 10. Sauvegarde

- `version: int` dans chaque sauvegarde. Version actuelle : 2.
- 3 slots, un fichier `slot_N.json` par slot, plus un backup `slot_N.json.bak`.
- Écriture dans `slot_N.json.tmp`, puis renommage sur le principal. Le principal n'est pas supprimé avant le renommage : si celui-ci échoue, l'ancien principal reste en place. Un `.tmp` orphelin est supprimé avant une nouvelle écriture.
- Le backup n'est remplacé que si le principal est valide. Un principal corrompu ne remplace jamais le backup sain.
- La v3 ajoute dans `state` les soldes finis `pending_cash` et `wave_amount`, le compteur entier positif ou nul `wave_serial` et la position entière `wave_progress` de 0 à 49. La migration depuis la v2 initialise uniquement les valeurs absentes à zéro.
- Migration par version dans `SaveManager` : table de migrations appliquée en boucle jusqu'à `SAVE_VERSION`, à l'identique pour `load_slot` et `load_backup`. Une version source inconnue ou une migration qui casse le format renvoie `migration_failed`, une version supérieure renvoie `version_too_recent`. La v1 est migrée vers la v2 avec bâtiments, contrats et événements vides. Toute modification de schéma de `SimState` bump `SAVE_VERSION` et ajoute une migration.
- Chaque sauvegarde porte `profile` et `economy_version`. Un profil ou une version économique différente renvoie `economy_mismatch`.
- Pas d'écrasement silencieux d'un fichier corrompu : `load_slot` renvoie `corrupted` et `backup_available`, `load_backup` recharge le backup. Tout JSON lisible à version connue est copié en `.bak`, même une version antérieure.
- L'écriture passe par un `.tmp` vérifié après écriture et après fermeture ; si le renommage échoue, le `.tmp` est supprimé et `save` renvoie `io_error`.
- `slot_info` valide l'état avec `SimState.validate_save_data` : un JSON valide mais incohérent ressort `corrupted: true`, jamais avec des valeurs inventées.
- Si le principal manque mais qu'un backup existe, `load_slot` renvoie `no_save` avec `backup_available`. `slot_info` expose aussi `backup_available`.
- API : `save(slot)`, `load_slot(slot)`, `load_backup(slot)`, `has_save(slot)`, `slot_info(slot)`.
- Raisons : `invalid_slot`, `no_save`, `corrupted`, `version_too_recent`, `economy_mismatch`, `migration_failed`, `no_backup`, `io_error`, `run_finished`. Elles sont transmises à R3 par `load_failed`.
- Une run terminée, gagnée ou perdue, ne peut plus être sauvegardée : `save` renvoie `run_finished`.
- Le mode libre n'est pas sauvegardé : une run gagnée reste terminée pour la sauvegarde, le mode libre repart de l'action du joueur sur l'écran de fin.
- Les horloges des contrats et des events repartent du `tick` rechargé : contrats et events ne se rejouent pas les premiers 1200 ou 1800 ticks déjà écoulés.
- Un slot invalide renvoie `invalid_slot` sans émettre `game_saved` ni `game_loaded` : ces signaux ne sortent que pour une tentative réelle.
- `GameState.get_save_data()` et `GameState.load_save_data(data)` sérialisent et restaurent l'état de simulation. Le seed est stocké en chaîne pour rester exact au-delà de 2^53.
- La v2 (#45) conserve les bâtiments, les compteurs d'achat, les contrats et les événements. `GameState.get_full_save_data()` et `GameState.load_full_save_data(data)` gèrent ce format.
- R2 seul écrit et lit les fichiers. R3 affiche l'état et les toasts.

## 11. Qualité et conventions

- `src/sim/` ne référence aucun noeud Godot. `SimState` est un `RefCounted`.
- `GameState` est un wrapper mince, pas le lieu des formules.
- Signaux au passé, identifiants en anglais, commentaires et docs en français.
- 4 espaces, pas de tabulations. Constantes en `UPPER_SNAKE_CASE`, privés préfixés `_`.
- Pas de `print()` en production, `push_warning` ou logger.
- La simulation tourne à 10 Hz. Le HUD se met à jour sur `resources_changed`, pas à chaque frame.
- Pas de `_process()` inutile.
- Grille de 2 m, `map_size` cases issues de `EconomyProfile`, centrées sur l'origine. La case (0, 0) est au nord-ouest, x vers l'est, y vers le sud. `GridMath` (R1) fait les conversions ; la simulation ne manipule que des `Vector2i`.
- Le rendu pré-vérifie quatre raisons avant d'émettre `placement_confirmed` : `out_of_bounds`, `occupied`, `act_locked`, `not_enough_cash`. La simulation reste l'autorité et garde le dernier mot via `placement_rejected`.

## 12. Changement d'interface

- Toute modification de signal, payload ou clé de snapshot passe par une PR sur `docs/INTERFACES.md`, relue par les deux autres.
- Pas de renommage silencieux.
- Un nouveau signal doit avoir un émetteur, au moins un consommateur, un payload documenté et un test manuel ou headless.
- Une interface est terminée quand elle est documentée ici, implémentée par le propriétaire, consommée par les autres et vérifiée dans une PR.
- Addition compatible : `compute_ratio` et `synergy_bonus` sont ajoutées au snapshot le 13 décembre 2026 sans retirer ni renommer aucune clé. L'overlay de debug les lit au lieu de recalculer les formules, et ne dépend plus de l'adjacence réelle des bâtiments.

## 13. Tests

- R2 : tests headless `test_building_data`, `test_sim_state`, `test_game_state`, `test_building_inventory`, `test_economy` et `test_economy_loop`. Les cas ECO du pack économique servent de base.
- R2 : tests de sauvegarde `test_save_manager` et `test_save_manager_v2`, lancés comme scènes headless.
- R2 : overlay de debug `F3`, taux réels de la run et multiplicateurs.
- R2 : tests des contrats `test_contracts` et `test_contract_runtime`.
- R2 : test de progression `test_progression_act2`.
- R2 : test des events `test_events`.
- R2 : test de progression `test_progression_act3`.
- R2 : test du mode libre `test_free_mode`.
- R2 : les tests qui étendent `Node` ne se lancent pas avec `--script` direct. Les exécuter via `godot4 --headless --path game --script res://tests/run_node_test.gd -- res://tests/test_building_inventory.gd`.
- R1 : test manuel de la caméra, de la grille, du ghost, des placements et des refus.
- R1 : test headless `test_grid_placement`, conversions et bornes de la grille, règles de placement, chargement de la scène principale.
- R1 : raccourci de debug temporaire, touches 1 à 9 pour entrer en mode placement en attendant le panneau bâtiments #17.
- R3 : test manuel du HUD, des panneaux, des toasts, de l'i18n et des raisons de refus.
- Test d'intégration : un bâtiment placé par R3 et R1 apparaît dans R2, débite le cash, puis met à jour le HUD et la vue sans appel direct.
