extends CanvasLayer
## UI des sauvegardes. Tous les accès disque passent par SaveManager.

const BODY_FONT: Font = preload("res://assets/fonts/inter.ttf")
var _panel: PanelContainer
var _rows: VBoxContainer
var _message: Label
var _confirm: ConfirmationDialog
var _pending_action := ""
var _pending_slot := 0
var _open_button: Button

func _ready() -> void:
    _build_interface()
    _refresh()

func _notification(what: int) -> void:
    if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
        _refresh()

func _build_interface() -> void:
    layer = 8
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.theme = preload("res://scenes/ui/demo_theme.tres")
    add_child(root)
    _open_button = Button.new()
    _open_button.position = Vector2(24, 152)
    _open_button.custom_minimum_size = Vector2(200, 48)
    _open_button.add_theme_font_override("font", BODY_FONT)
    _open_button.pressed.connect(_open)
    root.add_child(_open_button)
    _open_button.visible = not has_node("../GameMenu")
    _panel = PanelContainer.new()
    _panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    _panel.offset_left = -280
    _panel.offset_right = 280
    _panel.offset_top = -230
    _panel.offset_bottom = 230
    _panel.visible = false
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#151B33")
    style.border_color = Color("#2A3352")
    style.set_border_width_all(1)
    style.set_corner_radius_all(12)
    style.set_content_margin_all(16)
    _panel.add_theme_stylebox_override("panel", style)
    root.add_child(_panel)
    var content := VBoxContainer.new()
    content.add_theme_font_override("font", BODY_FONT)
    content.add_theme_constant_override("separation", 8)
    _panel.add_child(content)
    var title := Label.new()
    title.text = "save_panel.title"
    title.add_theme_font_override("font", preload("res://assets/fonts/bricolage_grotesque.ttf"))
    title.add_theme_font_size_override("font_size", 28)
    content.add_child(title)
    _rows = VBoxContainer.new()
    _rows.add_theme_constant_override("separation", 8)
    content.add_child(_rows)
    _message = Label.new()
    _message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    content.add_child(_message)
    var close := Button.new()
    close.text = "save_panel.close"
    close.pressed.connect(_close)
    content.add_child(close)
    _confirm = ConfirmationDialog.new()
    _confirm.theme = root.theme
    _confirm.exclusive = true
    _confirm.get_ok_button().theme_type_variation = &"PrimaryButton"
    _confirm.confirmed.connect(_confirmed)
    _confirm.canceled.connect(_cancel_pending)
    root.add_child(_confirm)

func open_from_menu() -> void:
    _open()

func _open() -> void:
    _message.text = ""
    _refresh()
    _panel.visible = true
    var close := _panel.get_child(0).get_child(-1) as Button
    close.grab_focus()

func _close() -> void:
    _panel.visible = false
    if _open_button.visible:
        _open_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
    if _panel.visible and not _confirm.visible and event.is_action_pressed("ui_cancel"):
        _close()
        get_viewport().set_input_as_handled()

func _refresh() -> void:
    _open_button.text = tr("save_panel.title")
    _confirm.ok_button_text = tr("save_panel.confirm")
    _confirm.cancel_button_text = tr("save_panel.cancel")
    for child in _rows.get_children():
        _rows.remove_child(child)
        child.queue_free()
    for slot in range(1, 4):
        _add_slot(slot, SaveManager.slot_info(slot))

func _add_slot(slot: int, info: Dictionary) -> void:
    var row := VBoxContainer.new()
    _rows.add_child(row)
    var label := Label.new()
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    var detail := tr("save_panel.empty")
    if info.get("corrupted", false):
        detail = tr("save_panel.corrupted")
    elif info.get("exists", false):
        detail = tr("save_panel.details") % [info.saved_at, info.act, info.slopshare]
    if info.get("backup_available", false):
        detail += "  " + tr("save_panel.backup_available")
    label.text = tr("save_panel.slot") % slot + " : " + detail
    row.add_child(label)
    var actions := HBoxContainer.new()
    row.add_child(actions)
    _button(actions, "save_panel.save", _request_save.bind(slot))
    _button(actions, "save_panel.load", _load.bind(slot))
    if info.get("backup_available", false):
        _button(actions, "save_panel.backup", _load_backup.bind(slot))
    _button(actions, "save_panel.delete", _request_delete.bind(slot))

func _button(parent: Node, key: String, action: Callable) -> void:
    var button := Button.new()
    button.text = key
    button.pressed.connect(action)
    parent.add_child(button)

func _request_save(slot: int) -> void:
    var info: Dictionary = SaveManager.slot_info(slot)
    if info.get("exists", false) or info.get("backup_available", false):
        _ask("save", slot, "save_panel.overwrite_confirm")
    else:
        _run_save(slot)

func _request_delete(slot: int) -> void:
    var info: Dictionary = SaveManager.slot_info(slot)
    if not info.get("exists", false) and not info.get("backup_available", false):
        _show_result({"ok": false, "reason": &"no_save"})
        return
    _ask("delete", slot, "save_panel.delete_confirm")

func _ask(action: String, slot: int, key: String) -> void:
    _pending_action = action
    _pending_slot = slot
    _confirm.dialog_text = tr(key) % slot
    _confirm.popup_centered()

func _confirmed() -> void:
    var action := _pending_action
    var slot := _pending_slot
    _cancel_pending()
    if action == "save":
        _run_save(slot)
    elif action == "delete":
        _show_result(SaveManager.delete_slot(slot))
        _refresh()

func _cancel_pending() -> void:
    _pending_action = ""
    _pending_slot = 0

func _run_save(slot: int) -> void:
    _show_result(SaveManager.save(slot))
    _refresh()

func _load(slot: int) -> void:
    _show_result(SaveManager.load_slot(slot))
    _refresh()

func _load_backup(slot: int) -> void:
    _show_result(SaveManager.load_backup(slot))
    _refresh()

func _show_result(result: Dictionary) -> void:
    if result.get("ok", false):
        _message.text = tr("save_panel.success")
        return
    var reason := str(result.get("reason", "io_error"))
    var key := "save_panel.error." + reason
    var translated := tr(key)
    _message.text = translated if translated != key else tr("save_panel.error.io_error")
    if result.get("backup_available", false):
        _message.text += " " + tr("save_panel.backup_available")
