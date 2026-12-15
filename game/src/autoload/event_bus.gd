extends Node
## Bus de signaux entre simulation, rendu et UI.
##
## Aucun appel direct entre les trois chantiers. Les payloads portent des clés
## i18n, jamais des phrases.

signal build_mode_requested(building_id: StringName)
signal build_mode_cancelled()
signal placement_confirmed(building_id: StringName, cell: Vector2i)
signal placement_rejected(reason: StringName)
signal building_placed(building_id: StringName, cell: Vector2i, level: int)
signal building_selected(building_id: StringName, cell: Vector2i)
signal building_deselected()
signal building_upgrade_requested(building_id: StringName, cell: Vector2i)
signal building_sleep_requested(building_id: StringName, cell: Vector2i, sleep: bool)
signal upgrade_rejected(reason: StringName)
signal building_upgraded(building_id: StringName, cell: Vector2i, level: int)

signal tick_advanced(tick: int)
signal resources_changed(snapshot: Dictionary)
## Une vente est visualisee dans le monde : le rendu l'emet, l'audio la joue.
signal slop_sold(revenue: int)

signal contract_offered(contract_id: StringName)
signal contract_accepted(contract_id: StringName)
signal contract_declined(contract_id: StringName)
signal contract_abandon_requested(contract_id: StringName)
signal contract_completed(contract_id: StringName, success: bool)

signal event_triggered(event_id: StringName)
signal event_choice_made(event_id: StringName, choice_id: StringName)
signal event_resolved(event_id: StringName, choice_id: StringName, applied: bool)

signal save_requested(slot: int)
signal game_saved(slot: int, success: bool)
signal load_requested(slot: int)
signal game_loaded(slot: int, success: bool)
## Émis quand un chargement échoue : raison machine et présence d'un backup.
signal load_failed(slot: int, reason: StringName, backup_available: bool)

signal new_run_requested(seed: int)
signal run_started(seed: int)
## Emis uniquement pour une run neuve, jamais au chargement d'une sauvegarde.
signal new_run_started(seed: int)
signal run_finished(victory: bool, stats: Dictionary)
signal free_mode_requested()
signal free_mode_started()

signal speed_changed(speed: float)
signal slop_meter_changed(value: int)
signal camera_orientation_changed(quarter_turns: int)
signal onboarding_replay_requested()
## Une carte d'histoire plein ecran s'ouvre ou se ferme.
signal story_shown(visible: bool)
