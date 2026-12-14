extends Node
## Test headless des cables : une liaison par rack, trajet au sol, paquets.

var _failures := 0


func _ready() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    add_child(main)
    var links: Node3D = main.get_node_or_null(^"PowerLinks")
    _check(links != null, "noeud PowerLinks absent de main.tscn")
    if links != null:
        await _test_links(links)

    if _failures > 0:
        push_error("test_power_links: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return
    print("test_power_links: cables OK")
    get_tree().quit(0)


func _test_links(links: Node3D) -> void:
    EventBus.placement_confirmed.emit(&"desk", Vector2i(2, 2))
    await get_tree().process_frame
    _check(links.get_link_count() == 0, "un cable existe sans rack")

    EventBus.placement_confirmed.emit(&"rack", Vector2i(6, 2))
    await get_tree().process_frame
    _check(links.get_link_count() == 1, "aucun cable entre le rack et le bureau")

    if links.get_link_count() == 0:
        return

    var points: PackedVector3Array = links.get_link_points(0)
    _check(points.size() >= 3, "le trace du cable est trop court")
    var highest := 0.0
    for point in points:
        highest = maxf(highest, point.y)
    _check(points[0].y > 0.0, "le cable passe sous le sol")
    _check(highest < 0.4, "le cable flotte trop haut")

    EventBus.placement_confirmed.emit(&"desk", Vector2i(2, 6))
    await get_tree().process_frame
    _check(links.get_link_count() == 2, "le second bureau n'est pas relie")


func _check(condition: bool, message: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("test_power_links: %s" % message)
