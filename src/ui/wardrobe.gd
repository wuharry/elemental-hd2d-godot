extends CanvasLayer
## 村莊服飾店。預覽只讀骨架與外觀圖集，確認前不會更動玩家或存檔。
signal closed(applied: bool)

const Doll := preload("res://src/player/paper_doll.gd")
const Rig := preload("res://src/player/character_animation.gd")
const ATLAS := preload("res://assets/ui/hud_atlas.png")
const ROOM := preload("res://assets/ui/fitting_room.png")
const PANEL_SIZE := Vector2(1392, 820)
const SLOTS := {"hair": "髮型", "hat": "頭飾", "outfit": "衣裝", "cape": "披肩", "gloves": "手套", "boots": "靴子"}
const DIRECTIONS := [Rig.Facing.FRONT, Rig.Facing.SIDE, Rig.Facing.BACK, Rig.Facing.SIDE]
const DARK := Vector2(0, 24)
const PURPLE := Vector2(28, 24)
const PAPER := Vector2(96, 62)
const IVORY := Vector2(124, 62)
const RED := Vector2(152, 62)
const SCARLET := Vector2(180, 62)
const INK := Color("#382135")
const GOLD := Color("#fce49c")

var _player: Player
var _root: Control
var _preview: Control
var _walk: Button
var _hint: Label
var _choices: Dictionary = {}
var _selection: Dictionary
var _maps: Dictionary
var _direction := 0
var _walking := false
var _elapsed := 0.0
var _column := 0
var _was_paused := false
var _had_keyboard := true


func _init() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS


func is_open() -> bool:
	return _root != null


func open(player: Player) -> void:
	if is_open():
		return
	_player = player
	_was_paused = get_tree().paused
	_had_keyboard = player.accept_keyboard
	player.accept_keyboard = false
	get_tree().paused = true
	_direction = 0
	_walking = false
	_elapsed = 0.0
	_column = 0
	_build()
	_try_on(player.outfit)


func close(applied := false) -> void:
	if not is_open():
		return
	if applied and not _player.equip_outfit(_selection):
		_hint.text = "套用失敗"
		return
	_root.hide()
	_root.queue_free()
	_root = null
	_choices.clear()
	_maps = {}
	_player.accept_keyboard = _had_keyboard
	get_tree().paused = _was_paused
	closed.emit(applied)


func _process(delta: float) -> void:
	if not is_open():
		return
	_elapsed += delta
	var next := Rig.frame_at(_elapsed, _walking, _player.walk_fps, _player.idle_period)
	if next != _column:
		_column = next
		_preview.queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode if event.keycode else event.physical_keycode:
		KEY_ESCAPE: close()
		KEY_LEFT: _turn(-1)
		KEY_RIGHT: _turn(1)
		KEY_SPACE: _toggle_walk()
		KEY_ENTER, KEY_KP_ENTER: close(true)
		_: return
	get_viewport().set_input_as_handled()


func _turn(step: int) -> void:
	_direction = posmod(_direction + step, 4)
	_preview.queue_redraw()


func _toggle_walk() -> void:
	_walking = not _walking
	_elapsed = 0.0
	_walk.text = "站立" if _walking else "試走"


func _choose(slot: String, id: String) -> void:
	var next := _selection.duplicate()
	next[slot] = id
	_try_on(next)


func _try_on(look: Dictionary) -> void:
	var maps := Player.WARDROBE.textures(look)
	if not maps.is_empty():
		_selection = look
		_maps = maps
		_preview.queue_redraw()
		_hint.text = "試穿中" if _selection != _player.outfit else "目前造型"
	else:
		_hint.text = "試穿失敗"
	for slot in SLOTS:
		for id in Doll.SLOTS[slot]:
			var button: Button = _choices[slot][id]
			button.set_pressed_no_signal(id == _selection.get(slot))


# 以原生像素對齊三個圖層，背面圖格已鏡像一次。持物仍使用它自己的握點。
func _draw_preview() -> void:
	var c := _preview
	c.draw_texture_rect(ROOM, Rect2(Vector2.ZERO, c.size), false)
	if _maps.is_empty():
		return
	var row: int = DIRECTIONS[_direction]
	var pose := Rig.pose(row, _column)
	var left := _direction == 3
	var mirrored := left != (row == Rig.Facing.BACK)
	var origin := Vector2(272, 472)
	var px := 9.0
	var feet := Rig.FEET
	if mirrored:
		feet.x = Rig.FRAME_SIZE.x - feet.x
	var dest := Rect2((origin - feet * px).round(), Vector2(Rig.FRAME_SIZE) * px)
	if left:
		dest.size.x *= -1
	var region := Rect2(Vector2(_column, row) * Vector2(Rig.FRAME_SIZE), Rig.FRAME_SIZE)
	c.draw_texture_rect_region(_maps.body[0], dest, region)
	var item := _player.equipped_weapon
	if item != null and item.texture != null:
		var size := item.texture.get_size()
		var at := pose.main_hand - Rig.FEET - item.grip_pixel
		if mirrored:
			at.x = -at.x - size.x
			size.x = -size.x
		c.draw_texture_rect(item.texture, Rect2((origin + at * px).round(), size * px), false)
	c.draw_texture_rect_region(_maps.hand[0], dest, region)


func _style(at: Vector2) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	var slice := AtlasTexture.new()
	slice.atlas = ATLAS
	slice.region = Rect2(at, Vector2(24, 24))
	style.texture = slice
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 8)
		style.set_content_margin(side, 6)
	return style


func _button(parent: Control, id: String, text: String, r: Rect2, action: Callable, accent := false) -> Button:
	var button := Button.new()
	button.name = id
	button.text = text
	button.position = r.position
	button.size = r.size
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 27)
	button.add_theme_color_override("font_color", GOLD)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_stylebox_override("normal", _style(RED if accent else DARK))
	button.add_theme_stylebox_override("hover", _style(SCARLET if accent else PURPLE))
	button.add_theme_stylebox_override("pressed", _style(PURPLE))
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _swatch(parent: Control, slot: String, id: String, r: Rect2) -> Button:
	var button := _button(parent, slot + "_" + id, Doll.SLOTS[slot][id], r, _choose.bind(slot, id))
	button.toggle_mode = true
	button.icon = Player.WARDROBE.swatch(slot, id)
	button.add_theme_constant_override("h_separation", 8)
	var empty := StyleBoxEmpty.new()
	var selected := _style(IVORY)
	var hover := _style(PAPER)
	for style: StyleBox in [empty, selected, hover]:
		var inset := (r.size.x - 164.0) / 2.0
		style.set_content_margin(SIDE_LEFT, inset)
		style.set_content_margin(SIDE_RIGHT, inset)
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", selected)
	button.add_theme_stylebox_override("hover_pressed", selected)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_pressed_color", Color("#832440"))
	button.add_theme_color_override("font_hover_pressed_color", Color("#832440"))
	return button


func _label(parent: Control, text: String, r: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = r.position
	label.size = r.size
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _draw_panel(c: Control) -> void:
	c.draw_rect(Rect2(Vector2(10, 14), PANEL_SIZE), Color(0.025, 0.01, 0.04, 0.6))
	c.draw_style_box(_style(DARK), Rect2(Vector2.ZERO, PANEL_SIZE))
	c.draw_rect(Rect2(14, 14, 1364, 792), Color("#92684c"), false, 3)
	c.draw_style_box(_style(RED), Rect2(472, 22, 448, 72))
	for x in [496, 858]:
		c.draw_texture_rect_region(ATLAS, Rect2(x, 39, 38, 38), Rect2(8 * 19, 0, 19, 19))
	for x in [53, 961]:
		c.draw_rect(Rect2(x, 57, 378, 2), Color("#ba844e"))
	c.draw_style_box(_style(PURPLE), Rect2(42, 106, 560, 560))
	c.draw_style_box(_style(PAPER), Rect2(630, 106, 718, 560))
	for i in 5:
		var start := Vector2(656, 206 + i * 90)
		c.draw_dashed_line(start, start + Vector2(666, 0), Color("#c4a176"), 2, 7)


func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.035, 0.021, 0.074, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(shade)
	_root = shade
	var panel := Control.new()
	shade.add_child(panel)
	panel.size = PANEL_SIZE
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	panel.draw.connect(_draw_panel.bind(panel))
	_label(panel, "月梭服飾店", Rect2(550, 21, 292, 72), 36, GOLD)
	_preview = Control.new()
	_preview.name = "Preview"
	_preview.position = Vector2(50, 114)
	_preview.size = Vector2(544, 544)
	_preview.draw.connect(_draw_preview)
	panel.add_child(_preview)
	_button(panel, "TurnLeft", "◀", Rect2(50, 700, 96, 72), _turn.bind(-1))
	_walk = _button(panel, "Walk", "試走", Rect2(164, 700, 316, 72), _toggle_walk)
	_button(panel, "TurnRight", "▶", Rect2(498, 700, 96, 72), _turn.bind(1))
	var y := 128.0
	for slot in SLOTS:
		_choices[slot] = {}
		_label(panel, SLOTS[slot], Rect2(644, y, 100, 66), 26, INK)
		var options: Dictionary = Doll.SLOTS[slot]
		var width := floorf(588.0 / options.size()) - 10
		var x := 746.0
		for id in options:
			_choices[slot][id] = _swatch(panel, slot, id, Rect2(x, y, width, 66))
			x += width + 10
		y += 90
	_hint = _label(panel, "", Rect2(626, 698, 184, 74), 24, Color("#e1c39d"))
	_button(panel, "Reset", "原始造型", Rect2(818, 700, 178, 72), _try_on.bind(Doll.DEFAULT))
	_button(panel, "Cancel", "取消", Rect2(1012, 700, 136, 72), close)
	_button(panel, "Apply", "套用", Rect2(1164, 700, 182, 72), close.bind(true), true)
