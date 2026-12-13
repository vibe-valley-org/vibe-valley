extends SceneTree
## Test du HUD avec un émetteur factice, sans implémenter la simulation R2.

class FakeSource extends Node:
    signal resources_changed(snapshot: Dictionary)

const NNBSP := "\u202f" # espace fine insécable du séparateur de milliers français

var _failures := 0

func _initialize() -> void:
    _run.call_deferred()

func _check(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error(message)


func _check_number(hud: Node, value: float, decimals: int, expected: String) -> void:
    var actual: String = hud._number(value, decimals)
    _check(actual == expected, "Nombre %s attendu pour %s, obtenu %s" % [expected, value, actual])


func _check_numbers(hud: Node) -> void:
    var cases := [
        [9999.0, "9" + NNBSP + "999,00", "9" + NNBSP + "999,0"],
        [10000.0, "10,00 k", "10,0 k"],
        [1e6, "1,00 M", "1,0 M"],
        [1e9, "1,00 Md", "1,0 Md"],
        [1e13, "10" + NNBSP + "000,00 Md", "10" + NNBSP + "000,0 Md"],
        [1e15, "1" + NNBSP + "000" + NNBSP + "000" + NNBSP + "000" + NNBSP + "000" + NNBSP + "000,00",
            "1" + NNBSP + "000" + NNBSP + "000" + NNBSP + "000" + NNBSP + "000" + NNBSP + "000,0"],
    ]
    for entry in cases:
        _check_number(hud, entry[0], 2, entry[1])
        _check_number(hud, entry[0], 1, entry[2])

## Vrai si le HUD écoute ce bus, quel que soit le nombre d'autres abonnés.
func _is_bound(source: Node, hud: Node) -> bool:
    for connection in source.get_signal_connection_list(&"resources_changed"):
        if connection["callable"] == Callable(hud, &"update_resources"):
            return true
    return false


func _label(row: Node, index: int) -> Label:
    return row.get_child(index).get_node("Padding/Stack/Value") as Label

func _run() -> void:
    root.size = Vector2i(1280, 720)
    root.content_scale_size = Vector2i(1280, 720)
    var bus := FakeSource.new()
    bus.name = "FakeSource"
    root.add_child(bus)
    var main := load("res://scenes/main.tscn").instantiate() as Node
    root.add_child(main)
    await process_frame
    var hud := main.get_node_or_null("HUD")
    if hud == null:
        push_error("HUD scene did not load")
        quit(1)
        return
    var row := hud.get_node("TopBar/Margin/Resources")
    _check(hud.get_node("TopBar").size.y == 64, "HUD height must be 64 px")
    _check(row.get_child_count() == 5, "Five resource labels required")
    _check(_label(row, 0).text.contains("…"), "No invented balance before snapshot")
    var autoload := root.get_node_or_null("EventBus")
    _check(autoload != null and _is_bound(autoload, hud), "Automatic binding to the EventBus autoload")
    _check(hud.bind_resources(null) == false, "Null source rejected")
    var plain := Node.new()
    _check(hud.bind_resources(plain) == false, "Source without signal rejected")
    plain.free()
    _check(_is_bound(autoload, hud), "Rejected binding keeps the current source")
    _check(hud.bind_resources(bus) == true, "Explicit binding accepted")
    _check(hud.bind_resources(bus) == true, "Idempotent binding")
    _check(bus.get_signal_connection_list("resources_changed").size() == 1, "Duplicate subscription")
    _check(not _is_bound(autoload, hud), "Explicit binding replaces the autoload")
    TranslationServer.set_locale("fr")
    bus.resources_changed.emit({"cash": 1800, "compute": 20, "compute_consumed_per_min": 4, "hype": 0, "reputation": 60, "slopshare": 0.4})
    await process_frame
    _check(_label(row, 0).text.contains("1 800,00 $"), "French currency")
    _check(_label(row, 1).text.contains("20,0 / 4,0 UC/min"), "Compute supply / demand")
    _check(_label(row, 4).text.contains("0,4 %"), "French percentage")
    bus.resources_changed.emit({"cash": -25.5, "compute": 2})
    _check(_label(row, 0).text.contains("-25,50"), "Negative cash preserved")
    _check(_label(row, 1).get_theme_color("font_color") == Color("ff5c5c"), "Compute shortage warning")
    bus.resources_changed.emit({"cash": NAN, "hype": "invalid"})
    _check(_label(row, 0).text.contains("-25,50"), "Non-finite snapshot rejected")
    TranslationServer.set_locale("en")
    await process_frame
    _check(_label(row, 0).text.contains("-$25.50"), "English update after locale switch")
    bus.resources_changed.emit({"cash": 1234567890123.0, "compute": 1234567890123.0})
    await process_frame
    await process_frame
    _check(_label(row, 0).text == "$1,234.57 B", "Large cash compact and localized")
    _check(_label(row, 1).text == "1,234.6 B / 4.0 CU/min", "Large compute keeps one decimal")
    for index in 2:
        var value_label := _label(row, index)
        var width := value_label.get_theme_font("font").get_string_size(value_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, value_label.get_theme_font_size("font_size")).x
        _check(width <= value_label.size.x + 1, "Large values fit the card")
    TranslationServer.set_locale("fr")
    _check_numbers(hud)
    bus.resources_changed.emit({"cash": 1800, "compute": 20, "hype": 12, "reputation": 60, "slopshare": 0.4})
    TranslationServer.set_locale("fr")
    await process_frame
    await process_frame
    for index in 5:
        var label := _label(row, index)
        _check(label.get_minimum_size().x <= label.size.x + 1, "Resource clipping at 1280x720")
    _check(row.get_global_rect().end.x <= 1280, "Cards outside screen")
    for argument in OS.get_cmdline_user_args():
        if argument.begins_with("--capture="):
            await RenderingServer.frame_post_draw
            var image := root.get_texture().get_image()
            _check(image.save_png(argument.trim_prefix("--capture=")) == OK, "Screenshot export")
    main.queue_free()
    await process_frame
    _check(bus.get_signal_connection_list("resources_changed").is_empty(), "Subscription leak")
    bus.queue_free()
    print("HUD smoke: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
    quit(_failures)
