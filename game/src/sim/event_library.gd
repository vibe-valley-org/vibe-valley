class_name EventLibrary
extends Resource
## Liste des events du profil A.

@export var events: Array[EventData] = []


func get_by_id(id: StringName) -> EventData:
    for event in events:
        if event.id == id:
            return event
    return null
