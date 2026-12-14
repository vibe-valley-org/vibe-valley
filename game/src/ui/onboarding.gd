extends CanvasLayer
## Tutoriel non bloquant. Il observe les actions confirmées par la simulation.

const BUILDINGS := [&"desk", &"rack", &"hub"]
var _step := -1
var _previous_time_scale := 1.0
var _card: PanelContainer
var _text: Label
var _skip: Button

func _ready() -> void:
    _build_ui()
    EventBus.new_run_requested.connect(_on_new_run)
    EventBus.onboarding_replay_requested.connect(start)
    EventBus.building_placed.connect(_on_building_placed)
    EventBus.resources_changed.connect(_on_resources_changed)
    EventBus.contract_accepted.connect(_on_contract_accepted)
    EventBus.story_shown.connect(_on_story_shown)

func _exit_tree() -> void:
    if _step >= 0:
        Engine.time_scale = _previous_time_scale

func _build_ui() -> void:
    layer = 7
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.theme = preload("res://scenes/ui/demo_theme.tres")
    add_child(root)
    _card = PanelContainer.new()
    _card.visible = false
    _card.custom_minimum_size = Vector2(280, 0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#0B1026F2")
    style.border_color = Color("#2A3352")
    style.set_border_width_all(1)
    style.set_corner_radius_all(12)
    style.set_content_margin_all(12)
    _card.add_theme_stylebox_override("panel", style)
    root.add_child(_card)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 8)
    _card.add_child(box)
    _text = Label.new()
    _text.custom_minimum_size.x = 256
    _text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(_text)
    _skip = Button.new()
    _skip.custom_minimum_size.y = 48
    _skip.text = "onboarding.skip"
    _skip.pressed.connect(stop)
    box.add_child(_skip)

func _on_new_run(_seed: int) -> void:
    start()


## Pendant une carte d'histoire, le tutoriel s'effface : une seule consigne a la fois.
func _on_story_shown(visible: bool) -> void:
    if _card != null:
        _card.visible = visible == false and _step >= 0

func start() -> void:
    if _step < 0:
        _previous_time_scale = Engine.time_scale
    Engine.time_scale = _previous_time_scale * 0.5
    _step = 0
    _card.visible = true
    _refresh()

func stop() -> void:
    if _step < 0:
        return
    Engine.time_scale = _previous_time_scale
    _step = -1
    _card.visible = false

func _on_building_placed(id: StringName, _cell: Vector2i, _level: int) -> void:
    if _step >= 0 and _step < 3 and id == BUILDINGS[_step]:
        _step += 1
        _refresh()

func _on_resources_changed(snapshot: Dictionary) -> void:
    if _step == 3 and float(snapshot.get("sold_per_min", 0.0)) > 0.0:
        _step = 4
        _refresh()

func _on_contract_accepted(id: StringName) -> void:
    if _step == 4:
        call_deferred("_check_accepted", id)

func _check_accepted(id: StringName) -> void:
    if _step == 4 and GameState.get_active_contract().get("contract_id") == id:
        stop()

func _refresh() -> void:
    if _step < 0:
        return
    _text.text = tr("onboarding.step." + str(_step + 1))
    var target_path := "../BuildingPanel" if _step < 3 else "../ContractPanel"
    var target := get_node_or_null(target_path)
    if target != null and target.get("_toggle") != null:
        var button: Control = target.get("_toggle")
        var rect := button.get_global_rect()
        var x := rect.end.x + 28.0 if _step < 3 else rect.position.x - _card.size.x - 8.0
        _card.position = Vector2(x, rect.position.y)
    else:
        _card.position = Vector2(24, 152)

func _notification(what: int) -> void:
    if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
        _refresh()
