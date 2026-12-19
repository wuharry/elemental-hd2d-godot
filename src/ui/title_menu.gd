extends CanvasLayer
## 標題只控制選單、音量與鏡頭偏好。職業確認與冒險進度交由 Main 處理。
signal start_requested

const RIBBON := preload("res://assets/ui/title/ribbon.png")
const HUD := preload("res://assets/ui/hud_atlas.png")
const SKILLS := preload("res://assets/ui/physical.png")
const FOCUS := preload("res://assets/audio/mage/pick_ice.ogg")
const PAGE := preload("res://assets/audio/mage/pick_life.ogg")
const ACCEPT := preload("res://assets/audio/mage/fuse.ogg")
const INK := Color("#10132e")
const INDIGO := Color("#414183")
const LAVENDER := Color("#8a8bdc")
const CORAL := Color("#ff8969")
const GOLD := Color("#ffe7a4")
const COLUMN_WIDTH := 760.0

var camera_shake := true
var _settings_path: String
var _volume := 100
var _last_volume := 100
var _readable: bool
var _start_label: String
var _touch_guide := OS.has_feature("mobile")
var _column := Control.new()
var _rows: Array[Button] = []
var _selected := 0
var _hint: Label
var _sound := AudioStreamPlayer.new()
var _leaves := AudioStreamPlayer.new()
var _highlight := StyleBoxTexture.new()
var _plain := StyleBoxEmpty.new()


func open(settings_path: String, has_profile: bool, readable: bool) -> void:
	_settings_path = settings_path
	_readable = readable
	_start_label = "繼續冒險" if has_profile else "開始冒險"
	if not readable:
		_start_label = "不存檔試玩"
	var config := ConfigFile.new()
	if config.load(settings_path) == OK:
		var volume: Variant = config.get_value("audio", "volume", 100)
		if volume is int:
			_volume = clampi(volume, 0, 100)
		var shake: Variant = config.get_value("display", "camera_shake", true)
		if shake is bool:
			camera_shake = shake
	_apply_volume()
	# 插畫與按鈕分層，讓超寬手機只裁切遠景。
	var view := preload("res://src/ui/title_backdrop.gd").new()
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(view)
	add_child(_column)
	_column.size = Vector2(COLUMN_WIDTH, 1080)
	_column.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.resized.connect(_layout.bind(view))
	_layout(view)
	_add_palette()
	_highlight.texture = RIBBON
	_highlight.region_rect = Rect2(20, 224, 2140, 254)
	_highlight.modulate_color = Color(1.85, 1.7, 1.7)
	_sound.process_mode = Node.PROCESS_MODE_ALWAYS
	_leaves.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sound)
	add_child(_leaves)
	if DisplayServer.get_name() != "headless":
		_leaves.stream = preload("res://assets/audio/leaf_rustle.ogg")
		_leaves.volume_db = -50
		_leaves.play()
		create_tween().tween_property(_leaves, "volume_db", -15.0, 1.1)
	_home()


func _add_palette() -> void:
	# 只處理這層的插畫和選單，後面的選角、轉場與遊戲 HUD 仍用原本色彩。
	var palette := ShaderMaterial.new()
	palette.shader = preload("res://shaders/title_palette.gdshader")
	palette.set_shader_parameter("palette", PackedColorArray([INK, INDIGO, LAVENDER, CORAL, GOLD]))
	var overlay := ColorRect.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.material = palette
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)


func _layout(view: Control) -> void:
	_column.position = Vector2(maxf(0, view.size.x * 0.185 - COLUMN_WIDTH / 2),
		(view.size.y - _column.size.y) / 2).round()


func _page() -> void:
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	_rows.clear()
	_selected = 0
	_hint = _label("", 890, 29, LAVENDER)


func _home(selection := 0) -> void:
	_page()
	var show_exit := not OS.has_feature("mobile") and not OS.has_feature("web")
	var top := 340 if show_exit else 410
	_row("Start", _start_label, top, start_requested.emit)
	_row("Guide", "操作指南", top + 130, _guide)
	_row("Settings", "遊戲設定", top + 260, _settings)
	if show_exit:
		_row("Exit", "離開遊戲", top + 390, get_tree().quit)
		_hint.text = "↑ ↓  選擇　　 Enter  確認"
	if not _readable:
		_hint.text = "存檔無法讀取，試玩會保留原檔，不儲存進度。"
		_hint.add_theme_color_override("font_color", CORAL)
	_select(selection, false)


func _guide() -> void:
	_page()
	_row("Input", "鍵盤說明" if _touch_guide else "觸控說明", 765, _toggle_guide)
	_row("Back", "返回標題", 895, _home.bind(1))
	_label("觸控操作" if _touch_guide else "鍵盤操作", 175, 52, GOLD)
	var tips := [
		["探索", "WASD 走到底換區，魔法門與機關按 E", "左搖桿走到底換區，魔法門與機關點互動鍵"],
		["法師", "1–4 組招，F 融合，空白鍵施法", "點元素組招，點鎖鏈融合，拖右搖桿施法"],
		["影武者", "空白鍵連擊，C 潛行，Shift 翻滾", "點劍連擊，點兜帽潛行，點翻滾閃避"],
	]
	for i in tips.size():
		var y := 306 + 138 * i
		var icon := TextureRect.new()
		var tile := AtlasTexture.new()
		tile.atlas = HUD if i == 0 else SKILLS
		tile.region = Rect2([3, 14, 0][i] * 19, 0, 19, 19)
		icon.texture = tile
		icon.stretch_mode = TextureRect.STRETCH_SCALE
		icon.size = Vector2(48, 48)
		icon.position = Vector2(380 - 60 - 18 * tips[i][0].length(), y - 24)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_column.add_child(icon)
		_label(tips[i][0], y, 35, CORAL).position.x += 4
		_label(tips[i][2 if _touch_guide else 1], y + 52, 33)
	_select(0, false)


func _toggle_guide() -> void:
	_touch_guide = not _touch_guide
	_guide()


func _settings() -> void:
	_page()
	_label("遊戲設定", 260, 52, GOLD)
	var volume := _row("Volume", "", 430, _mute)
	for direction in [-1, 1]:
		var step := _button("Less" if direction < 0 else "More", "−" if direction < 0 else "＋",
			Rect2(380 + direction * 306 - 52, 378, 104, 104), _change_volume.bind(direction))
		step.add_theme_font_size_override("font_size", 50)
		var well := StyleBoxTexture.new()
		well.texture = HUD
		well.region_rect = Rect2(120, 24, 32, 32)
		well.modulate_color = INK
		for state in ["normal", "hover", "pressed"]:
			step.add_theme_stylebox_override(state, well)
		step.draw.connect(_rim.bind(step))
		step.gui_input.connect(_point_at.bind(0))
	volume.accessibility_name = "主音量，按下切換靜音"
	_row("Shake", "", 570, _toggle_shake)
	_row("Back", "返回標題", 770, _home.bind(2))
	_hint.text = "點音量切換靜音" if OS.has_feature("mobile") else "← →  調整　　Enter  切換　　Esc  返回"
	_update_settings()
	_select(0, false)


func _rim(step: Button) -> void:
	step.draw_texture_rect_region(HUD, Rect2(Vector2.ZERO, step.size), Rect2(84, 24, 32, 32))


func _apply_volume() -> void:
	if _volume > 0:
		_last_volume = _volume
		AudioServer.set_bus_volume_linear(0, _volume / 100.0)
	AudioServer.set_bus_mute(0, _volume == 0)


func _mute() -> void:
	_volume = 0 if _volume else _last_volume
	_save_settings()


func _change_volume(direction: int) -> void:
	_volume = clampi(_volume + direction * 10, 0, 100)
	_save_settings()


func _toggle_shake() -> void:
	camera_shake = not camera_shake
	_save_settings()


func _update_settings() -> void:
	_rows[0].text = "主音量　%d%%" % _volume if _volume else "主音量　靜音"
	_rows[1].text = "鏡頭震動　" + ("開" if camera_shake else "關")


func _save_settings() -> void:
	_apply_volume()
	_update_settings()
	var config := ConfigFile.new()
	config.set_value("audio", "volume", _volume)
	config.set_value("display", "camera_shake", camera_shake)
	if config.save(_settings_path) != OK:
		_hint.text = "無法寫入設定，變更僅在本次遊戲生效。"


func _label(text: String, y: float, pixels: int, color := GOLD) -> Label:
	var caption := Label.new()
	caption.text = text
	caption.position = Vector2(0, y - 36)
	caption.size = Vector2(COLUMN_WIDTH, 72)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_font_size_override("font_size", pixels)
	caption.add_theme_constant_override("outline_size", 7)
	caption.add_theme_color_override("font_outline_color", INK)
	caption.add_theme_color_override("font_color", color)
	_column.add_child(caption)
	return caption


func _button(id: String, text: String, box: Rect2, action: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.text = text
	button.position = box.position
	button.size = box.size
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_constant_override("outline_size", 6)
	button.add_theme_color_override("font_outline_color", INK)
	button.add_theme_color_override("font_color", GOLD)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_color_override("font_pressed_color", CORAL)
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, _plain)
	button.pressed.connect(_activate.bind(action, id == "Start"))
	_column.add_child(button)
	return button


func _row(id: String, text: String, y: float, action: Callable) -> Button:
	var button := _button(id, text, Rect2(127, y - 56, 506, 112), action)
	button.gui_input.connect(_point_at.bind(_rows.size()))
	_rows.append(button)
	return button


func _point_at(event: InputEvent, index: int) -> void:
	# 換頁或調整視窗時，靜止的游標不能把鍵盤選取移到另一列。
	if index == _selected:
		return
	if event is InputEventMouseMotion and not event.relative.is_zero_approx():
		_select(index)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(index, false)


func _select(index: int, play_sound := true) -> void:
	if play_sound and index != _selected:
		_play(FOCUS, -17.0)
	_selected = index
	for i in _rows.size():
		var active := i == index
		var button := _rows[i]
		for state in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, _highlight if active else _plain)
		var pixels := 41 if button.name in [&"Volume", &"Shake"] else 45
		button.add_theme_font_size_override("font_size", pixels if active else pixels - 4)


func _play(clip: AudioStream, level: float) -> void:
	if DisplayServer.get_name() != "headless":
		_sound.stream = clip
		_sound.volume_db = level
		_sound.play()


func _activate(action: Callable, start: bool) -> void:
	if _column.visible:
		_play(ACCEPT if start else PAGE, -15.0)
		action.call()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var button := _rows[_selected]
	var key: Key = event.keycode if event.keycode else event.physical_keycode
	match key:
		KEY_UP, KEY_W: _select(posmod(_selected - 1, _rows.size()))
		KEY_DOWN, KEY_S: _select((_selected + 1) % _rows.size())
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: button.pressed.emit()
		KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D:
			if button.name == &"Volume":
				_change_volume(-1 if key in [KEY_LEFT, KEY_A] else 1)
				_play(FOCUS, -17.0)
			elif button.name in [&"Shake", &"Input"]:
				button.pressed.emit()
		KEY_ESCAPE:
			if _rows.back().name == &"Back":
				_rows.back().pressed.emit()
			elif _rows.back().name == &"Exit":
				_select(_rows.size() - 1)
		_: return
	get_viewport().set_input_as_handled()


func suspend() -> void:
	_column.hide()
	set_process_unhandled_key_input(false)


func resume() -> void:
	_column.show()
	set_process_unhandled_key_input(true)
	_select(0, false)


func depart() -> void:
	suspend()
	var shade := ColorRect.new()
	shade.color = INK
	shade.modulate.a = 0.0
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var loading := _label("準備旅程…", 948, 32)
	loading.reparent(shade, false)
	loading.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_KEEP_SIZE)
	loading.position.y -= 56
	var fade := create_tween().set_parallel()
	fade.tween_property(shade, "modulate:a", 1.0, 0.33)
	fade.tween_property(_leaves, "volume_db", -55.0, 0.33)
	await fade.finished
