extends CanvasLayer
## 試衣和選職業共用的像素預覽。面板開啟時保留外層原有的暫停狀態與鍵盤設定。

const Rig := preload("res://src/player/character_animation.gd")
const ATLAS := preload("res://assets/ui/hud_atlas.png")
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
var _was_paused := false
var _had_keyboard := true


func _init() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS


func is_open() -> bool:
	return _root != null


func _open_panel(player: Player, size: Vector2) -> Control:
	_player = player
	_was_paused = get_tree().paused
	_had_keyboard = player.accept_keyboard
	player.accept_keyboard = false
	get_tree().paused = true
	var shade := ColorRect.new()
	shade.color = Color(0.035, 0.021, 0.074, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(shade)
	_root = shade
	var panel := Control.new()
	shade.add_child(panel)
	panel.size = size
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	return panel


func _close_panel() -> void:
	_root.hide()
	_root.queue_free()
	_root = null
	_player.accept_keyboard = _had_keyboard
	get_tree().paused = _was_paused


# 對齊角色、持物與握拳三個圖層，背面圖格已鏡像一次。
func _draw_doll(c: Control, maps: Dictionary, item: WeaponVisual, origin: Vector2, px: float,
		row: int, column: int, left := false, swing := 0.0) -> void:
	if maps.is_empty():
		return
	var pose := Rig.pose(row, column)
	var mirrored := left != (row == Rig.Facing.BACK)
	var feet := Rig.FEET
	if mirrored:
		feet.x = Rig.FRAME_SIZE.x - feet.x
	var dest := Rect2((origin - feet * px).round(), Vector2(Rig.FRAME_SIZE) * px)
	if left:
		dest.size.x *= -1
	var region := Rect2(Vector2(column, row) * Vector2(Rig.FRAME_SIZE), Rig.FRAME_SIZE)
	c.draw_texture_rect_region(maps.body[0], dest, region)
	if item != null and item.texture != null:
		var size := item.texture.get_size()
		var at := pose.main_hand - Rig.FEET - item.grip_pixel
		if mirrored:
			at.x = -at.x - size.x
			size.x = -size.x
		var dest_item := Rect2((origin + at * px).round(), size * px)
		var pivot := pose.main_hand - Rig.FEET
		if mirrored:
			pivot.x *= -1
		pivot = (origin + pivot * px).round()
		c.draw_set_transform(pivot, swing if mirrored else -swing)
		c.draw_texture_rect(item.texture, Rect2(dest_item.position - pivot, size * px), false)
		c.draw_set_transform(Vector2.ZERO)
	c.draw_texture_rect_region(maps.hand[0], dest, region)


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
