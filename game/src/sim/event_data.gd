class_name EventData
extends Resource
## Modèle d'un event du profil A.

@export var id: StringName = &""
@export var i18n_key: StringName = &""
@export var effects: Array[EventEffect] = []
@export var choices: Array[EventChoice] = []


func has_choices() -> bool:
    return not choices.is_empty()
