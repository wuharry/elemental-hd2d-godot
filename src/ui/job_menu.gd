extends "res://src/ui/portrait_menu.gd"
## 森林石台。兩位角色共用試衣骨架，演示不操作世界裡的角色，也不消耗技能。
signal confirmed(physical: bool)
signal back_requested

const STAGE := preload("res://assets/ui/job_views.png")
const SIGN := preload("res://assets/ui/job_plank.png")
const FUSIONS := preload("res://assets/ui/fused_element_icons.png")
const ELEMENTS := preload("res://assets/ui/element_icons.png")
const NAMES := ["法師", "影武者"]
const DESCRIPTIONS := ["組合元素，瞄準施法", "近戰連擊，潛行刺殺"]
const PANEL_SIZE := Vector2(1920, 1080)
const FEET := Vector2(264, 438)

var _portraits: Array[Button] = []
var _maps: Array[Dictionary]
var _confirm: Button
var _message: Label
var _selection := -1
var _elapsed := 0.0
var _demo := PhysicalCombat.new()


func open(player: Player, shadow_outfit: Dictionary) -> void:
	if is_open() or player.job_locked:
		return
	var panel := _open_panel(player, PANEL_SIZE)
	panel.draw.connect(_draw_stage.bind(panel))
	_maps = [Player.WARDROBE.textures(player.outfit), Player.WARDROBE.textures(shadow_outfit)]
	_caption(panel, "選擇職業", Rect2(682, 42, 556, 122), 53)
	if back_requested.has_connections():
		var back := _button(panel, "Back", "返回標題", Rect2(70, 60, 224, 90), back_requested.emit)
		back.add_theme_font_size_override("font_size", 33)
		_wood_style(back)
	for i in 2:
		var hero := Button.new()
		hero.name = "Mage" if i == 0 else "Shadow"
		hero.position = Vector2(380 + 632 * i, 185)
		hero.size = Vector2(528, 640)
		hero.focus_mode = Control.FOCUS_NONE
		hero.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "pressed", "hover"]:
			hero.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		hero.draw.connect(_draw_hero.bind(hero, i))
		hero.pressed.connect(_select.bind(i))
		panel.add_child(hero)
		_portraits.append(hero)
		_caption(hero, NAMES[i], Rect2(0, 493, 528, 80), 45)
		_caption(hero, DESCRIPTIONS[i], Rect2(0, 572, 528, 60), 31)
	_message = _caption(panel, "確認後，這份存檔就不能更換職業。", Rect2(80, 832, 1760, 60), 30)
	_confirm = _button(panel, "Confirm", "", Rect2(676, 901, 568, 120), _submit)
	_confirm.add_theme_font_size_override("font_size", 37)
	_wood_style(_confirm)
	_select(-1)


func _wood_style(button: Button) -> void:
	button.add_theme_constant_override("outline_size", 6)
	button.add_theme_color_override("font_outline_color", Color("#4b2324"))
	button.add_theme_color_override("font_disabled_color", Color("#ffe8be"))
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxTexture.new()
		style.texture = SIGN
		style.modulate_color = {"normal": Color.WHITE, "hover": Color(1.2, 1.2, 1.15),
			"pressed": Color("#ccad96"), "disabled": Color("#aca6ab")}[state]
		button.add_theme_stylebox_override(state, style)


func _caption(parent: Control, text: String, box: Rect2, pixels: int) -> Label:
	var label := _label(parent, text, box, pixels, Color("#fff5c8"))
	label.add_theme_color_override("font_outline_color", Color("#281a2b"))
	label.add_theme_constant_override("outline_size", 7)
	return label


func _select(index: int) -> void:
	_selection = index
	_elapsed = 0.0
	_demo.cancel()
	if index == 1:
		_demo.begin(PhysicalCombat.Action.ATTACK, Vector3.FORWARD)
	for hero in _portraits:
		hero.queue_redraw()
	_confirm.disabled = index < 0
	if index < 0:
		_confirm.text = "點選上方角色" if OS.has_feature("mobile") else "← → 選擇　Enter 確認"
	else:
		_confirm.text = "確認成為" + NAMES[index]


func _submit() -> void:
	if is_open() and _selection >= 0:
		confirmed.emit(_selection == 1)


func finish() -> void:
	_close_panel()
	queue_free()


func show_save_error() -> void:
	_message.text = "儲存失敗，請檢查空間後重試。成功後職業即固定。"
	_message.add_theme_color_override("font_color", Color("#ffb0a4"))


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode if event.keycode else event.physical_keycode:
		KEY_LEFT, KEY_A: _select(0)
		KEY_RIGHT, KEY_D: _select(1)
		KEY_ESCAPE:
			if _selection < 0 and back_requested.has_connections():
				back_requested.emit()
			else:
				_select(-1)
		KEY_ENTER, KEY_KP_ENTER: _submit()
		_: return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_open() or _selection < 0:
		return
	_elapsed += delta
	if _selection == 1:
		_demo.advance(delta * 0.55)
	_portraits[_selection].queue_redraw()


func _draw_stage(c: Control) -> void:
	c.draw_texture_rect(STAGE, Rect2((PANEL_SIZE - STAGE.get_size() * 4) / 2, STAGE.get_size() * 4), false)
	c.draw_texture_rect(SIGN, Rect2(676, 44, 568, 120), false)
	for x in [744, 1119]:
		c.draw_texture_rect_region(ATLAS, Rect2(x, 75, 57, 57), Rect2(8 * 19, 0, 19, 19))


func _draw_hero(c: Button, i: int) -> void:
	var selected := _selection == i
	var t := _elapsed if selected else 0.0
	var origin := FEET
	if selected:
		origin.y -= roundf(30 * sin(PI * minf(t / 0.42, 1.0)))
	for j in range(-4, 5):
		var w := 128 - j * j * 5
		var rim := selected and absi(j) == 4
		c.draw_rect(Rect2(FEET.x - w, FEET.y + j * 5, 2 * w, 5), GOLD if rim else Color("#1e183887"))
	var frame := Rig.frame_at(t, false, _player.walk_fps, _player.idle_period)
	var swing := 0.0
	if i == 1 and selected:
		if _demo.action != PhysicalCombat.IDLE:
			frame = Rig.combat_column(_demo)
			swing = Rig.blade_angle(_demo)
		else:
			swing = 0.5 * smoothstep(0.6, 1.1, t)
	_draw_doll(c, _maps[i], Player.BLADE if i else _player.equipped_weapon, origin, 8, Rig.Facing.FRONT, frame, i == 1, swing)
	if selected:
		var top := Vector2(264, 24 + roundf(sin(5 * t) * 6))
		c.draw_set_transform(top, PI * 0.5)
		c.draw_texture_rect_region(ATLAS, Rect2(-35, -35, 70, 70), Rect2(11 * 19, 0, 19, 19))
		c.draw_set_transform(Vector2.ZERO)
		if i == 0:
			_fusion(c, origin, fmod(t, 3.2))
	var sign_color := Color.WHITE if selected or c.is_hovered() else Color("#aba8b6")
	c.draw_texture_rect(SIGN, Rect2(90, 494, 348, 78), false, sign_color)


# 以 HUD 同一對水、火圖示示範合成蒸汽，保持臉與杖尖清楚。
func _fusion(c: Control, origin: Vector2, t: float) -> void:
	var at := origin + Vector2(187, -136)
	if t < 1.56:
		var gap := 58.0 * (1.0 - smoothstep(0.95, 1.6, t))
		for k in 2:
			var p := at + Vector2(cos(2 * t), sin(2 * t)) * gap * (1 if k == 0 else -1)
			c.draw_texture_rect_region(ELEMENTS, Rect2(p.round() - Vector2(28, 28), Vector2(57, 57)),
					Rect2(k * 19, 0, 19, 19))
	else:
		var p := at + Vector2.UP * (t - 1.56) * 48
		var tint := Color(1, 1, 1, 1.0 - smoothstep(2.65, 3.2, t))
		c.draw_texture_rect_region(FUSIONS, Rect2(p.round() - Vector2(38, 38), Vector2(76, 76)),
				Rect2(0, 0, 19, 19), tint)
