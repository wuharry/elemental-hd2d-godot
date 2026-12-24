extends "res://src/ui/portrait_menu.gd"
## 兩個入口共用同一份編輯草稿。只在套用時寫回，離開後交還原選單的暫停狀態。
signal applied

const SIZE := Vector2(1472, 868)
const ICONS := preload("res://assets/ui/physical.png")
const SUBTLE := Color("#dcc4ab")
const STEP := 174
const MARGIN := 51

var _host: CanvasLayer
var _draft: Array[String]
var _selected: int
var _panel: Control
var _hint: Label
var _tiles: Array[Button] = []


func open(player: Player, host: CanvasLayer) -> void:
	if is_open() or not player.physical_enabled or not host.is_open():
		return
	_host = host
	_host.hide()
	_host.set_process_unhandled_key_input(false)
	_panel = _open_panel(player, SIZE)
	_panel.draw.connect(_draw_panel)
	_draft = player.kit.slots.duplicate()
	_label(_panel, "戰術配置", Rect2(0, 28, SIZE.x, 59), 38, GOLD)
	_label(_panel, "先選格，再選技能或道具。已裝備的會互換。", Rect2(0, 94, SIZE.x, 44), 24, SUBTLE)
	for i in _draft.size():
		_tile("Slot%d" % i, Vector2(MARGIN + i * STEP, 150), _select.bind(i), i, "")
	_hint = _label(_panel, "", Rect2(MARGIN, 321, SIZE.x - MARGIN * 2, 60), 27, GOLD)
	for i in FieldKit.DEFAULT_SLOTS.size():
		var key := FieldKit.DEFAULT_SLOTS[i]
		_tile("Pick_" + key, Vector2(MARGIN + i * STEP, 390), _assign.bind(key), -1, key)
	for item in range(FieldKit.Item.POISON, FieldKit.NAMES.size()):
		var key: String = FieldKit.KEYS[item]
		_tile("Pick_" + key, Vector2(MARGIN + (item - FieldKit.Item.POISON + 5) * STEP, 548), _assign.bind(key), -1, key)
	_label(_panel, "普攻與潛行固定　·　翻滾裝備時也能按 Shift" if not OS.has_feature("mobile") else "普攻與潛行固定", Rect2(MARGIN, 566, 840, 46), 25, GOLD)
	_label(_panel, "輪換鏢可在戰鬥中切換，與固定鏢共用存量。", Rect2(MARGIN, 614, 840, 46), 23, SUBTLE)
	_button(_panel, "Reset", "還原預設", Rect2(MARGIN, 743, 242, 78), _reset)
	_button(_panel, "Cancel", "取消", Rect2(925, 743, 212, 78), close)
	_button(_panel, "Apply", "套用", Rect2(1157, 743, 264, 78), _apply, true)
	_select(0)


func close() -> void:
	if not is_open():
		return
	_close_panel()
	_tiles.clear()
	_host.show()
	_host.set_process_unhandled_key_input(true)
	_host = null


func _apply() -> void:
	if _player.kit.set_slots(_draft):
		applied.emit()
		close()


func _reset() -> void:
	_draft = FieldKit.DEFAULT_SLOTS.duplicate()
	_select(0)


func _select(slot: int) -> void:
	_selected = slot
	_hint.text = "第 %d 格　·　%s" % [slot + 1, _caption(_draft[slot])]
	for tile in _tiles:
		tile.queue_redraw()


func _assign(key: String) -> void:
	var other := _draft.find(key)
	if other >= 0:
		_draft[other] = _draft[_selected]
	_draft[_selected] = key
	_select(_selected)


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey or not event.pressed or event.echo:
		return
	var code: Key = event.physical_keycode if event.physical_keycode else event.keycode
	var slot := FieldKit.CODES.find(code)
	if slot >= 0:
		_select(slot)
	elif code == KEY_ESCAPE:
		close()
	elif code in [KEY_ENTER, KEY_KP_ENTER]:
		_apply()
	else:
		return
	get_viewport().set_input_as_handled()


func _tile(id: String, pos: Vector2, action: Callable, slot: int, key: String) -> void:
	var button := _button(_panel, id, "", Rect2(pos, Vector2(152, 146)), action)
	if slot < 0 and key not in FieldKit.DEFAULT_SLOTS and _player.kit.item_for(key) not in _player.kit.owned:
		button.disabled = true
		button.add_theme_stylebox_override("disabled", _style(DARK))
		button.mouse_default_cursor_shape = Control.CURSOR_ARROW
	button.draw.connect(_draw_tile.bind(button, slot, key))
	_tiles.append(button)


func _caption(key: String) -> String:
	if FieldKit.SKILLS.has(key):
		return PhysicalCombat.MOVES[FieldKit.SKILLS[key]].name
	return "輪換鏢" if key == "dart" else FieldKit.NAMES[_player.kit.item_for(key)]


func _draw_tile(tile: Button, slot: int, key: String) -> void:
	if slot >= 0:
		key = _draft[slot]
	var kit := _player.kit
	var item := kit.item_for(key)
	var locked := item >= 0 and item not in kit.owned
	var icon: int = FieldKit.MARKS[item] if item >= 0 else FieldKit.SKILLS[key]
	var selected := slot == _selected if slot >= 0 else key == _draft[_selected]
	var rect := Rect2(Vector2.ZERO, tile.size)
	if selected:
		tile.draw_style_box(_style(PURPLE), rect)
		tile.draw_rect(rect, GOLD, false, 3)
	var tint := Color("#8b7d96") if locked else Color.WHITE
	tile.draw_texture_rect_region(ICONS, Rect2(37, 38, 76, 76) if slot >= 0 else Rect2(47, 35, 57, 57), Rect2(icon * 19, 0, 19, 19), tint)
	var font := tile.get_theme_default_font()
	var badge := ""
	if slot >= 0:
		badge = str(slot + 1) if OS.has_feature("mobile") else FieldKit.BUTTONS[slot]
	elif locked:
		tile.draw_texture_rect_region(ATLAS, Rect2(10, 5, 32, 32), Rect2(2 * 19, 0, 19, 19))
	elif key in _draft:
		var index := _draft.find(key)
		badge = str(index + 1) if OS.has_feature("mobile") else FieldKit.BUTTONS[index]
	tile.draw_string(font, Vector2(14, 29), badge, HORIZONTAL_ALIGNMENT_LEFT, 126, 19, GOLD if not locked or slot >= 0 else SUBTLE)
	if slot < 0:
		tile.draw_string(font, Vector2(0, 126), _caption(key), HORIZONTAL_ALIGNMENT_CENTER, tile.size.x, 25, SUBTLE if locked else GOLD)


func _draw_panel() -> void:
	_panel.draw_style_box(_style(DARK), Rect2(Vector2.ZERO, SIZE))
	_panel.draw_style_box(_style(RED), Rect2(540, 22, 392, 72))
	for x in [MARGIN, 982]:
		_panel.draw_rect(Rect2(x, 58, 439, 2), Color("#af8354"))
	_panel.draw_style_box(_style(PURPLE), Rect2(MARGIN, 321, SIZE.x - MARGIN * 2, 60))
	_panel.draw_rect(Rect2(MARGIN, 716, SIZE.x - MARGIN * 2, 2), Color("#af8354"))
