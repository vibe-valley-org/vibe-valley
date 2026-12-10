class_name BuildingLibrary
extends Resource
## Liste ordonnée des bâtiments pour le panneau de construction et les vues.
##
## Évite à R1 et R3 de scanner `game/data/buildings/` à la main.

@export var buildings: Array[BuildingData] = []


func get_by_id(id: StringName) -> BuildingData:
    for building in buildings:
        if building.id == id:
            return building
    return null
