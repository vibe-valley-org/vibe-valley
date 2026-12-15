extends SceneTree

var _failures := 0


func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error(message)


func _initialize() -> void:
    call_deferred("_test_panel")

func _test_panel() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    root.add_child(main)
    var panel: CanvasLayer = main.get_node("BuildingPanel")
    panel._toggle.pressed.emit()
    _expect(panel._cards.size() == 8, "Catalogue complet")
    _expect(not panel._cards[&"campus"].visible, "Campus masqué au départ")
    panel._refresh({"act": 2, "cash": 22000, "commercial_revenue": 80000, "reputation": 45})
    _expect(panel._cards[&"campus"].visible and not panel._cards[&"campus"].disabled, "Campus disponible à l’acte 2")
    panel._refresh(root.get_node("GameState").get_snapshot())
    panel._toggle.pressed.emit()
    _expect(not panel._panel.visible, "Fermeture du panneau")
    panel._toggle.pressed.emit()
    _expect(panel._panel.visible, "Ouverture du panneau")
    var desk: Button = panel._cards[&"desk"]
    _expect(not desk.disabled, "Bureau disponible")
    _expect(desk.text.contains(str(root.get_node("GameState").get_purchase_cost(&"desk"))), "Coût courant du bureau")
    _expect(desk.tooltip_text.split("\n").size() == 2, "Infobulle sur deux lignes")
    var cancel := InputEventAction.new()
    cancel.action = &"ui_cancel"
    cancel.pressed = true
    panel._unhandled_input(cancel)
    _expect(not panel._panel.visible, "Fermeture par Échap")
    panel._toggle.pressed.emit()
    desk.pressed.emit()
    _expect(not panel._panel.visible, "Fermeture après sélection")
    _expect(main.get_node("Placement")._building.id == &"desk", "Placement du bureau")
    panel._toggle.pressed.emit()
    panel._refresh({"act": 1, "cash": 0})
    _expect(desk.disabled, "Achat bloqué sans argent")
    _expect(desk.tooltip_text.contains(TranslationServer.translate("build_panel.not_enough_cash")), "Motif du refus")
    main.queue_free()
    if _failures == 0:
        print("Building panel: PASS")
    quit(1 if _failures > 0 else 0)
