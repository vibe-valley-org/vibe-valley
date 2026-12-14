extends SceneTree
## Lance un test R2 qui étend `Node`, hors scène principale.
##
## Utilisation :
## godot4 --headless --path game --script res://tests/run_node_test.gd -- res://tests/test_building_inventory.gd
##
## Le test appelé doit se terminer lui-même avec `get_tree().quit(code)`.

func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        push_error("run_node_test: chemin du test manquant")
        quit(2)
        return
    var script: Script = load(args[0])
    if script == null:
        push_error("run_node_test: script introuvable %s" % args[0])
        quit(2)
        return
    var test: Object = script.new()
    if not test is Node:
        push_error("run_node_test: le script doit étendre Node")
        quit(2)
        return
    root.add_child(test as Node)
