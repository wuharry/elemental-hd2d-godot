extends CanvasLayer
## 魔法工坊（HD-2D 純像素魔法古書 UI）：
## 所有卡片、按鈕、圓章、火漆印章、紋章盾、空星槽與滑桿晶石皆取自 hud_atlas.png 最近鄰像素圖集（BLUEPRINT A2、A5），
## 去除平滑向量圓框與零碎補充說明文字（GAME_QUALITY 一致與克制）。

signal closed
signal settings_changed
signal tactics_requested

const ELEMENT_ICONS: Texture2D = preload("res://assets/ui/element_icons.png")
const FUSED_ELEMENT_ICONS: Texture2D = preload("res://assets/ui/fused_element_icons.png")
const HUD_ATLAS: Texture2D = preload("res://assets/ui/hud_atlas.png")
const HOLD_PRESETS := [1.0, 1.5, 2.0, 2.5, 3.0]
const SLOT_ROMAN := ["I", "II", "III"]

const REGION_STAR := Rect2(8 * 19, 0, 19, 19)
const REGION_SHIELD := Rect2(10 * 19, 0, 19, 19)
const REGION_PLAQUE_DARK := Rect2(0, 24, 24, 24)
const REGION_PLAQUE_HI := Rect2(28, 24, 24, 24)
const REGION_PLAQUE_PLAIN := Rect2(56, 24, 24, 24)
const REGION_MEDALLION_GOLD := Rect2(84, 24, 32, 32)
const REGION_MEDALLION_WELL := Rect2(120, 24, 32, 32)
const REGION_MEDALLION_NEUTRAL := Rect2(196, 24, 32, 32)
const REGION_PARCHMENT := Rect2(96, 62, 24, 24)
const REGION_PARCHMENT_HI := Rect2(124, 62, 24, 24)
const REGION_RIBBON := Rect2(152, 62, 24, 24)
const REGION_RIBBON_HI := Rect2(180, 62, 24, 24)
const REGION_WAX_SEAL := Rect2(208, 62, 28, 28)
const REGION_EMPTY_SOCKET := Rect2(96, 92, 32, 32)
const REGION_DIAMOND_SOCKET := Rect2(132, 92, 24, 24)
const REGION_SLIDER_GRABBER := Rect2(160, 92, 20, 20)

const COL_LEATHER := Color("#35213e")
const COL_LEATHER_DARK := Color("#211429")
const COL_LEATHER_HI := Color("#543661")
const COL_PAGE := Color("#ede0c4")
const COL_PAGE_ALT := Color("#e3d2af")
const COL_PAGE_SHADE := Color("#cbb489")
const COL_INK := Color("#2a1c30")
const COL_INK_SOFT := Color("#614b56")
const COL_INK_FAINT := Color("#91786a")
const COL_GOLD := Color("#dfb15b")
const COL_GOLD_HI := Color("#fce49c")
const COL_GOLD_DARK := Color("#855b26")
const COL_RIBBON := Color("#7d243b")
const COL_RIBBON_DARK := Color("#4c1324")

const COMBO_TAGS := {
	"ice_trail": "三連冰錐齊射",
	"mud_spray": "扇形泥漿 · 潮濕緩速",
	"voltaic_orb": "同幀濕雷高傷單發",
	"thermal_volley": "水火雙連 · 溫差硬直",
	"hydro_beam": "強力水束 · 沖融石甲",
	"vitality_jet": "強退治療水束",
	"hail_boulder": "高速重冰球",
	"voltaic_frost": "寒氣雷擊領域",
	"frostburn_arrow": "白焰霜灼長箭",
	"cryo_beam": "持續寒霜射線",
	"cryo_mend": "緩速治療射線",
	"arc_mines": "五枚雷弧地雷",
	"flare_mines": "五枚熾焰地雷",
	"gravel_beam": "高頻破甲碎石束",
	"mending_mines": "五枚治癒地雷",
	"scorching_arc": "高直傷熾雷電弧",
	"arc_beam": "持續麻痺電束",
	"voltaic_mend": "導電治療射線",
	"sear_beam": "強燃燒烈焰束",
	"cauterize_beam": "烘乾治療火束",
	"chaos_beam": "秘法生命混沌束",
	"kiln_spray": "熱泥噴流 · 直接石化",
	"geyser_thunder": "湧泉潮濕＋落雷重擊",
	"phase_trinity": "水冰火相變三連",
	"steam_press_beam": "高壓蒸汽推擠束",
	"auto_turret": "召喚自動火焰炮台",
	"thermal_boulder": "溫差爆裂巨岩",
}

var _player: Player
var _root: Control
var _backdrop: Control
var _book_art: Control
var _recipe_select: OptionButton
var _manual_select: OptionButton
var _quick_selects: Array[OptionButton] = []
var _recipes: Array[Array] = []
var _spells: Array[Dictionary] = []
var _selected_recipe := 0
var _active_quick_slot := 0
var _recipe_strip: Control
var _manual_cards: VBoxContainer
var _quick_slots_box: HBoxContainer
var _spell_shelf: GridContainer
var _shelf_title: Label
var _hold_value_label: Label
var _hold_slider: HSlider
var _preset_buttons: Array[Button] = []
var _grabber_tex: Texture2D
var _settings_only := false
var _was_paused := false
var _previous_keyboard := true
var _anim_t := 0.0
var _syncing_proxies := false


func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS


func open(player: Player, settings_only: bool = false) -> void:
	if is_instance_valid(_root) or (player.physical_enabled and not settings_only):
		return
	_player = player
	_settings_only = settings_only
	_previous_keyboard = player.accept_keyboard
	player.accept_keyboard = false
	player.move_input = Vector2.ZERO
	player.aim_input = Vector2.ZERO
	player.cancel_element_holds()
	_was_paused = get_tree().paused
	get_tree().paused = true
	_selected_recipe = 0
	_active_quick_slot = 0
	_anim_t = 0.0
	_build()


func is_open() -> bool:
	return is_instance_valid(_root)


func close() -> void:
	if not is_open():
		return
	_root.hide()
	_root.queue_free()
	_root = null
	_backdrop = null
	_book_art = null
	_quick_selects.clear()
	_preset_buttons.clear()
	_player.accept_keyboard = _previous_keyboard
	get_tree().paused = _was_paused
	closed.emit()


func _process(delta: float) -> void:
	if not visible or not is_open():
		return
	_anim_t += delta
	if is_instance_valid(_backdrop):
		_backdrop.queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if is_open() and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func _build() -> void:
	_grabber_tex = _atlas_slice(REGION_SLIDER_GRABBER, 2)

	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_root)

	_backdrop = Control.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.draw.connect(_draw_backdrop.bind(_backdrop))
	_root.add_child(_backdrop)

	var proxy_host := Control.new()
	proxy_host.name = "BindingProxies"
	proxy_host.visible = false
	_root.add_child(proxy_host)
	_setup_proxies(proxy_host)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var book_shell := MarginContainer.new()
	book_shell.custom_minimum_size = Vector2(760 if _settings_only else 1260, 0 if _settings_only else 690)
	center.add_child(book_shell)

	_book_art = Control.new()
	_book_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_book_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_book_art.draw.connect(_draw_grimoire_book.bind(_book_art))
	book_shell.add_child(_book_art)

	var inner_pad := MarginContainer.new()
	inner_pad.add_theme_constant_override("margin_left", 44 if _settings_only else 58)
	inner_pad.add_theme_constant_override("margin_right", 44 if _settings_only else 58)
	inner_pad.add_theme_constant_override("margin_top", 28 if _settings_only else 34)
	inner_pad.add_theme_constant_override("margin_bottom", 34 if _settings_only else 40)
	book_shell.add_child(inner_pad)

	var main_col := VBoxContainer.new()
	main_col.add_theme_constant_override("separation", 14)
	inner_pad.add_child(main_col)

	_build_banner_header(main_col)
	if not _settings_only:
		_build_open_pages(main_col)
	_build_brass_footer(main_col)
	_refresh_all()


func _setup_proxies(host: Control) -> void:
	_spells.assign(_player.knowledge.available_spells())
	_recipes.clear()
	for spell: Dictionary in _spells:
		_add_recipe(spell["elements"])
	if not _player.queue.is_empty():
		_add_recipe(_player.queue.slots)

	_recipe_select = OptionButton.new()
	_recipe_select.name = "Recipe"
	for recipe: Array in _recipes:
		_recipe_select.add_item(_recipe_label(recipe))
	host.add_child(_recipe_select)
	_selected_recipe = _preferred_recipe_index()

	_manual_select = OptionButton.new()
	_manual_select.name = "ManualSpell"
	host.add_child(_manual_select)

	_recipe_select.item_selected.connect(func(idx: int) -> void:
		if _syncing_proxies:
			return
		_selected_recipe = clampi(idx, 0, maxi(_recipes.size() - 1, 0))
		_refresh_all())
	_manual_select.item_selected.connect(func(idx: int) -> void:
		if _syncing_proxies or _selected_recipe < 0 or _selected_recipe >= _recipes.size():
			return
		var recipe: Array[int] = []
		recipe.assign(_recipes[_selected_recipe])
		var id: String = str(_manual_select.get_item_metadata(idx))
		_player.knowledge.set_manual(recipe, id)
		_refresh_all())

	_quick_selects.clear()
	for slot in 3:
		var pick := OptionButton.new()
		pick.name = "Shortcut%d" % slot
		pick.item_selected.connect(func(idx: int) -> void:
			if _syncing_proxies:
				return
			_set_shortcut(slot, pick.get_item_metadata(idx))
			_refresh_all())
		host.add_child(pick)
		_quick_selects.append(pick)


# ---------- 頂部像素酒紅緞帶標題與鍛金關閉鈕 ----------

func _build_banner_header(parent: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)

	var left_sp := Control.new()
	left_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left_sp)

	var ribbon := PanelContainer.new()
	ribbon.custom_minimum_size = Vector2(320 if _settings_only else 380, 50)
	ribbon.add_theme_stylebox_override("panel", _nine_patch_style(REGION_RIBBON, 16, 8))
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 14)
	ribbon.add_child(title_row)
	title_row.add_child(_atlas_icon_control(REGION_STAR, Vector2(19, 19)))
	var heading := "戰鬥操作" if _player.physical_enabled else "操作設定"
	var title := _label(title_row, heading if _settings_only else "魔法工坊", 26, COL_GOLD_HI)
	title.add_theme_color_override("font_outline_color", COL_RIBBON_DARK)
	title.add_theme_constant_override("outline_size", 5)
	title_row.add_child(_atlas_icon_control(REGION_STAR, Vector2(19, 19)))
	row.add_child(ribbon)

	var right_sp := Control.new()
	right_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right_sp)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(44, 44)
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_btn.add_theme_font_size_override("font_size", 19)
	close_btn.add_theme_color_override("font_color", COL_GOLD_HI)
	close_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	close_btn.add_theme_stylebox_override("normal", _nine_patch_style(REGION_RIBBON, 6, 4))
	close_btn.add_theme_stylebox_override("hover", _nine_patch_style(REGION_RIBBON_HI, 6, 4))
	close_btn.add_theme_stylebox_override("pressed", _nine_patch_style(REGION_PLAQUE_DARK, 6, 4))
	close_btn.pressed.connect(close)
	row.add_child(close_btn)


# ---------- 翻開的左右羊皮紙書頁（精簡克制版，零贅字） ----------

func _build_open_pages(parent: VBoxContainer) -> void:
	var pages := HBoxContainer.new()
	pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pages.add_theme_constant_override("separation", 68)
	parent.add_child(pages)

	# === 左書頁：手動配方 ===
	var left_page := VBoxContainer.new()
	left_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_page.add_theme_constant_override("separation", 12)
	pages.add_child(left_page)

	_page_heading(left_page, "手動配方", "右搖桿", REGION_RIBBON)

	var recipe_flow := HFlowContainer.new()
	recipe_flow.add_theme_constant_override("h_separation", 10)
	recipe_flow.add_theme_constant_override("v_separation", 10)
	left_page.add_child(recipe_flow)
	_recipe_strip = recipe_flow

	_ink_divider(left_page)

	_manual_cards = VBoxContainer.new()
	_manual_cards.add_theme_constant_override("separation", 10)
	_manual_cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_page.add_child(_manual_cards)

	# === 右書頁：快捷星槽與秘典藏書 ===
	var right_page := VBoxContainer.new()
	right_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_page.add_theme_constant_override("separation", 12)
	pages.add_child(right_page)

	_page_heading(right_page, "快捷星槽", "獨立施放", REGION_PLAQUE_HI)

	var socket_stage := Control.new()
	socket_stage.custom_minimum_size = Vector2(0, 138)
	socket_stage.draw.connect(func() -> void:
		var w := socket_stage.size.x
		var y := 60.0
		socket_stage.draw_rect(Rect2(roundf(w * 0.16), y - 2.0, roundf(w * 0.68), 4.0), Color(COL_GOLD_DARK.r, COL_GOLD_DARK.g, COL_GOLD_DARK.b, 0.55))
		socket_stage.draw_rect(Rect2(roundf(w * 0.16), y - 1.0, roundf(w * 0.68), 2.0), Color(COL_GOLD_HI.r, COL_GOLD_HI.g, COL_GOLD_HI.b, 0.72))
	)
	right_page.add_child(socket_stage)

	_quick_slots_box = HBoxContainer.new()
	_quick_slots_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_quick_slots_box.add_theme_constant_override("separation", 14)
	socket_stage.add_child(_quick_slots_box)

	_ink_divider(right_page)

	_shelf_title = _label(right_page, "", 16, COL_RIBBON)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 208)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_page.add_child(scroll)

	_spell_shelf = GridContainer.new()
	_spell_shelf.columns = 2
	_spell_shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spell_shelf.add_theme_constant_override("h_separation", 10)
	_spell_shelf.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_spell_shelf)


# ---------- 底部像素鍛金護盾計量條與封印鈕 ----------

func _build_brass_footer(parent: VBoxContainer) -> void:
	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", _nine_patch_style(REGION_PLAQUE_DARK, 18, 12))
	parent.add_child(tray)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	tray.add_child(row)

	if _player.physical_enabled and _settings_only:
		var tips := VBoxContainer.new()
		tips.add_theme_constant_override("separation", 10)
		row.add_child(tips)
		_label(tips, "朝向敵人，連按普攻打出三段。", 20, COL_GOLD_HI)
		_label(tips, "突進斬接近，迴旋斬解圍，翻滾拉開距離。", 18, Color("#f2e6cf"))
		_label(tips, "重擊讓普通怪殘血時，靠近再按普攻處決。", 18, Color("#f2e6cf"))
		_label(tips, "潛行繞到未起疑的敵人背後，按普攻刺殺。", 18, COL_GOLD_HI)
		_label(tips, "從噴泉西側的井下去，過橋找銅齒輪下的暗門。", 18, Color("#f2e6cf"))
		_label(tips, "拖曳道具瞄準，拉回取消。輕點煙幕落腳下。", 18, Color("#f2e6cf"))
	else:
		_build_shield_options(row)
		if _settings_only:
			var clue := _label(parent, "森林西岸的古石環，藏著通往魔法工坊的結界。", 20, COL_INK)
			clue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var controls := VBoxContainer.new()
	controls.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	controls.add_theme_constant_override("separation", 14)
	row.add_child(controls)
	if _player.physical_enabled and _settings_only:
		var config := _footer_button(controls, "戰術配置", tactics_requested.emit)
		config.name = "Configure"
	var done := _footer_button(controls, "確認" if _settings_only else "闔上法典", close)
	done.grab_focus()


func _footer_button(parent: Control, caption: String, callback: Callable) -> Button:
	var done := Button.new()
	done.text = caption
	done.custom_minimum_size = Vector2(168, 54)
	done.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	done.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	done.add_theme_font_size_override("font_size", 20)
	done.add_theme_color_override("font_color", COL_GOLD_HI)
	done.add_theme_color_override("font_hover_color", Color.WHITE)
	done.add_theme_color_override("font_pressed_color", COL_GOLD_HI)
	done.add_theme_color_override("font_focus_color", COL_GOLD_HI)
	done.add_theme_color_override("font_outline_color", COL_RIBBON_DARK)
	done.add_theme_constant_override("outline_size", 4)
	var done_n := _nine_patch_style(REGION_RIBBON, 16, 8)
	var done_h := _nine_patch_style(REGION_RIBBON_HI, 16, 8)
	var done_p := _nine_patch_style(REGION_PLAQUE_DARK, 16, 8)
	done.add_theme_stylebox_override("normal", done_n)
	done.add_theme_stylebox_override("hover", done_h)
	done.add_theme_stylebox_override("pressed", done_p)
	done.add_theme_stylebox_override("focus", done_n)
	done.pressed.connect(callback)
	parent.add_child(done)
	return done


func _build_shield_options(row: HBoxContainer) -> void:
	row.add_child(_atlas_icon_control(REGION_SHIELD, Vector2(38, 38)))

	var shield_col := VBoxContainer.new()
	shield_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shield_col.add_theme_constant_override("separation", 6)
	row.add_child(shield_col)

	var top_row := HBoxContainer.new()
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_theme_constant_override("separation", 10)
	shield_col.add_child(top_row)

	_label(top_row, "護盾長按", 18, Color("#f2e6cf"))
	_hold_value_label = _label(top_row, "%.1fs" % _player.shield_hold_seconds, 20, COL_GOLD_HI)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(sp)

	_preset_buttons.clear()
	for preset: float in HOLD_PRESETS:
		var pill := Button.new()
		pill.text = "%.1fs" % preset
		pill.focus_mode = Control.FOCUS_NONE
		pill.custom_minimum_size = Vector2(56, 30)
		pill.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pill.add_theme_font_size_override("font_size", 15)
		pill.pressed.connect(func() -> void:
			_hold_slider.value = preset)
		top_row.add_child(pill)
		_preset_buttons.append(pill)

	_hold_slider = HSlider.new()
	_hold_slider.name = "ShieldHoldSeconds"
	_hold_slider.min_value = 1.0
	_hold_slider.max_value = 3.0
	_hold_slider.step = 0.1
	_hold_slider.value = _player.shield_hold_seconds
	_hold_slider.custom_minimum_size.y = 28
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#130c1c")
	track.border_color = COL_GOLD_DARK
	track.set_border_width_all(2)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#4aa8e0")
	fill.border_color = Color("#b8f0ff")
	fill.border_width_top = 2
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6
	_hold_slider.add_theme_stylebox_override("slider", track)
	_hold_slider.add_theme_stylebox_override("grabber_area", fill)
	_hold_slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	_hold_slider.add_theme_icon_override("grabber", _grabber_tex)
	_hold_slider.add_theme_icon_override("grabber_highlight", _grabber_tex)
	_hold_slider.value_changed.connect(func(value: float) -> void:
		_player.shield_hold_seconds = value
		_hold_value_label.text = "%.1fs" % value
		_style_preset_pills()
		settings_changed.emit())
	shield_col.add_child(_hold_slider)
	if _settings_only:
		var key := "輕點右搖桿" if OS.has_feature("mobile") else "按空白鍵或輕點右搖桿"
		_label(shield_col, "未備法術時，%s可重擊。" % key, 19, COL_GOLD_HI)


# ---------- 狀態刷新 ----------

func _refresh_all() -> void:
	_style_preset_pills()
	if _settings_only:
		return
	_sync_proxies()
	_rebuild_recipe_strip()
	_rebuild_manual_cards()
	_rebuild_quick_slots()
	_rebuild_spell_shelf()


func _sync_proxies() -> void:
	_syncing_proxies = true
	if not _recipes.is_empty():
		_selected_recipe = clampi(_selected_recipe, 0, _recipes.size() - 1)
		_recipe_select.disabled = false
		_recipe_select.select(_selected_recipe)
	else:
		_recipe_select.disabled = true

	_manual_select.clear()
	_manual_select.add_item("普通組招")
	_manual_select.set_item_metadata(0, "")
	if _selected_recipe >= 0 and _selected_recipe < _recipes.size():
		_manual_select.disabled = false
		var recipe: Array[int] = []
		recipe.assign(_recipes[_selected_recipe])
		var binding := _player.knowledge.manual_binding(recipe)
		_manual_select.select(0)
		for id: String in _player.knowledge.catalog:
			var candidate := SpellRules.resolve(recipe, id, _player.knowledge.catalog)
			if candidate.is_empty() or not _player.knowledge.is_unlocked(id):
				continue
			_manual_select.add_item(candidate["name"])
			var item := _manual_select.item_count - 1
			_manual_select.set_item_metadata(item, id)
			if binding == id:
				_manual_select.select(item)
	else:
		_manual_select.disabled = true

	for slot in 3:
		var pick := _quick_selects[slot]
		pick.clear()
		pick.add_item("空槽")
		pick.set_item_metadata(0, {})
		pick.select(0)
		var equipped := _player.knowledge.shortcut_spell(slot)
		for spell: Dictionary in _spells:
			var progress: Dictionary = _player.knowledge.mastery_progress(spell["id"])
			var mastered: bool = _player.knowledge.is_mastered(spell["id"])
			pick.add_item(spell["name"] + ("" if mastered else " %d/%d" % [progress["current"], progress["required"]]))
			var item := pick.item_count - 1
			pick.set_item_metadata(item, spell)
			pick.set_item_disabled(item, not mastered)
			if not equipped.is_empty() and equipped["id"] == spell["id"]:
				pick.select(item)
	_syncing_proxies = false


func _rebuild_recipe_strip() -> void:
	for child in _recipe_strip.get_children():
		child.queue_free()
	if _recipes.is_empty():
		var empty := PanelContainer.new()
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty.add_theme_stylebox_override("panel", _nine_patch_style(REGION_PARCHMENT, 14, 10))
		_label(empty, "尚未收錄配方", 16, COL_INK_SOFT)
		_recipe_strip.add_child(empty)
		return
	for idx in _recipes.size():
		var recipe: Array[int] = []
		recipe.assign(_recipes[idx])
		var active := idx == _selected_recipe
		var has_named := _recipe_has_named(recipe)
		var holder := PanelContainer.new()
		holder.add_theme_stylebox_override("panel", _nine_patch_style(
			REGION_PLAQUE_HI if active else (REGION_PARCHMENT_HI if has_named else REGION_PARCHMENT), 10, 6))
		var content := HBoxContainer.new()
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		content.add_theme_constant_override("separation", 4)
		for i in recipe.size():
			content.add_child(_element_gem(recipe[i], 30))
		if has_named:
			content.add_child(_atlas_icon_control(REGION_STAR, Vector2(19, 19)))
		holder.add_child(content)

		var overlay := Button.new()
		overlay.flat = true
		overlay.focus_mode = Control.FOCUS_NONE
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		overlay.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		overlay.pressed.connect(func() -> void:
			_selected_recipe = idx
			_refresh_all())
		holder.add_child(overlay)
		_recipe_strip.add_child(holder)


func _rebuild_manual_cards() -> void:
	for child in _manual_cards.get_children():
		child.queue_free()
	if _recipes.is_empty():
		return
	var recipe: Array[int] = []
	recipe.assign(_recipes[_selected_recipe])
	var current_binding := _player.knowledge.manual_binding(recipe)
	var ordinary := SpellRules.resolve(recipe)

	var options: Array[Dictionary] = [{
		"id": "",
		"spell": ordinary,
		"tag": str(ordinary.get("name", "普通組招")),
		"tag_region": REGION_PLAQUE_PLAIN,
		"desc": _spell_desc(ordinary, false),
		"named": false,
	}]
	for id: String in _player.knowledge.catalog:
		var candidate := SpellRules.resolve(recipe, id, _player.knowledge.catalog)
		if candidate.is_empty() or not _player.knowledge.is_unlocked(id):
			continue
		options.append({
			"id": id,
			"spell": candidate,
			"tag": "秘術 · %s" % candidate["name"],
			"tag_region": REGION_RIBBON,
			"desc": _spell_desc(candidate, true),
			"named": true,
		})

	for opt: Dictionary in options:
		var opt_id: String = opt["id"]
		var spell: Dictionary = opt["spell"]
		var selected := current_binding == opt_id

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _nine_patch_style(
			REGION_PARCHMENT_HI if selected else REGION_PARCHMENT, 14, 12))

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)

		row.add_child(_spell_medallion(spell, 56, selected))

		var info := VBoxContainer.new()
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		row.add_child(info)

		var head := HBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.alignment = BoxContainer.ALIGNMENT_BEGIN
		head.add_theme_constant_override("separation", 6)
		info.add_child(head)

		head.add_child(_formula_row(spell.get("elements", []), 24))
		head.add_child(_stamp_tag(str(opt["tag"]), opt["tag_region"]))

		var desc := _label(info, opt["desc"], 15, COL_INK_SOFT)
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE

		if selected:
			row.add_child(_wax_seal("啟用"))
		else:
			var switch_lbl := _label(row, "選用", 15, COL_INK_SOFT)
			switch_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var overlay := Button.new()
		overlay.flat = true
		overlay.focus_mode = Control.FOCUS_NONE
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		overlay.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		overlay.pressed.connect(func() -> void:
			_player.knowledge.set_manual(recipe, opt_id)
			_refresh_all())
		card.add_child(overlay)
		_manual_cards.add_child(card)


func _rebuild_quick_slots() -> void:
	for child in _quick_slots_box.get_children():
		child.queue_free()
	for slot in 3:
		var equipped := _player.knowledge.shortcut_spell(slot)
		var active := slot == _active_quick_slot
		var has_spell := not equipped.is_empty()

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _nine_patch_style(
			REGION_PLAQUE_HI if active else REGION_PLAQUE_DARK, 10, 8))

		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 5)
		card.add_child(col)

		var slot_lbl := _label(col, "星槽 %s" % SLOT_ROMAN[slot], 14, COL_GOLD_HI if active else Color("#baa8cb"))
		slot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var icon_center := CenterContainer.new()
		icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(icon_center)
		if has_spell:
			icon_center.add_child(_spell_medallion(equipped, 52, active))
			var formula_wrap := CenterContainer.new()
			formula_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(formula_wrap)
			formula_wrap.add_child(_formula_row(equipped.get("elements", []), 20))
		else:
			icon_center.add_child(_empty_rune_socket(52, active))
			var name_lbl := _label(col, "未鑲嵌", 14, Color("#8a799e"))
			name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var overlay := Button.new()
		overlay.flat = true
		overlay.focus_mode = Control.FOCUS_NONE
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		overlay.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		overlay.pressed.connect(func() -> void:
			_active_quick_slot = slot
			_refresh_all())
		card.add_child(overlay)

		if has_spell:
			var corner := HBoxContainer.new()
			corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
			corner.alignment = BoxContainer.ALIGNMENT_END
			corner.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			var clear_btn := Button.new()
			clear_btn.text = "✕"
			clear_btn.focus_mode = Control.FOCUS_NONE
			clear_btn.custom_minimum_size = Vector2(24, 24)
			clear_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			clear_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			clear_btn.add_theme_font_size_override("font_size", 12)
			clear_btn.add_theme_color_override("font_color", COL_GOLD_HI)
			clear_btn.add_theme_stylebox_override("normal", _nine_patch_style(REGION_RIBBON, 2, 0))
			clear_btn.add_theme_stylebox_override("hover", _nine_patch_style(REGION_RIBBON_HI, 2, 0))
			clear_btn.pressed.connect(func() -> void:
				_player.knowledge.clear_shortcut(slot)
				_refresh_all())
			corner.add_child(clear_btn)
			card.add_child(corner)

		_quick_slots_box.add_child(card)


func _rebuild_spell_shelf() -> void:
	_shelf_title.text = "秘典藏書 ▸ 星槽 %s" % SLOT_ROMAN[_active_quick_slot]
	for child in _spell_shelf.get_children():
		child.queue_free()

	if _spells.is_empty():
		var empty := PanelContainer.new()
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty.add_theme_stylebox_override("panel", _nine_patch_style(REGION_PARCHMENT, 14, 12))
		_label(empty, "尚無熟練法術（命中 3 次解鎖）", 15, COL_INK_SOFT)
		_spell_shelf.add_child(empty)
		return

	var equipped_in_slot := _player.knowledge.shortcut_spell(_active_quick_slot)
	for spell: Dictionary in _spells:
		var spell_id: String = spell["id"]
		var progress: Dictionary = _player.knowledge.mastery_progress(spell_id)
		var mastered: bool = _player.knowledge.is_mastered(spell_id)
		var is_equipped: bool = not equipped_in_slot.is_empty() and str(equipped_in_slot.get("id", "")) == spell_id

		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", _nine_patch_style(
			REGION_PLAQUE_HI if is_equipped else (REGION_PARCHMENT_HI if mastered else REGION_PARCHMENT), 10, 8))

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		tile.add_child(row)

		row.add_child(_spell_medallion(spell, 42, is_equipped, not mastered))

		var info := VBoxContainer.new()
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)

		var top_row := HBoxContainer.new()
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.alignment = BoxContainer.ALIGNMENT_BEGIN
		top_row.add_theme_constant_override("separation", 6)
		info.add_child(top_row)
		top_row.add_child(_formula_row(spell.get("elements", []), 20))
		var nlbl := _label(top_row, spell["name"], 14, COL_GOLD_HI if is_equipped else COL_RIBBON)
		nlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var pip_row := HBoxContainer.new()
		pip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip_row.add_theme_constant_override("separation", 6)
		info.add_child(pip_row)
		var cur: int = mini(int(progress["current"]), int(progress["required"]))
		var req: int = int(progress["required"])
		var stars := ""
		for k in req:
			stars += "★" if k < cur else "☆"
		var star_lbl := _label(pip_row, stars, 14,
			COL_GOLD_HI if is_equipped else (Color("#c78a22") if mastered else COL_INK_FAINT))
		star_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var status_txt := "已鑲嵌" if is_equipped else ("可裝備" if mastered else "%d/%d" % [cur, req])
		var st_lbl := _label(pip_row, status_txt, 13,
			Color("#f5dca0") if is_equipped else (COL_RIBBON if mastered else COL_INK_FAINT))
		st_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE

		if mastered:
			var overlay := Button.new()
			overlay.flat = true
			overlay.focus_mode = Control.FOCUS_NONE
			overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			overlay.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			overlay.pressed.connect(func() -> void:
				if is_equipped:
					_player.knowledge.clear_shortcut(_active_quick_slot)
				else:
					_set_shortcut(_active_quick_slot, spell)
				_refresh_all())
			tile.add_child(overlay)

		_spell_shelf.add_child(tile)


func _style_preset_pills() -> void:
	for i in _preset_buttons.size():
		var pill := _preset_buttons[i]
		var on := is_equal_approx(_player.shield_hold_seconds, HOLD_PRESETS[i])
		pill.add_theme_color_override("font_color", COL_GOLD_HI if on else Color("#d2c4dc"))
		pill.add_theme_color_override("font_hover_color", Color.WHITE)
		var st := _nine_patch_style(REGION_RIBBON_HI if on else REGION_PLAQUE_PLAIN, 6, 3)
		pill.add_theme_stylebox_override("normal", st)
		pill.add_theme_stylebox_override("hover", _nine_patch_style(REGION_RIBBON_HI if on else REGION_PLAQUE_HI, 6, 3))
		pill.add_theme_stylebox_override("pressed", st)


# ---------- 實體古書外殼、羊皮紙頁與純像素元件繪製 ----------

func _draw_backdrop(canvas: Control) -> void:
	var sz := canvas.size
	canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.035, 0.024, 0.06, 0.80))
	for i in 18:
		var phase := fposmod(_anim_t * (0.06 + float(i % 4) * 0.02) + float(i) * 0.167, 1.0)
		var x := fposmod(sin(float(i) * 21.3) * 437.5, 1.0) * sz.x
		var y := sz.y * (1.0 - phase)
		var alpha := sin(phase * PI) * 0.36
		var col := Color(0.98, 0.85, 0.52, alpha) if i % 2 == 0 else Color(0.78, 0.52, 1.0, alpha)
		canvas.draw_rect(Rect2(Vector2(snappedf(x, 4.0), snappedf(y, 4.0)), Vector2(4, 4)), col)


func _draw_grimoire_book(c: Control) -> void:
	var r := Rect2(Vector2.ZERO, c.size.round())
	c.draw_rect(Rect2(r.position + Vector2(10, 14), r.size), Color(0.02, 0.01, 0.04, 0.62))

	if not _settings_only:
		var rx := roundf(r.size.x * 0.5 - 14.0)
		var ry := r.size.y - 8.0
		c.draw_rect(Rect2(rx, ry, 28, 30), COL_RIBBON)
		c.draw_rect(Rect2(rx, ry + 30, 10, 8), COL_RIBBON)
		c.draw_rect(Rect2(rx + 18, ry + 30, 10, 8), COL_RIBBON)
		c.draw_rect(Rect2(rx + 2, ry, 2, 34), COL_GOLD)
		c.draw_rect(Rect2(rx + 24, ry, 2, 34), COL_GOLD)

	_draw_pixel_frame(c, r, COL_LEATHER, COL_GOLD_DARK, COL_LEATHER_HI, COL_LEATHER_DARK)

	var pages_rect := Rect2(r.position + Vector2(18, 12), r.size - Vector2(36, 26))
	c.draw_rect(Rect2(pages_rect.position + Vector2(-6, 4), pages_rect.size + Vector2(12, 6)), COL_PAGE_SHADE)
	c.draw_rect(Rect2(pages_rect.position + Vector2(-3, 2), pages_rect.size + Vector2(6, 3)), COL_PAGE_ALT)
	c.draw_rect(pages_rect, COL_PAGE)
	c.draw_rect(pages_rect, COL_PAGE_SHADE, false, 4.0)
	c.draw_rect(pages_rect.grow(-8.0), Color(COL_GOLD_DARK.r, COL_GOLD_DARK.g, COL_GOLD_DARK.b, 0.35), false, 2.0)

	for i in 28:
		var px := pages_rect.position.x + fposmod(sin(float(i) * 37.1) * 913.0, 1.0) * pages_rect.size.x
		var py := pages_rect.position.y + fposmod(cos(float(i) * 19.7) * 731.0, 1.0) * pages_rect.size.y
		c.draw_rect(Rect2(Vector2(snappedf(px, 4.0), snappedf(py, 4.0)), Vector2(4, 4)), Color(0.70, 0.58, 0.40, 0.20))

	if not _settings_only:
		var mid := roundf(r.size.x * 0.5)
		for step in 5:
			var w := float(36 - step * 6)
			var a := 0.08 + float(step) * 0.055
			c.draw_rect(Rect2(mid - w * 0.5, pages_rect.position.y, w, pages_rect.size.y), Color(0.26, 0.16, 0.12, a))
		c.draw_rect(Rect2(mid - 1.0, pages_rect.position.y, 2.0, pages_rect.size.y), Color(0.24, 0.14, 0.12, 0.58))
		for by: float in [pages_rect.position.y - 4.0, pages_rect.end.y - 10.0]:
			_draw_pixel_frame(c, Rect2(mid - 16, by, 32, 14), COL_GOLD, COL_GOLD_DARK, COL_GOLD_HI, COL_GOLD_DARK)

	_draw_brass_corner(c, r.position, Vector2(1, 1))
	_draw_brass_corner(c, Vector2(r.end.x, r.position.y), Vector2(-1, 1))
	_draw_brass_corner(c, Vector2(r.position.x, r.end.y), Vector2(1, -1))
	_draw_brass_corner(c, r.end, Vector2(-1, -1))


func _draw_brass_corner(c: Control, origin: Vector2, dir: Vector2) -> void:
	var arm_h := Rect2(origin, Vector2(dir.x * 38.0, dir.y * 12.0)).abs()
	var arm_v := Rect2(origin, Vector2(dir.x * 12.0, dir.y * 38.0)).abs()
	c.draw_rect(arm_h, COL_GOLD)
	c.draw_rect(arm_v, COL_GOLD)
	c.draw_rect(arm_h, COL_GOLD_DARK, false, 2.0)
	c.draw_rect(arm_v, COL_GOLD_DARK, false, 2.0)
	var hi := Rect2(origin + dir * 2.0, Vector2(dir.x * 8.0, dir.y * 8.0)).abs()
	c.draw_rect(hi, COL_GOLD_HI)
	# 像素方形鉚釘（取代平滑 draw_circle）
	var r1 := (origin + Vector2(dir.x * 26.0, dir.y * 6.0) - Vector2(2, 2)).round()
	var r2 := (origin + Vector2(dir.x * 6.0, dir.y * 26.0) - Vector2(2, 2)).round()
	c.draw_rect(Rect2(r1, Vector2(4, 4)), COL_GOLD_HI)
	c.draw_rect(Rect2(r2, Vector2(4, 4)), COL_GOLD_HI)


func _draw_pixel_frame(c: Control, r: Rect2, fill: Color, border: Color, hi: Color, lo: Color) -> void:
	c.draw_rect(r, fill)
	c.draw_rect(Rect2(r.position + Vector2(4, 4), Vector2(r.size.x - 8, 4)), hi)
	c.draw_rect(Rect2(r.position + Vector2(4, r.size.y - 8), Vector2(r.size.x - 8, 4)), lo)
	c.draw_rect(r, border, false, 4.0)


func _draw_any_element_icon(c: Control, element: int, center: Vector2, px: float, tint: Color = Color.WHITE) -> void:
	var base_idx := Elements.ICON_ORDER.find(element)
	var atlas: Texture2D = ELEMENT_ICONS
	var col := base_idx
	if base_idx < 0:
		col = Elements.FUSED_ICON_ORDER.find(element)
		atlas = FUSED_ELEMENT_ICONS
	if col < 0:
		return
	var tile := float(atlas.get_height())
	var src := Rect2(Vector2(col * tile, 0), Vector2(tile, tile))
	var icon_sz := (Vector2.ONE * px).round()
	c.draw_texture_rect_region(atlas, Rect2((center - icon_sz * 0.5).round(), icon_sz), src, tint)


func _formula_row(elements: Array, px: int) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 3)
	for e in elements:
		box.add_child(_element_gem(int(e), px))
	return box


func _element_gem(element: int, px: int) -> Control:
	var col := Elements.color(element)
	var is_base := Elements.is_base(element)
	return _make_icon_canvas(Vector2(px, px), func(c: Control) -> void:
		var dst := Rect2(Vector2.ZERO, c.size.round())
		var m := (c.size * 0.5).round()
		if is_base:
			c.draw_texture_rect_region(HUD_ATLAS, dst, REGION_MEDALLION_WELL, col.darkened(0.32))
			c.draw_texture_rect_region(HUD_ATLAS, dst, REGION_MEDALLION_GOLD, Color.WHITE)
		else:
			c.draw_texture_rect_region(HUD_ATLAS, dst, REGION_DIAMOND_SOCKET, col.lightened(0.25))
		_draw_any_element_icon(c, element, m, roundf(px * 0.66))
	)


func _spell_medallion(spell: Dictionary, px: int, active: bool, dimmed: bool = false) -> Control:
	var dominant: int = spell["dominant"]
	var is_named: bool = not str(spell.get("id", "")).begins_with(SpellRules.ORDINARY_PREFIX)
	var col := Elements.color(dominant)
	if dimmed:
		col = col.lerp(Color("#6b6278"), 0.55)
	return _make_icon_canvas(Vector2(px, px), func(c: Control) -> void:
		var dst := Rect2(Vector2.ZERO, c.size.round())
		var m := (c.size * 0.5).round()
		c.draw_texture_rect_region(HUD_ATLAS, Rect2(dst.position + Vector2(0, 2), dst.size), REGION_MEDALLION_WELL, Color(0.06, 0.03, 0.08, 0.45))
		c.draw_texture_rect_region(HUD_ATLAS, dst, REGION_MEDALLION_WELL, col.darkened(0.28 if not active else 0.12))
		c.draw_texture_rect_region(HUD_ATLAS, dst, REGION_MEDALLION_GOLD if (active or is_named) else REGION_MEDALLION_NEUTRAL,
			Color.WHITE if (active or is_named) else col.lightened(0.32))
		_draw_any_element_icon(c, dominant, m, roundf(px * 0.62), Color(1, 1, 1, 0.62 if dimmed else 1.0))
		if is_named:
			c.draw_texture_rect_region(HUD_ATLAS, Rect2((c.size - Vector2(19, 19)).round(), Vector2(19, 19)), REGION_STAR)
	)


func _empty_rune_socket(px: int, active: bool) -> Control:
	return _make_icon_canvas(Vector2(px, px), func(c: Control) -> void:
		var dst := Rect2(Vector2.ZERO, c.size.round())
		c.draw_texture_rect_region(HUD_ATLAS, dst, REGION_EMPTY_SOCKET, Color.WHITE if active else Color(0.82, 0.78, 0.86, 0.92))
	)


func _wax_seal(text: String) -> Control:
	return _make_icon_canvas(Vector2(56, 56), func(c: Control) -> void:
		var dst := Rect2(Vector2.ZERO, c.size.round())
		c.draw_texture_rect_region(HUD_ATLAS, Rect2(dst.position + Vector2(2, 3), dst.size), REGION_WAX_SEAL, Color(0.10, 0.03, 0.05, 0.40))
		c.draw_texture_rect_region(HUD_ATLAS, dst, REGION_WAX_SEAL)
		var f := ThemeDB.fallback_font
		var ts := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		c.draw_string(f, (c.size * 0.5 + Vector2(-ts.x * 0.5, ts.y * 0.30)).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, COL_GOLD_HI)
	)


func _atlas_slice(region: Rect2, upscale: int = 1) -> ImageTexture:
	var src_img := HUD_ATLAS.get_image()
	var sub := src_img.get_region(Rect2i(region.position, region.size))
	if upscale > 1:
		sub.resize(int(region.size.x) * upscale, int(region.size.y) * upscale, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(sub)


func _atlas_icon_control(region: Rect2, min_sz: Vector2) -> Control:
	return _make_icon_canvas(min_sz, func(c: Control) -> void:
		c.draw_texture_rect_region(HUD_ATLAS, Rect2(Vector2.ZERO, c.size.round()), region)
	)


func _nine_patch_style(region: Rect2, pad_x: int = 8, pad_y: int = 6) -> StyleBoxTexture:
	var atlas_tex := AtlasTexture.new()
	atlas_tex.atlas = HUD_ATLAS
	atlas_tex.region = region
	var st := StyleBoxTexture.new()
	st.texture = atlas_tex
	st.texture_margin_left = 8
	st.texture_margin_right = 8
	st.texture_margin_top = 8
	st.texture_margin_bottom = 8
	st.content_margin_left = pad_x
	st.content_margin_right = pad_x
	st.content_margin_top = pad_y
	st.content_margin_bottom = pad_y
	return st


# ---------- 資料與簡潔文字工具 ----------

func _preferred_recipe_index() -> int:
	for idx in _recipes.size():
		var recipe: Array[int] = []
		recipe.assign(_recipes[idx])
		if _recipe_has_named(recipe):
			return idx
	return 0


func _recipe_has_named(recipe: Array[int]) -> bool:
	for id: String in _player.knowledge.catalog:
		if _player.knowledge.is_unlocked(id) and not SpellRules.resolve(recipe, id, _player.knowledge.catalog).is_empty():
			return true
	return false


func _add_recipe(recipe: Array) -> void:
	var typed: Array[int] = []
	typed.assign(recipe)
	var key := SpellRules.recipe_key(typed)
	for existing: Array in _recipes:
		var other: Array[int] = []
		other.assign(existing)
		if SpellRules.recipe_key(other) == key:
			return
	_recipes.append(typed)


func _set_shortcut(slot: int, spell: Dictionary) -> void:
	if spell.is_empty():
		_player.knowledge.clear_shortcut(slot)
	else:
		var recipe: Array[int] = []
		recipe.assign(spell["elements"])
		_player.knowledge.equip_shortcut(slot, recipe, "" if spell["id"].begins_with("ordinary:") else spell["id"])


func _recipe_label(recipe: Array) -> String:
	var names := PackedStringArray()
	for element: int in recipe:
		names.append(Elements.display_name(element))
	return "＋".join(names)


func _spell_desc(spell: Dictionary, is_named: bool) -> String:
	if spell.get("kind") == "rain":
		return "露天降雨 · 淋濕全場並滅火"
	if is_named:
		return "具名秘術"
	var style := str(spell.get("combo_style", ""))
	if COMBO_TAGS.has(style):
		return COMBO_TAGS[style]
	var dom: int = spell["dominant"]
	match dom:
		Elements.Type.MIST: return "水霧擴散 · 遮蔽鎖定"
		Elements.Type.STEAM: return "高壓熱蒸氣 · 強擊退"
		Elements.Type.LAVA: return "熔岩火池 · 遇水凝障"
		Elements.Type.WOOD: return "荊蔓纏繞 · 遇火強燃"
		Elements.Type.POISON: return "腐蝕毒潭 · 持續毒傷"
		Elements.Type.PLASMA: return "高能貫穿電漿束"
		Elements.Type.CRYSTAL: return "折射菱晶構造"
		Elements.Type.SUPERCONDUCT: return "超導磁場 · 導電破防"
		Elements.Type.METAL: return "導電金屬構造"
		Elements.Type.LIGHT: return "淨化光束 · 驅霧激晶"
		Elements.Type.MAGNETISM: return "磁力吸斥金屬與礦車"
		Elements.Type.MAGIC_CRYSTAL: return "蓄能折射魔晶"
		Elements.Type.LIFE: return "生命脈衝回血"
		Elements.Type.WATER: return "扇形水流 · 潮濕擊退"
		Elements.Type.FIRE: return "火焰投射 · 點燃目標"
		Elements.Type.ICE: return "寒霜噴射 · 留地寒氣"
		Elements.Type.LIGHTNING: return "雙圈連鎖閃電"
		Elements.Type.EARTH: return "重岩投射 · 碎冰破殼"
		_: return "秘法能量光束"


func _page_heading(parent: VBoxContainer, title: String, subtitle: String, tag_region: Rect2) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	row.add_child(_atlas_icon_control(REGION_STAR, Vector2(19, 19)))
	_label(row, title, 23, COL_INK)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	row.add_child(_stamp_tag(subtitle, tag_region))


func _ink_divider(parent: VBoxContainer) -> void:
	var d := Control.new()
	d.custom_minimum_size.y = 8
	d.draw.connect(func() -> void:
		var mid := roundf(d.size.x * 0.5)
		d.draw_rect(Rect2(0, 3, maxf(0.0, mid - 14.0), 2), Color(COL_INK_FAINT.r, COL_INK_FAINT.g, COL_INK_FAINT.b, 0.45))
		d.draw_rect(Rect2(mid + 14.0, 3, maxf(0.0, d.size.x - mid - 14.0), 2), Color(COL_INK_FAINT.r, COL_INK_FAINT.g, COL_INK_FAINT.b, 0.45))
		d.draw_rect(Rect2(mid - 4.0, 1, 8, 6), COL_GOLD_DARK)
	)
	parent.add_child(d)


func _stamp_tag(text: String, region: Rect2) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _nine_patch_style(region, 8, 2))
	var l := _label(p, text, 13, COL_GOLD_HI)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _make_icon_canvas(min_size: Vector2, draw_cb: Callable) -> Control:
	var c := Control.new()
	c.custom_minimum_size = min_size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.draw.connect(draw_cb.bind(c))
	return c


func _label(parent: Node, text: String, size: int, color: Color = COL_INK) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label
