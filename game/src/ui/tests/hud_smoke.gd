extends SceneTree
## Test du HUD avec un émetteur factice, sans implémenter la simulation R2.

class TestBus extends Node:
    signal resources_changed(snapshot: Dictionary)

var _failures := 0

func _initialize() -> void:
    _run.call_deferred()

func _check(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error(message)

func _run() -> void:
    root.size = Vector2i(1280, 720)
    root.content_scale_size = Vector2i(1280, 720)
    var bus := TestBus.new()
    bus.name = "EventBus"
    root.add_child(bus)
    var main := load("res://scenes/main.tscn").instantiate() as Node
    root.add_child(main)
    await process_frame
    var hud := main.get_node("HUD")
    var row := hud.get_node("TopBar/Margin/Resources")
    _check(row.get_child_count() == 5, "Five resource labels required")
    _check(row.get_child(0).text.contains("…"), "No invented balance before snapshot")
    hud.bind_resources(bus)
    hud.bind_resources(bus)
    _check(bus.get_signal_connection_list("resources_changed").size() == 1, "Duplicate subscription")
    TranslationServer.set_locale("fr")
    bus.resources_changed.emit({"cash": 1800, "compute": 20, "compute_demand": 4, "hype": 0, "reputation": 60, "slopshare": 0.4})
    await process_frame
    _check(row.get_child(0).text.contains("1 800,00 $"), "French currency")
    _check(row.get_child(1).text.contains("20,0 / 4,0 UC/min"), "Compute supply / demand")
    _check(row.get_child(4).text.contains("0,4 %"), "French percentage")
    bus.resources_changed.emit({"cash": -25.5, "compute": 2})
    _check(row.get_child(0).text.contains("-25,50"), "Negative cash preserved")
    _check(row.get_child(1).get_theme_color("font_color") == Color("ff6b6b"), "Compute shortage warning")
    bus.resources_changed.emit({"cash": NAN, "hype": "invalid"})
    _check(row.get_child(0).text.contains("-25,50"), "Non-finite snapshot rejected")
    TranslationServer.set_locale("en")
    await process_frame
    _check(row.get_child(0).text.contains("$-25.50"), "English update after locale switch")
    bus.resources_changed.emit({"cash": 1234567890123.0})
    _check(row.get_child(0).text.length() < 30, "Large values remain compact")
    bus.resources_changed.emit({"cash": 1800, "compute": 20, "hype": 12, "reputation": 60, "slopshare": 0.4})
    TranslationServer.set_locale("fr")
    await process_frame
    await process_frame
    for label in row.get_children():
        _check(label.get_minimum_size().x <= label.size.x + 1, "Resource clipping at 1280x720")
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
