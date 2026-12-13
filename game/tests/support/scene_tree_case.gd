extends SceneTree
## Base des tests headless qui n'ont pas besoin des autoloads.
##
## Un test hérite de ce script, surcharge `run()` et appelle `expect()` pour
## chaque vérification, puis `finish()` pour conclure. Exemple :
##
##     extends "res://tests/support/scene_tree_case.gd"
##
##     func run() -> void:
##         expect(1 + 1 == 2, "addition")
##         finish()
##
## `run()` est appelé en différé pour laisser le SceneTree s'initialiser
## complètement avant le test.

var _failures := 0


func _initialize() -> void:
    run.call_deferred()


func run() -> void:
    push_error("%s: run() doit être surchargé" % test_name())
    finish()


func expect(condition: bool, label: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("%s: %s" % [test_name(), label])


func finish() -> void:
    if _failures > 0:
        print("%s: %d échec(s)" % [test_name(), _failures])
    else:
        print("%s: OK" % test_name())
    _exit(result_code())


## Code de sortie attendu pour le nombre d'échecs courant.
func result_code() -> int:
    return 0 if _failures == 0 else 1


## Nom affiché dans le résumé, déduit du fichier qui porte le test.
func test_name() -> String:
    return get_script().resource_path.get_file().get_basename()


## Point de sortie isolé pour que le test du socle puisse l'intercepter.
func _exit(code: int) -> void:
    quit(code)
