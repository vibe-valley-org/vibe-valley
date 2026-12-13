extends "res://tests/support/scene_tree_case.gd"
## Vérifie le socle `scene_tree_case.gd` : comptage des échecs et code de sortie.
##
## Le test intercepte `_exit()` pour observer le code de sortie sans arrêter le
## processus, puis conclut lui-même sur l'état observé.

var _captured_code := -1


func _exit(code: int) -> void:
    _captured_code = code


func run() -> void:
    expect(true, "succès non compté")
    expect(_failures == 0, "aucun échec après un succès")

    expect(false, "échec compté")
    expect(_failures == 1, "un seul échec après un échec")
    finish()
    expect(_captured_code == 1, "code de sortie 1 en cas d'échec")

    _failures = 0
    finish()
    expect(_captured_code == 0, "code de sortie 0 sans échec")

    quit(result_code())
