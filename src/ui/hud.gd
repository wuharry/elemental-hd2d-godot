extends CanvasLayer
## 手機 HUD（HD-2D 純像素鍛金圓章與九宮格牌匾風格）：
## 所有底框、圓章、鎖鏈、掛鎖、傳送門、法典、齒輪與搖桿皆取自 tools/gen_ui_atlas.gd 產出的像素圖集，
## 與 element_icons.png 保持一致的最近鄰像素密度與 #242336 墨色描邊（BLUEPRINT A2、A5；GAME_QUALITY 一致與克制）。

signal interaction_requested
signal element_replacement_requested(slot: int, element: int)
signal season_requested(season_name: String)
signal weather_toggled
signal settings_requested

## DRAFT：內圈佔搖桿半徑的比例，需要實機測試後才定（規則文件第 5 節）。
const AIM_INNER_RATIO := Player.AIM_INNER_RATIO
const TAP_SECONDS := 0.35
const HUD_ATLAS: Texture2D = preload("res://assets/ui/hud_atlas.png")
const AWARENESS_MARKS: Texture2D = preload("res://assets/ui/awareness.png")
const PHYSICAL_ICONS: Texture2D = preload("res://assets/ui/physical.png")
const Action := PhysicalCombat.Action
const SNEAK_ICON := 6
const STAFF_ICON := 14
const AMBUSH_ICON := 9
const GLYPH_TILE := 19

enum Glyph {
	FUSE_IDLE = 0,
	FUSE_READY = 1,
	LOCKED = 2,
	PORTAL = 3,
	BOOK = 4,
	TURRET = 5,
	SETTINGS = 6,
	HP_GEM = 7,
	STAR = 8,
	SUNDIAL = 9,
	SHIELD = 10,
	ARROW_RIGHT = 11,
	WARDROBE = 12,
}

const REGION_PLAQUE_DARK := Rect2(0, 24, 24, 24)
const REGION_PLAQUE_HI := Rect2(28, 24, 24, 24)
const REGION_PLAQUE_PLAIN := Rect2(56, 24, 24, 24)
const REGION_MEDALLION_GOLD := Rect2(84, 24, 32, 32)
const REGION_MEDALLION_WELL := Rect2(120, 24, 32, 32)
const REGION_MEDALLION_GLOW := Rect2(156, 24, 36, 36)
const REGION_MEDALLION_NEUTRAL := Rect2(196, 24, 32, 32)
const REGION_STICK_BASE := Rect2(0, 62, 64, 64)
const REGION_STICK_KNOB := Rect2(68, 62, 24, 24)
const REGION_HEALTH := Rect2(0, 128, 192, 40)
const REGION_BELT := Rect2(0, 168, 192, 48)
const REGION_THIN_RIM := Rect2(196, 128, 32, 32)
const REGION_KEY := Rect2(196, 168, 18, 16)
const REGION_WIDE_KEY := Rect2(216, 168, 32, 16)
const REGION_TARGET := Rect2(196, 184, 60, 16)
const REGION_POINTER := Rect2(196, 200, 15, 10)
const REGION_MINOR := Rect2(216, 200, 26, 7)
const QUICK_KEYS := ["Z", "X", "C"]

const SHORTCUT_LABELS := {
	"go_plaza": "升至廣場",
	"go_dungeon": "降至地牢",
	"go_falls": "下至瀑谷",
	"go_cavern_entry": "登上寒崖",
	"go_wind_gorge": "降至風峽",
	"go_frost_belfry": "升至霜鐘",
	"go_root_hollow": "登回根窟",
	"go_sunken_crypt": "下至古墓",
	"go_astral_nexus": "升至主殿",
	"go_ash_foundry": "降至熔爐",
}
const INTERACTION_LABELS := {
	"unlock_sluice": "扳開水閘",
	"unlock_lift": "啟動吊籠",
	"unlock_gorge_winch": "降下崖籠",
	"unlock_crypt_grate": "扳開墓閘",
	"unlock_abyss_lift": "啟動星籠",
	"to_altar": "進入祭壇",
	"to_village": "返回村莊",
	"go_village": "返回村莊",
	"go_tavern": "爐火旅店",
	"go_inn_west": "旅人單間",
	"go_inn_middle": "雙床客房",
	"go_inn_east": "商旅套房",
	"go_tailor": "月梭裁縫",
	"go_bakery": "石窯麵包",
	"go_apothecary": "坩堝藥房",
	"go_dyeworks": "水車染坊",
	"go_clocktower": "鐘塔星室",
	"go_sewer": "地下水道",
	"go_market": "彩棚市集",
	"go_dye_quay": "風染水巷",
	"go_wind_gorge": "銅羽風峽",
	"go_root_hollow": "垂燈根窟",
	"go_plaza": "鐘塔廣場",
	"go_falls": "螢光瀑谷",
	"go_forest": "前往森林河谷",
	"go_frost_pass": "前往霜林古道",
	"go_snow": "前往雪原吊橋",
	"go_cavern_entry": "前往寒崖前庭",
	"go_dungeon": "前往地下城大廳",
	"go_lava_mine": "前往熔岩礦坑",
	"go_astral_nexus": "星環主殿",
	"go_frost_belfry": "霜鐘斷崖",
	"go_storm_terrace": "鳴雷高地",
	"go_prism_vault": "稜光晶窟",
	"go_sunken_crypt": "沉水古墓",
	"go_ash_foundry": "灰燼熔爐",
	"warp_nexus": "歸返主殿",
	"warp_arch_forest": "傳往翠林",
	"warp_arch_belfry": "傳往霜鐘",
	"warp_arch_crypt": "傳往古墓",
	"warp_arch_foundry": "傳往熔爐",
	"attune_arch_forest": "共鳴界碑",
	"attune_arch_belfry": "共鳴界碑",
	"attune_arch_crypt": "共鳴界碑",
	"attune_arch_foundry": "共鳴界碑",
	"inspect_arch_forest": "沉睡碑文",
	"inspect_arch_belfry": "沉睡碑文",
	"inspect_arch_crypt": "沉睡碑文",
	"inspect_arch_foundry": "沉睡碑文",
	"rest_hearth": "楔火休憩",
	"go_workshop": "穿越結界",
	"go_shadow_court": "推開暗門",
	"mage_workshop": "魔法工作台",
	"shadow_court": "黑市商人",
	"wardrobe": "照鏡試衣",
	"rain_book": "研讀秘術書",
	"training_turret": "試煉魔像",
}
const StatusMarks := preload("res://src/ui/status_marks.gd")
const STATUS_ICONS: Texture2D = preload("res://assets/ui/status_marks.png")
const COL_PLAQUE := Color("#231830")
const COL_PLAQUE_HI := Color("#39284d")
const COL_GOLD := Color("#dfb15b")
const COL_GOLD_BRIGHT := Color("#fce49c")
const COL_GOLD_DARK := Color("#7d5422")

var aim_points: Callable
var _aim_ends := PackedVector3Array()
var _aim_spell := {}
var _player: Player
var _rig: CameraRig
var _dev_time: TimeOfDay
var _canvas: Control
var _font: Font

var _widgets: Array[Dictionary] = []
## touch index → widget
var _touches: Dictionary = {}
var _reject_time := 0.0
var _coin_time := 0.0
var _coins := 0
var _toast := ""
var _toast_time := 0.0
var _focus_id := 0
var _focus_enemy: ElementalEnemy
var _focus_ring := Sprite3D.new()
var _plate_layout := preload("res://src/ui/enemy_plate_layout.gd").new()
var _scene_toast := false
var _interaction := ""
var _via_shortcut := false
var _altar_element := -1
var _interact_widget: Dictionary = {}
var _supports_seasons := true
var _season := "summer"
var _outdoor := true
var _anim_t := 0.0
var _hp_fraction := 1.0
var _damage_tail := 1.0
var _damage_hold := 0.0
var _slot_flash := 0.0
var _show_keys := not OS.has_feature("mobile")
## 只在 DEV 模式建立驗收環境鍵。
var _env_drawer_open := false

const SEASON_COLORS := {
	"spring": Color("#f2a6c4"),
	"summer": Color("#7ac46a"),
	"autumn": Color("#e89a44"),
	"winter": Color("#9ec8f0"),
}


func setup(player: Player, rig: CameraRig, dev_time: TimeOfDay = null) -> void:
	_player = player
	_rig = rig
	_dev_time = dev_time
	_font = ThemeDB.fallback_font
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_hud)
	add_child(_canvas)
	_focus_ring.texture = HUD_ATLAS
	_focus_ring.region_enabled = true
	_focus_ring.region_rect = Rect2(192, 92, 32, 32)
	_focus_ring.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_focus_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_focus_ring.hide()
	add_child(_focus_ring)
	visibility_changed.connect(_sync_focus_ring)
	_player.queue.changed.connect(_canvas.queue_redraw.unbind(1))
	_player.queue.added.connect(_flash_last_slot.unbind(2))
	_player.queue.fused.connect(_flash_last_slot.unbind(1))
	_player.queue.rejected.connect(func() -> void: _reject_time = 0.24)
	_player.style_changed.connect(_layout)
	_player.kit.changed.connect(_sync_belt)
	_player.kit.layout_changed.connect(_layout)
	_player.loadout_changed.connect(_canvas.queue_redraw)
	_player.notice.connect(_say)
	_player.cast_denied.connect(_say.bind(true))
	_player.casting_changed.connect(_canvas.queue_redraw)
	_player.knowledge.changed.connect(_canvas.queue_redraw)
	if _dev_time != null:
		_dev_time.changed.connect(_canvas.queue_redraw.unbind(1))
		_dev_time.weather_changed.connect(_canvas.queue_redraw.unbind(1))
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	_widgets.clear()
	_touches.clear()
	_player.kit.cancel()
	_player.cancel_element_holds()
	_interact_widget = {}
	_player.move_input = Vector2.ZERO
	_player.aim_input = Vector2.ZERO
	var move_c := Vector2(230, size.y - 230)
	var aim_c := Vector2(size.x - 320, size.y - 270)
	if _player.physical_enabled:
		_physical_layout(size - Vector2(236, 250))
	else:
		_mage_layout(aim_c)
	_widgets.append({"kind": "settings", "c": Vector2(58, 58), "r": 28.0})
	if _dev_time != null:
		_add_environment_widgets(size)
	# 搖桿的擴大命中區要排在實際按鍵之後，避免吃掉融合鍵靠內側的點按。
	_widgets.append({"kind": "move", "c": move_c, "r": 135.0, "v": Vector2.ZERO})
	if not _player.physical_enabled:
		_widgets.append({"kind": "aim", "c": aim_c, "r": 125.0, "v": Vector2.ZERO})
	_update_interact_widget()
	_canvas.queue_redraw()


func _mage_layout(aim_c: Vector2) -> void:
	var angles := [125.0, 160.0, 195.0, 230.0]
	for i in _player.loadout.size():
		var a := deg_to_rad(angles[i])
		var c := aim_c + Vector2(cos(a), -sin(a)) * 228.0
		_widgets.append({"kind": "element", "c": c, "r": 54.0, "slot": i})
	var fa := deg_to_rad(58.0)
	_widgets.append({"kind": "fuse", "c": aim_c + Vector2(cos(fa), -sin(fa)) * 215.0, "r": 58.0})
	for i in 3:
		_widgets.append({"kind": "quick", "c": aim_c + Vector2((i - 1) * 118.0, -352.0 + absf(i - 1) * 22.0), "r": 40.0, "slot": i})


func _physical_layout(center: Vector2) -> void:
	_widgets.append({"kind": "physical", "action": Action.ATTACK, "c": center, "r": 96.0})
	_widgets.append({"kind": "sneak", "c": Vector2(416, center.y - 120), "r": 54.0})
	var kit := _player.kit
	var angles := [171.0, 129.0, 87.0, 213.0]
	for slot in kit.slots.size():
		var binding := kit.slots[slot]
		var offset: Vector2
		if slot < 4:
			offset = Vector2.RIGHT.rotated(-deg_to_rad(angles[slot])) * 202.0
		else:
			offset = Vector2(151, [-140, 0, -280, -420][slot - 4])
		var button := {"slot": slot, "binding": binding, "c": (center + offset).round(), "r": 55.0 if slot < 4 else 50.0}
		if FieldKit.SKILLS.has(binding):
			button.kind = "physical"
			button.action = FieldKit.SKILLS[binding]
		else:
			button.kind = "item"
			button.item = kit.item_for(binding)
		_widgets.append(button)
	_widgets.append({"kind": "cycle", "c": center + Vector2(36, -420), "r": 41.0})
	_sync_belt()


func _sync_belt() -> void:
	var kit := _player.kit
	for w in _widgets:
		if w.kind == "item" and w.binding == "dart":
			w.item = kit.needle
		elif w.kind == "cycle":
			w.hidden = "dart" not in kit.slots or kit.owned.filter(func(id: int) -> bool: return id >= FieldKit.Item.POISON).size() < 2
	_canvas.queue_redraw()


func _add_environment_widgets(size: Vector2) -> void:
	_widgets.append({"kind": "env_toggle", "c": Vector2(size.x - 58.0, 58.0), "r": 28.0})
	var hide_env := not _env_drawer_open
	for i in TimeOfDay.ORDER.size():
		_widgets.append({"kind": "time", "c": Vector2(size.x - 130.0 - (3 - i) * 68.0, 58.0), "r": 28.0, "time": TimeOfDay.ORDER[i], "hidden": hide_env})
	if _outdoor:
		_widgets.append({"kind": "weather", "c": Vector2(size.x - 58.0, 122.0), "r": 25.0, "hidden": hide_env})
	if _supports_seasons:
		for i in SceneDef.SEASONS.size():
			_widgets.append({"kind": "season", "c": Vector2(size.x - 122.0 - (3 - i) * 60.0, 122.0), "r": 25.0, "season": SceneDef.SEASONS[i], "hidden": hide_env})


func set_environment_state(supports_seasons: bool, season_name: String, outdoor: bool) -> void:
	var layout_changed := supports_seasons != _supports_seasons or outdoor != _outdoor
	_supports_seasons = supports_seasons
	_season = season_name
	_outdoor = outdoor
	if layout_changed and _dev_time != null:
		_layout()
	else:
		_canvas.queue_redraw()


## 移動穿過互動邊界時，只撤換屬於舊地點的按鍵與觸控，讓搖桿持續跟著手指。
func set_interaction(action: String, altar_element: int, via_shortcut := false) -> void:
	if action != _interaction or _via_shortcut != via_shortcut:
		_interaction = action
		_via_shortcut = via_shortcut
		_update_interact_widget()
		_canvas.queue_redraw()
	if altar_element != _altar_element:
		_altar_element = altar_element
		_player.cancel_element_holds()
		for i: int in _touches.keys():
			if _touches[i]["kind"] == "element":
				_touches.erase(i)
		_canvas.queue_redraw()


func _update_interact_widget() -> void:
	if not _interact_widget.is_empty():
		_widgets.erase(_interact_widget)
		for i: int in _touches.keys():
			if _touches[i] == _interact_widget:
				_touches.erase(i)
		_interact_widget = {}
	if not INTERACTION_LABELS.has(_interaction):
		return
	var size := get_viewport().get_visible_rect().size
	_interact_widget = {"kind": "interact", "c": size - Vector2(165, 81), "extent": Vector2(119, 42)}
	_widgets.push_front(_interact_widget)


func _flash_last_slot() -> void:
	_slot_flash = 0.22


func _process(delta: float) -> void:
	_anim_t += delta
	_reject_time = maxf(0.0, _reject_time - delta)
	_coin_time = maxf(0.0, _coin_time - delta)
	_toast_time = maxf(0.0, _toast_time - delta)
	_slot_flash = maxf(0.0, _slot_flash - delta)
	_tick_health(delta)
	_sync_focus_ring()
	_canvas.queue_redraw()


## 用世界座標標出真正被鎖定的怪。前景會遮住環，血條避讓時環仍貼著腳。
func _sync_focus_ring() -> void:
	if not visible or not is_instance_valid(_focus_enemy) or not _focus_enemy.active() or not _focus_enemy.is_visible_in_tree():
		_focus_ring.hide()
		return
	_focus_ring.global_position = _focus_enemy.global_position + Vector3.UP * 0.055
	_focus_ring.rotation = Vector3(-PI * 0.5, _rig.yaw(), 0.0)
	_focus_ring.pixel_size = 0.063 if _focus_enemy.kind == "stone_golem" else 0.051
	_focus_ring.modulate = Color(1, 1, 1, 0.92 + 0.08 * sin(_anim_t * 5.0))
	_focus_ring.show()


## 血量立即更新，短暫留下這一擊失去的部分。回復或重生直接同步。
func _tick_health(delta: float) -> void:
	var state := _player.combat_state
	var fraction := clampf(state.health / maxf(state.max_health, 1.0), 0.0, 1.0)
	if fraction < _hp_fraction:
		_damage_hold = 0.18
	elif fraction > _hp_fraction:
		_damage_tail = fraction
		_damage_hold = 0.0
	_hp_fraction = fraction
	if _damage_hold > 0.0:
		_damage_hold -= delta
	else:
		_damage_tail = move_toward(_damage_tail, fraction, delta * 1.45)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_press(touch.index, touch.position)
		elif touch.canceled:
			if _touches.has(touch.index):
				_player.finish_element_hold("touch_%d" % touch.index, true)
				var widget: Dictionary = _touches[touch.index]
				if _player.kit.source == "touch_%d" % touch.index:
					_player.kit.cancel()
				_touches.erase(touch.index)
				if widget["kind"] in ["move", "aim"]:
					widget["v"] = Vector2.ZERO
					if widget["kind"] == "move":
						_player.move_input = Vector2.ZERO
						_player.clear_entrance()
					else:
						_player.aim_input = Vector2.ZERO
						_player.cancel_cast_selection()
				_canvas.queue_redraw()
		else:
			_release(touch.index, touch.position)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_drag(drag.index, drag.position)


func _press(index: int, pos: Vector2) -> void:
	for w in _widgets:
		if _contains_point(w, pos) and not _touches.values().has(w):
			w["t0"] = Time.get_ticks_msec()
			w["moved"] = false
			_touches[index] = w
			if w.kind == "item" and not _player.begin_item(w.item, "touch_%d" % index):
				_touches.erase(index)
				get_viewport().set_input_as_handled()
				return
			if w["kind"] == "physical":
				w.ambush = _player.physical.ambush
				# 手指按下時記住提示的敵人，放開時不可換人或改成處決。
				w.confirmation = _player.physical.prompt_id() if w.action == Action.ATTACK else 0
			if w["kind"] == "element" and _altar_element < 0:
				_player.begin_element_hold("touch_%d" % index, w["slot"])
			_drag(index, pos)
			_canvas.queue_redraw()
			get_viewport().set_input_as_handled()
			return


func _contains_point(w: Dictionary, pos: Vector2) -> bool:
	if w.get("hidden", false):
		return false
	var center: Vector2 = w["c"]
	if w.has("extent"):
		var extent: Vector2 = w["extent"]
		return Rect2(center - extent, extent * 2.0).has_point(pos)
	var reach: float = w["r"] * (1.35 if w["kind"] in ["move", "aim"] else 1.0)
	return pos.distance_to(center) <= reach


func _drag(index: int, pos: Vector2) -> void:
	if not _touches.has(index):
		return
	var w: Dictionary = _touches[index]
	if w.kind == "item":
		if _player.kit.source == "touch_%d" % index:
			var offset: Vector2 = pos - w.c
			if offset.length() > w.r * 0.55:
				w.moved = true
				# 右側離螢幕邊緣剩 85 px，所有方向都要能拖到最遠。
				_player.kit.aim = _to_world(offset) * minf(offset.length() / 78.0, 1.0)
			else:
				_player.kit.aim = Vector3.ZERO
		return
	if w["kind"] in ["element", "physical", "sneak"] and not _contains_point(w, pos):
		_player.finish_element_hold("touch_%d" % index, true)
		_touches.erase(index)
		return
	if w["kind"] == "move" or w["kind"] == "aim":
		var v: Vector2 = (pos - w["c"]) / w["r"]
		if v.length() > 1.0:
			v = v.normalized()
		w["v"] = v
		_canvas.queue_redraw()
		if v.length() > 0.2:
			w["moved"] = true
		if w["kind"] == "move":
			_player.move_input = v if v.length() > 0.15 else Vector2.ZERO
		else:
			_player.aim_input = v if v.length() > 0.2 else Vector2.ZERO
			if v.length() > 0.2:
				_player.aim_dir = _to_world(v)


func _release(index: int, pos: Vector2) -> void:
	if not _touches.has(index):
		return
	var w: Dictionary = _touches[index]
	if w.kind == "item":
		_drag(index, pos)
		var owner := "touch_%d" % index
		if _player.kit.source == owner:
			if w.moved and _player.kit.aim.is_zero_approx():
				_player.kit.cancel()
			else:
				_player.kit.release(owner)
		_touches.erase(index)
		return
	_touches.erase(index)
	_canvas.queue_redraw()
	if w["kind"] not in ["move", "aim"] and not _contains_point(w, pos):
		_player.finish_element_hold("touch_%d" % index, true)
		return
	var held := (Time.get_ticks_msec() - int(w["t0"])) / 1000.0
	match w["kind"]:
		"cycle":
			_player.kit.cycle_needle()
		"sneak":
			_player.toggle_sneak()
		"physical":
			if w.action != Action.ATTACK or w.ambush == _player.physical.ambush:
				_player.request_physical(w.action, w.confirmation)
		"move":
			w["v"] = Vector2.ZERO
			_player.move_input = Vector2.ZERO
			_player.clear_entrance()
		"aim":
			var v: Vector2 = w["v"]
			w["v"] = Vector2.ZERO
			_player.aim_input = Vector2.ZERO
			if not w["moved"] and held < TAP_SECONDS:
				if _player.has_prepared_spell():
					_player.cancel_cast_selection()
				else:
					_player.mage_primary()
			elif v.length() >= AIM_INNER_RATIO:
				if _player.has_prepared_spell():
					_player.cast_queue(_to_world(v))
			else:
				_player.cancel_cast_selection()
		"element":
			var slot: int = w["slot"]
			if _altar_element >= 0:
				if _contains_point(w, pos):
					element_replacement_requested.emit(slot, _altar_element)
			else:
				_player.finish_element_hold("touch_%d" % index)
		"fuse":
			_player.queue.fuse_last_two()
		"quick":
			_player.arm_shortcut(w["slot"])
		"settings":
			settings_requested.emit()
		"env_toggle":
			_env_drawer_open = not _env_drawer_open
			_layout()
		"time":
			_dev_time.set_time(w["time"])
		"season":
			season_requested.emit(w["season"])
		"weather":
			weather_toggled.emit()
		"interact":
			interaction_requested.emit()


## 搖桿向量（螢幕方向）→ 世界水平方向。
func _to_world(v: Vector2) -> Vector3:
	return Vector3(v.x, 0, v.y).rotated(Vector3.UP, _rig.yaw()).normalized()


func show_coins(amount: int) -> void:
	_coins = _coins + amount if _coin_time > 0.0 else amount
	_coin_time = 1.15


func reset_scene_feedback() -> void:
	_coin_time = 0.0
	_reject_time = 0.0
	if _scene_toast:
		_toast_time = 0.0


func _say(text: String, local := false) -> void:
	if text.is_empty():
		return
	_scene_toast = local
	_toast = text
	_toast_time = 1.65
	set_process(true)
	_canvas.queue_redraw()


# ---------- HD-2D 純像素圖集 HUD 繪製 ----------

func _draw_hud() -> void:
	_draw_aim_world_guide()
	_draw_item_guide()
	_draw_combat_status()
	# 組招、快捷、祭壇與通知由下往上排，任何組合都不佔用右搖桿。
	var bottom := get_viewport().get_visible_rect().size.y - 32.0
	var prepared := {}
	if _player.has_prepared_spell():
		prepared = _player.prepared_spell()
		bottom = _draw_prepared_spell(bottom, prepared)
	var equipped_slot := _player.loadout.find(_altar_element)
	if _altar_element >= 0:
		_draw_altar_hint(equipped_slot, bottom - 48.0)
		bottom -= 104.0
	for w in _widgets:
		if w.get("hidden", false):
			continue
		match w["kind"]:
			"physical":
				_draw_physical_button(w)
			"sneak", "item":
				_draw_field_button(w)
			"cycle":
				_draw_medallion_face(w, Color("#494166"))
				_draw_glyph(Glyph.ARROW_RIGHT, w.c, 2)
				_draw_key(w.c - Vector2(0, 37), "Tab")
				_draw_label(w.c + Vector2(0, 53), "換鏢", 18, COL_GOLD_BRIGHT)
			"move":
				_draw_stick(w, 0.0)
			"aim":
				_draw_stick(w, AIM_INNER_RATIO, prepared)
			"element":
				_draw_element_button(w, _altar_element >= 0 and (equipped_slot < 0 or equipped_slot == w["slot"]))
			"fuse":
				_draw_fusion(w)
			"quick":
				_draw_quick_slot(w)
			"settings":
				_draw_settings_button(w)
			"env_toggle":
				_draw_env_toggle(w)
			"time":
				var on: bool = _dev_time.current == w["time"]
				_draw_button(w, Color("#e8b95c") if on else Color("#4b4059"), TimeOfDay.LABELS[w["time"]], 20, on)
			"season":
				var s: String = w["season"]
				var on: bool = _season == s
				_draw_button(w, SEASON_COLORS[s] if on else Color("#453d54"), SceneDef.SEASON_LABELS[s], 19, on)
			"weather":
				var rain_on: bool = _dev_time.weather == "rain"
				var weather_color := Color("#8fb6d6") if _dev_time.is_snowing() else Color("#5fb0f6")
				_draw_button(w, weather_color if rain_on else Color("#453d54"), _dev_time.weather_label(), 19, rain_on)
			"interact":
				var label: String = SHORTCUT_LABELS[_interaction] if _via_shortcut else INTERACTION_LABELS[_interaction]
				if _interaction == "go_tavern" and not _outdoor:
					label = "回到迴廊"
				_draw_tablet(w, _interaction, "森林河谷" if _player.physical_enabled and _interaction == "to_altar" else label)
	if _toast_time > 0.0:
		_draw_toast(bottom)


## 右搖桿推入外圈瞄準時，在角色前方畫像素點線射程／落點預覽（rules.md 第 5 節射程回饋）。
func _aiming() -> bool:
	return (_player.aim_input.length() >= AIM_INNER_RATIO or _player.charge_progress > 0) \
		and _player.has_prepared_spell()


func _physics_process(_delta: float) -> void:
	_aim_ends.clear()
	if is_instance_valid(_player) and _aiming() and aim_points.is_valid():
		_aim_spell = _player.prepared_spell()
		if not _aim_spell.is_empty():
			_aim_ends = aim_points.call(_aim_spell, _player.aim_dir.normalized())


func _draw_aim_world_guide() -> void:
	if _aim_ends.is_empty() or not _aiming():
		return
	var col := Elements.color(_aim_spell.dominant).lightened(0.32)
	var start := _player.global_position
	start.y = 0.08
	for end in _aim_ends:
		end.y = start.y
		if _aim_spell.cast_type == "mines":
			_aim_dot(end, 10.0, col)
			continue
		var steps := ceili(start.distance_to(end) / 0.6)
		for i in range(1, steps + 1):
			_aim_dot(start.lerp(end, float(i) / steps), 10.0 if i == steps else 6.0, col)
		if _aim_spell.cast_type in ["zone", "pulse", "geyser_bolt"]:
			var radius: float = _aim_spell.radius
			for i in 24:
				_aim_dot(end + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24.0) * radius, 6.0, col)


func _aim_dot(at: Vector3, pixels: float, col: Color) -> void:
	if _rig.camera.is_position_behind(at):
		return
	var center := _rig.camera.unproject_position(at).round()
	var dot := Rect2(center - Vector2.ONE * pixels * 0.5, Vector2.ONE * pixels)
	_canvas.draw_rect(dot.grow(2.0), Color(0.08, 0.05, 0.12, 0.88))
	_canvas.draw_rect(dot, col)
	_canvas.draw_rect(dot.grow(-2.0), Color("#fff6ce"))


static func _snap_rect(r: Rect2) -> Rect2:
	return Rect2(r.position.round(), r.size.round())


func _draw_toast(bottom: float) -> void:
	var size := get_viewport().get_visible_rect().size
	var a := clampf(_toast_time / 0.35, 0.0, 1.0)
	var tw := _font.get_string_size(_toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var rect := _snap_rect(Rect2((size.x - tw - 48.0) * 0.5, bottom - 42.0, tw + 48.0, 42.0))
	_draw_pixel_plaque(rect, REGION_PLAQUE_PLAIN, 2.0, Color(1, 1, 1, 0.94 * a))
	_draw_label(rect.get_center(), _toast, 21, Color(1, 0.95, 0.84, a))


## 像素九宮格繪製（四角與邊緣固定整數像素倍率，絕不拉糊像素邊框）
func _draw_pixel_plaque(rect: Rect2, src: Rect2, px_scale: float = 2.0, modulate: Color = Color.WHITE) -> void:
	var r := _snap_rect(rect)
	_canvas.draw_rect(Rect2(r.position + Vector2(3, 4), r.size - Vector2(2, 2)), Color(0.03, 0.015, 0.05, 0.48 * modulate.a))
	var m := 8.0
	var dm := roundf(m * px_scale)
	dm = minf(dm, floorf(minf(r.size.x, r.size.y) * 0.45))
	var sx := [src.position.x, src.position.x + m, src.end.x - m, src.end.x]
	var sy := [src.position.y, src.position.y + m, src.end.y - m, src.end.y]
	var dx := [r.position.x, r.position.x + dm, r.end.x - dm, r.end.x]
	var dy := [r.position.y, r.position.y + dm, r.end.y - dm, r.end.y]
	for iy in 3:
		var dh: float = dy[iy + 1] - dy[iy]
		var sh: float = sy[iy + 1] - sy[iy]
		if dh <= 0.0 or sh <= 0.0:
			continue
		for ix in 3:
			var dw: float = dx[ix + 1] - dx[ix]
			var sw: float = sx[ix + 1] - sx[ix]
			if dw <= 0.0 or sw <= 0.0:
				continue
			_canvas.draw_texture_rect_region(
				HUD_ATLAS,
				Rect2(dx[ix], dy[iy], dw, dh),
				Rect2(sx[ix], sy[iy], sw, sh),
				modulate
			)


func _draw_banner_plaque(rect: Rect2, fill: Color, _rim: Color, ornate: bool = true) -> void:
	var region := REGION_PLAQUE_DARK if ornate else REGION_PLAQUE_PLAIN
	if ornate and fill.v > 0.26:
		region = REGION_PLAQUE_HI
	_draw_pixel_plaque(rect, region, 2.0, Color(1.0, 1.0, 1.0, fill.a))


func _draw_glyph(glyph: int, center: Vector2, magnification: float, modulate: Color = Color.WHITE, flip_x: bool = false) -> void:
	var tile := Vector2.ONE * GLYPH_TILE
	var sz := (tile * magnification).round()
	var dst := Rect2((center - sz * 0.5).round(), Vector2(-sz.x if flip_x else sz.x, sz.y))
	if flip_x:
		dst.position.x += sz.x
	var src := Rect2(Vector2(glyph * GLYPH_TILE, 0), tile)
	_canvas.draw_texture_rect_region(HUD_ATLAS, dst, src, modulate)


func _draw_key(center: Vector2, key: String) -> void:
	if not _show_keys:
		return
	var src := REGION_KEY if key.length() == 1 else REGION_WIDE_KEY
	var rect := Rect2(center.round() - src.size, src.size * 2)
	_canvas.draw_texture_rect_region(HUD_ATLAS, rect, src)
	_draw_label(rect.get_center() - Vector2(0, 1), key, 19, Color("#fff1d4"))


func _draw_stick(w: Dictionary, inner_ratio: float, spell: Dictionary = {}) -> void:
	var c: Vector2 = w["c"]
	var r: float = w["r"]
	var v: Vector2 = w["v"]
	var armed := inner_ratio > 0.0 and v.length() >= inner_ratio
	var dominant: int = spell.get("dominant", -1)
	var accent := COL_GOLD_BRIGHT if dominant < 0 else Elements.color(dominant).lightened(0.32)
	var base_sz := Vector2.ONE * roundf(r * 2.0)
	var base_rect := Rect2((c - base_sz * 0.5).round(), base_sz)
	var base_mod := accent if armed else Color(1, 1, 1, 0.56 if v.is_zero_approx() else 0.9)
	_canvas.draw_texture_rect_region(HUD_ATLAS, base_rect, REGION_STICK_BASE, base_mod)
	if armed:
		var glow_sz := base_sz + Vector2(16, 16)
		_canvas.draw_texture_rect_region(HUD_ATLAS, Rect2((c - glow_sz * 0.5).round(), glow_sz), REGION_MEDALLION_GLOW, Color(accent.r, accent.g, accent.b, 0.78))
	var knob := (c + v * r).round()
	if inner_ratio <= 0.0:
		var opacity := 0.72 if v.is_zero_approx() else 1.0
		_canvas.draw_texture_rect_region(HUD_ATLAS, Rect2(knob - Vector2(36, 36), Vector2(72, 72)), REGION_STICK_KNOB, Color(1, 0.94, 0.81, opacity))
		_draw_glyph(Glyph.STAR, knob, 1.5, Color(1, 0.92, 0.72, opacity))
		return
	_draw_medallion_face({"c": knob, "r": 44.0}, COL_PLAQUE_HI if dominant < 0 else Elements.color(dominant), armed, dominant < 0)
	if _player.charge_progress > 0.0:
		_draw_progress_ring(c, r - 9.0, _player.charge_progress, COL_GOLD)
	if dominant >= 0:
		StatusMarks.draw_element(_canvas, dominant, knob, 3.0)
	else:
		var cd := _player.physical.cooldowns[Action.HEAVY]
		if cd > 0.0:
			_draw_progress_ring(knob, 38.0, 1.0 - cd / PhysicalCombat.MOVES[Action.HEAVY].cd, COL_GOLD)
			_draw_label(knob, "%.1f" % (ceilf(cd * 10.0) / 10.0), 24, Color.WHITE)
		else:
			_draw_physical_icon(knob, STAFF_ICON, 3.0)
	if v.is_zero_approx():
		_draw_key(c + Vector2(0, 82), "空白")


## 純像素八角鍛金圓章按鍵（以像素圖集組裝切面寶石凹槽＋鍛金邊框＋像素光環）
func _draw_medallion_face(w: Dictionary, col: Color, glowing: bool = false, brass_rim: bool = true) -> void:
	var c: Vector2 = w["c"]
	var r: float = w["r"]
	var down := _touches.values().has(w)
	var dy := 2.0 if down else 0.0
	var center := (c + Vector2(0, dy)).round()
	var sz := Vector2.ONE * roundf(r * 2.0)
	var dst := Rect2((center - sz * 0.5).round(), sz)
	var shadow_dst := Rect2(dst.position + Vector2(0, 4), sz)
	_canvas.draw_texture_rect_region(HUD_ATLAS, shadow_dst, REGION_MEDALLION_WELL, Color(0.02, 0.01, 0.04, 0.58))
	var well_col := col.darkened(0.08 if down else (0.14 if glowing else 0.30))
	_canvas.draw_texture_rect_region(HUD_ATLAS, dst, REGION_MEDALLION_WELL, well_col)
	if glowing or w.get("kind", "") in ["settings", "env_toggle", "time", "season", "weather"]:
		var rim := REGION_MEDALLION_GOLD if brass_rim else REGION_MEDALLION_NEUTRAL
		_canvas.draw_texture_rect_region(HUD_ATLAS, dst, rim, Color.WHITE if brass_rim else col.lightened(0.5))
	else:
		var rim_tint := Color("#e9c07a") if brass_rim else col.lightened(0.45)
		_canvas.draw_texture_rect_region(HUD_ATLAS, dst, REGION_THIN_RIM, rim_tint)
	if glowing:
		var pulse := 0.5 + 0.5 * sin(_anim_t * 5.0)
		var glow_sz := sz + Vector2.ONE * roundf(12.0 + pulse * 4.0)
		var glow_col := COL_GOLD_BRIGHT if brass_rim else col.lightened(0.42)
		_canvas.draw_texture_rect_region(
			HUD_ATLAS,
			Rect2((center - glow_sz * 0.5).round(), glow_sz),
			REGION_MEDALLION_GLOW,
			Color(glow_col.r, glow_col.g, glow_col.b, 0.62 + pulse * 0.28)
		)


func _draw_physical_icon(center: Vector2, action: int, zoom: float, tint := Color.WHITE) -> void:
	var size := Vector2.ONE * GLYPH_TILE * zoom
	_canvas.draw_texture_rect_region(PHYSICAL_ICONS, Rect2((center - size * 0.5).round(), size),
		Rect2(action * GLYPH_TILE, 0, GLYPH_TILE, GLYPH_TILE), tint)


func _draw_item_guide() -> void:
	var kit := _player.kit
	if kit.selected == FieldKit.NONE or not kit.landing.is_finite():
		return
	for w: Dictionary in _touches.values():
		if w.kind == "item" and w.moved and kit.aim.is_zero_approx():
			return
	var start := _player.global_position + Vector3.UP
	var end := kit.landing
	var direct := kit.selected >= FieldKit.Item.STAR
	var color := Color("#e0c9ff") if kit.selected == FieldKit.Item.SMOKE else COL_GOLD_BRIGHT
	for i in range(1, 9):
		var t := i / 9.0
		var point := start.lerp(end, t)
		if not direct:
			point.y += 4.2 * t * (1.0 - t)
		if start.distance_to(end) > 1.0:
			_draw_guide_dot(point, color)
	if direct:
		_draw_guide_dot(end, color)
		return
	var radius := 0.38 if kit.selected == FieldKit.Item.MOUSE else FieldKit.SMOKE_RADIUS
	var count := 14 if kit.selected == FieldKit.Item.MOUSE else 40
	for i in count:
		_draw_guide_dot(end + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / count) * radius, color)


func _draw_guide_dot(point: Vector3, color: Color) -> void:
	if not _rig.camera.is_position_behind(point):
		var p := _rig.camera.unproject_position(point).round()
		_canvas.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), COL_PLAQUE)
		_canvas.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), color)


## 上排的鍵帽靠右，下排靠左，避開前一格的技能名稱。換成道具時仍跟著格位。
func _draw_field_key(w: Dictionary) -> void:
	var side := 1.0 if w.slot in [1, 2] else -1.0
	_draw_key(w.c + Vector2(side * 0.83, -0.74) * w.r, FieldKit.BUTTONS[w.slot])


func _draw_field_button(w: Dictionary) -> void:
	var sneak: bool = w.kind == "sneak"
	var kit := _player.kit
	# 固定鏢與輪換鏢可能指向同一份庫存，只有實際按下的那格發亮。
	var active := _player.physical.sneaking
	if not sneak:
		active = kit.selected == w.item and (kit.source == "item_%d" % w.slot or _touches.values().has(w))
	var colors := [Color("#97602d"), Color("#725789"), Color("#286975"),
		Color("#628344"), Color("#365585"), Color("#864185")]
	var color: Color = Color("#296f71") if sneak else colors[w.item]
	var empty: bool = not sneak and kit.stock[w.item] == 0
	_draw_medallion_face(w, Color("#383047") if empty else color, active, not empty)
	var pos: Vector2 = w.c + Vector2.DOWN * (2 if _touches.values().has(w) else 0)
	_draw_physical_icon(pos, SNEAK_ICON if sneak else FieldKit.MARKS[w.item], 3.0, Color("#847e91") if empty else Color.WHITE)
	var locked: bool = not sneak and w.item not in kit.owned
	if locked:
		_draw_glyph(Glyph.LOCKED, pos + Vector2(24, 18), 2)
	elif not sneak and w.binding == "dart" and FieldKit.KEYS[kit.needle] in kit.slots:
		_draw_glyph(Glyph.ARROW_RIGHT, pos + Vector2(24, 17), 1.5, COL_GOLD_BRIGHT)
	var label: String = ("潛行中" if active else "潛行") if sneak else FieldKit.NAMES[w.item]
	if locked and w.binding == "dart":
		label = "飛鏢"
	if sneak:
		_draw_key(w.c - Vector2(0.7, 0.61) * w.r, "C")
	else:
		_draw_field_key(w)
	if not sneak and not locked:
		label += "  ×%d" % kit.stock[w.item]
	if not label.is_empty():
		_draw_label(w.c + Vector2(0, w.r + 10), label.strip_edges(), 19, COL_GOLD_BRIGHT if active else Color("#fff4dc"))


func _draw_physical_button(w: Dictionary) -> void:
	var combat := _player.physical
	var primary: bool = w.action == Action.ATTACK
	var execute := primary and combat.prompt_id() != 0
	var ambush := execute and combat.ambush
	var action: int = Action.EXECUTE if execute else w.action
	var center: Vector2 = w.c
	var colors := [Color("#95613c"), Color("#35758d"), Color("#724c93"), Color("#a94d31"),
		Color("#497899"), Color("#cf3043")]
	var cd := combat.cooldowns[action]
	var active := execute or combat.action == action
	var face: Color = Color("#218886") if ambush else colors[action]
	_draw_medallion_face(w, face if cd <= 0 else Color("#423c52"), active, cd <= 0.0)
	var dim := Color(0.45, 0.45, 0.5, 0.7) if cd > 0 else Color.WHITE
	var shift := Vector2.DOWN * 2 if _touches.values().has(w) else Vector2.ZERO
	_draw_physical_icon(center + shift, AMBUSH_ICON if ambush else action, 6.0 if primary else 3.0, dim)
	if cd > 0.0:
		_draw_progress_ring(center, w.r - 7.0, 1.0 - cd / PhysicalCombat.MOVES[action].cd, COL_GOLD)
		_draw_label(center, "%.1f" % (ceilf(cd * 10.0) / 10.0), 28, Color.WHITE)
	var label: String = "背刺" if ambush else PhysicalCombat.MOVES[action].name
	if primary:
		_draw_key(center - Vector2(0, 83), "空白")
	else:
		_draw_field_key(w)
	_draw_label(center + Vector2(0, w.r + 9), label, 19, COL_GOLD_BRIGHT if active else Color("#fff4dc"))
	if primary and combat.combo > 0 and not execute:
		# 只在連段中點亮普攻鍵下緣的三枚金釘。
		for i in 3:
			var pos := center + Vector2((i - 1) * 26, 60)
			_draw_glyph(Glyph.STAR, pos, 1.5, Color.WHITE if i < combat.combo else Color("#69546a"))
	elif execute and not ambush:
		var count := ceili(combat.window_left / PhysicalCombat.WINDOW * 24)
		for i in count:
			var point: Vector2 = center + Vector2.UP.rotated(i * TAU / 24.0) * (w.r - 14.0)
			_canvas.draw_rect(Rect2(point.round() - Vector2(3, 3), Vector2(6, 6)), COL_GOLD_BRIGHT)


func _draw_fusion(w: Dictionary) -> void:
	var ready := _player.queue.can_fuse()
	var down := _touches.values().has(w)
	var center := (w["c"] as Vector2 + Vector2(0, 2.0 if down else 0.0)).round()
	_draw_medallion_face(w, Color("#9650cc") if ready else Color("#4e4260"), ready, true)
	_draw_glyph(Glyph.FUSE_READY if ready else Glyph.FUSE_IDLE, center, 3.0)
	_draw_key(center + Vector2(40, 34), "F")


func _draw_quick_slot(w: Dictionary) -> void:
	var slot: int = w["slot"]
	var c: Vector2 = w["c"]
	var r: float = w["r"]
	var down := _touches.values().has(w)
	var center := (c + Vector2(0, 2.0 if down else 0.0)).round()
	var spell := _player.knowledge.shortcut_spell(slot)
	var armed := _player.armed_shortcut == slot
	if spell.is_empty():
		# 空槽縮小的是圖案，觸控區仍保留原本的 40px 半徑。
		var dst := Rect2(center - Vector2(30, 30), Vector2(60, 60))
		_canvas.draw_texture_rect_region(HUD_ATLAS, dst, REGION_MEDALLION_WELL, Color(0.24, 0.21, 0.36, 0.8))
		_canvas.draw_texture_rect_region(HUD_ATLAS, dst, REGION_THIN_RIM, Color(0.79, 0.73, 0.75, 0.7))
		_draw_glyph(Glyph.LOCKED, center, 1.5, Color(0.8, 0.76, 0.88, 0.94))
	else:
		_draw_medallion_face(w, COL_GOLD if armed else Elements.color(spell.dominant), armed)
		var is_named := not str(spell.get("id", "")).begins_with(SpellRules.ORDINARY_PREFIX)
		var left := _player.knowledge.cooldown_left(spell.id)
		var tint := Color("#514660") if left > 0 else Color.WHITE
		StatusMarks.draw_element(_canvas, spell["dominant"], center, 2.0, tint)
		if left > 0:
			_draw_progress_ring(center, r - 6.0, 1.0 - left / SpellRules.shortcut_seconds(spell), COL_GOLD)
			_draw_label(center, str(ceili(left)), 28)
		if is_named:
			_draw_glyph(Glyph.STAR, center + Vector2(r * 0.62, -r * 0.62), 1.0)
		var elements: Array = spell.get("elements", [])
		var step := 22.0
		var strip_w := maxf(38.0, elements.size() * step + 16.0)
		var pill := _snap_rect(Rect2(c.x - strip_w * 0.5, c.y + r + 4.0, strip_w, 26.0))
		_draw_pixel_plaque(pill, REGION_PLAQUE_PLAIN, 1.5, Color(1, 1, 1, 0.94))
		_draw_formula_icons(elements, pill.get_center(), 1.0, step)
		_draw_key(center - Vector2(35, 31), QUICK_KEYS[slot])


func _draw_formula_icons(elements: Array, center: Vector2, mag: float, step: float) -> void:
	var count := elements.size()
	if count == 0:
		return
	var start_x := center.x - float(count - 1) * step * 0.5
	for i in count:
		StatusMarks.draw_element(_canvas, int(elements[i]), Vector2(start_x + float(i) * step, center.y), mag)


func _draw_settings_button(w: Dictionary) -> void:
	var down := _touches.values().has(w)
	var center := (w["c"] as Vector2 + Vector2(0, 2.0 if down else 0.0)).round()
	_draw_medallion_face(w, Color("#56416c"), false, true)
	_draw_glyph(Glyph.SETTINGS, center, 2.0)


func _draw_env_toggle(w: Dictionary) -> void:
	var down := _touches.values().has(w)
	var center := (w["c"] as Vector2 + Vector2(0, 2.0 if down else 0.0)).round()
	_draw_medallion_face(w, Color("#6e5388") if _env_drawer_open else Color("#473959"), _env_drawer_open, true)
	_draw_glyph(Glyph.SUNDIAL, center, 2.0)


func _draw_action_icon(kind: String, c: Vector2, tint: Color = Color.WHITE) -> void:
	if kind.begins_with("go_") or kind.begins_with("warp_"):
		kind = "to_altar"
	elif kind.begins_with("unlock_"):
		_draw_glyph(Glyph.SETTINGS, c, 2.0, tint)
		return
	elif kind.begins_with("attune_") or kind == "rest_hearth":
		_draw_glyph(Glyph.STAR, c, 2.0, tint)
		return
	elif kind.begins_with("inspect_"):
		_draw_glyph(Glyph.BOOK, c, 2.0, tint)
		return
	match kind:
		"to_altar":
			_draw_glyph(Glyph.PORTAL, c, 2.0, tint, false)
		"to_village":
			_draw_glyph(Glyph.PORTAL, c, 2.0, tint, true)
		"locked":
			_draw_glyph(Glyph.LOCKED, c, 2.0, tint)
		"shadow_court":
			_draw_physical_icon(c, SNEAK_ICON, 2, tint)
		"rain_book", "mage_workshop":
			_draw_glyph(Glyph.BOOK, c, 2.0, tint)
		"wardrobe":
			_draw_glyph(Glyph.WARDROBE, c, 2.0, tint)
		"spell", "training_turret":
			_draw_glyph(Glyph.TURRET, c, 2.0, tint)


func _draw_tablet(w: Dictionary, icon: String, label: String) -> void:
	var center: Vector2 = w["c"]
	var extent: Vector2 = w["extent"]
	var rect := _snap_rect(Rect2(center - extent, extent * 2.0))
	var down := _touches.values().has(w)
	_draw_pixel_plaque(rect, REGION_PLAQUE_HI if down else REGION_PLAQUE_DARK, 2.0)
	var show_e := _via_shortcut or icon in ["wardrobe", "shadow_court", "mage_workshop", "go_workshop", "go_shadow_court", "go_sewer", "rest_hearth"] \
		or icon in ["go_village", "go_plaza", "go_dye_quay"] or icon.trim_prefix("go_") in SceneDef.SHOPS \
		or icon.begins_with("unlock_") or icon.begins_with("warp_") or icon.begins_with("attune_") or icon.begins_with("inspect_")
	if show_e and OS.has_feature("pc"):
		var key := center + Vector2(72, 0)
		_draw_pixel_plaque(Rect2(key - Vector2(22, 22), Vector2(44, 44)), REGION_PLAQUE_HI, 1.0)
		_draw_label(key, "E", 23, COL_GOLD_BRIGHT)
		center.x -= 27
	var text_width := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
	_draw_action_icon(icon, center + Vector2(-text_width * 0.5 - 12, 0))
	_draw_label(center + Vector2(20, 0), label, 23, COL_GOLD_BRIGHT)


func _draw_altar_hint(equipped_slot: int, y: float) -> void:
	var center := Vector2(get_viewport().get_visible_rect().size.x * 0.5, y).round()
	var rect := _snap_rect(Rect2(center - Vector2(166, 48), Vector2(332, 96)))
	_draw_pixel_plaque(rect, REGION_PLAQUE_DARK, 2.0, Color(1, 1, 1, 0.96))
	var icon_c := (center + Vector2(-108, 0)).round()
	var badge_w := {"c": icon_c, "r": 32.0}
	_draw_medallion_face(badge_w, Elements.color(_altar_element), true, false)
	StatusMarks.draw_element(_canvas, _altar_element, icon_c, 2.0)
	_draw_label(center + Vector2(26, -14), "%s祭壇" % Elements.display_name(_altar_element), 23, COL_GOLD_BRIGHT)
	var hint := "點亮起的出戰格替換" if equipped_slot < 0 else "已裝備"
	_draw_label(center + Vector2(26, 17), hint, 18, Color("#ece2d0"))


func _draw_element_button(w: Dictionary, highlighted: bool) -> void:
	var element: int = _player.loadout[w["slot"]]
	var down := _touches.values().has(w)
	var center := (w["c"] as Vector2 + Vector2(0, 2.0 if down else 0.0)).round()
	var r: float = w["r"]
	_draw_medallion_face(w, Elements.color(element), highlighted, false)
	StatusMarks.draw_element(_canvas, element, center, 4.0)
	var progress := _player.hold_progress(w["slot"])
	if progress > 0.0:
		_draw_progress_ring(center, r + 7.0, progress, Elements.color(element).lightened(0.38))
	_draw_key(center + Vector2(-38, 32), str(w.slot + 1))


func _draw_progress_ring(center: Vector2, radius: float, progress: float, col: Color) -> void:
	var pips := 24
	var lit := ceili(progress * pips)
	for i in pips:
		var a := -PI * 0.5 + TAU * i / pips
		var p := (center + Vector2(cos(a), sin(a)) * radius).round()
		_canvas.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color("#160e20"))
		var pip_col := Color("#fff5cc") if i == lit - 1 else (col if i < lit else Color(0.24, 0.18, 0.34, 0.72))
		_canvas.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), pip_col)


func _draw_button(w: Dictionary, col: Color, label: String, font_size: int, active: bool = false) -> void:
	_draw_medallion_face(w, col, active, true)
	_draw_label(w["c"], label, font_size, COL_GOLD_BRIGHT if active else Color("#ece5f4"))


func _draw_label(c: Vector2, label: String, font_size: int, color: Color = Color.WHITE) -> void:
	var ts := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos := (c + Vector2(-ts.x * 0.5, ts.y * 0.32)).round()
	_canvas.draw_string_outline(_font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0.07, 0.04, 0.12, 0.94))
	_canvas.draw_string(_font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func held_move() -> Dictionary:
	for index: int in _touches:
		var w: Dictionary = _touches[index]
		if w.kind == "move":
			return {"index": index, "pos": w.c + w.v * w.r, "t0": w.t0}
	return {}


func resume_move(finger: Dictionary) -> void:
	for w: Dictionary in _widgets:
		if w.kind == "move":
			w.t0 = finger.t0
			w.moved = true
			_touches[finger.index] = w
			_drag(finger.index, finger.pos)
			return


func cancel_input() -> void:
	_layout()
	_player.cancel_cast_selection()


func _draw_combat_status() -> void:
	var state := _player.combat_state
	_canvas.draw_texture_rect_region(HUD_ATLAS, Rect2(92, 14, 384, 80), REGION_HEALTH)
	var bar := Rect2(168, 40, 264, 28)
	if _damage_tail > _hp_fraction:
		_draw_gauge(bar, _damage_tail, Color("#bd724b"))
	_draw_gauge(bar, _hp_fraction, Color("#df3854"))
	for i in range(1, 4):
		var x := bar.position.x + i * bar.size.x * 0.25
		_canvas.draw_rect(Rect2(x, bar.position.y, 2, 7), COL_PLAQUE)
		_canvas.draw_rect(Rect2(x, bar.end.y - 7, 2, 7), COL_PLAQUE)
	_draw_label(bar.get_center(), "%d / %d" % [ceili(state.health), int(state.max_health)], 22, Color("#fff5e6"))
	if _hp_fraction <= 0.25 and _hp_fraction > 0.0:
		var pulse := 0.5 + 0.5 * sin(_anim_t * 6.0)
		_draw_glyph(Glyph.STAR, Vector2(132, 54), 3.5, Color(1, 0.26, 0.24, 0.45 + 0.45 * pulse))
	_draw_glyph(Glyph.HP_GEM, Vector2(132, 54), 2.5)

	var status_y := 94.0
	if state.shield_remaining > 0.0:
		var se := state.shield_element
		var scol := Elements.color(se)
		var has_armor_hp := state.shield_max_hp > 0.0
		var sratio := clampf(state.shield_hp / state.shield_max_hp, 0.0, 1.0) if has_armor_hp \
			else clampf(state.shield_remaining / maxf(state.shield_duration, 0.01), 0.0, 1.0)
		var srect := _snap_rect(Rect2(106, status_y, 274, 30))
		_draw_pixel_plaque(srect, REGION_PLAQUE_PLAIN, 2.0, Color(1, 1, 1, 0.95))
		StatusMarks.draw_element(_canvas, se, Vector2(124, status_y + 15), 1.0)
		var gauge := _snap_rect(Rect2(140, status_y + 7, 110, 16))
		_canvas.draw_rect(gauge, Color("#150f22"))
		var gw := roundf(gauge.size.x * sratio)
		_canvas.draw_rect(Rect2(gauge.position, Vector2(gw, gauge.size.y)), scol)
		_canvas.draw_rect(Rect2(gauge.position, Vector2(gw, 4.0)), scol.lightened(0.45))
		_draw_glyph(Glyph.SHIELD, Vector2(264, status_y + 15), 1.0)
		var remaining := "%.1fs" % state.shield_remaining
		if has_armor_hp:
			remaining = "%d · %s" % [ceili(state.shield_hp), remaining]
		_draw_label(Vector2(322, status_y + 15), remaining, 15, COL_GOLD_BRIGHT)
		status_y += 34.0

	var marks := StatusMarks.active(state)
	for i in marks.size():
		StatusMarks.draw(_canvas, STATUS_ICONS, marks[i], Vector2(124 + (i % 7) * 38, status_y + 20 + floorf(i / 7.0) * 38), 2.0)
	if _coin_time > 0 and _player.physical_enabled:
		var coin := Vector2(390, 49 + 12 * pow(maxf(_coin_time - 0.85, 0.0) / 0.3, 2))
		StatusMarks.draw(_canvas, STATUS_ICONS, "coin", coin, 2.0)
		_draw_label(coin + Vector2(42, 0), "+%d" % _coins, 20, COL_GOLD_BRIGHT)

	# 場上目標與野生怪物頭頂狀態／血條像素銘牌
	_draw_overhead_plates()


func _draw_gauge(rect: Rect2, ratio: float, color: Color) -> void:
	var width := roundf(rect.size.x * clampf(ratio, 0.0, 1.0))
	if width <= 0.0:
		return
	_canvas.draw_rect(Rect2(rect.position, Vector2(width, rect.size.y)), color)
	_canvas.draw_rect(Rect2(rect.position, Vector2(width, 4)), color.lightened(0.46))
	_canvas.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 5), Vector2(width, 5)), color.darkened(0.4))


## 手動佇列保留實際按鍵順序。快捷另起一行，玩家可以看見施放後會留下哪些元素。
func _draw_prepared_spell(bottom: float, spell: Dictionary) -> float:
	var mid := roundf(get_viewport().get_visible_rect().size.x * 0.5)
	var named := not spell.is_empty() and not str(spell.id).begins_with(SpellRules.ORDINARY_PREFIX)
	var quick := _player.armed_shortcut
	var queue := _player.queue
	if not queue.is_empty():
		var center := Vector2(mid, bottom - 48)
		if _reject_time > 0:
			center.x += roundf(sin(_reject_time * 65.0) * 30.0 * _reject_time)
		var tint := Color.WHITE if quick < 0 else Color(0.74, 0.75, 0.84, 0.88)
		var belt := Rect2(center - REGION_BELT.size, REGION_BELT.size * 2)
		_canvas.draw_texture_rect_region(HUD_ATLAS, belt, REGION_BELT, tint)
		var ready := queue.can_fuse()
		for i in ElementQueue.CAPACITY:
			var pos := center + Vector2((i - 1.5) * 72.0, 0)
			if i >= queue.slots.size():
				_draw_glyph(Glyph.STAR, pos, 1.0, Color(0.56, 0.49, 0.68, 0.46))
				continue
			var last := i == queue.slots.size() - 1
			if last and _slot_flash > 0.0:
				pos.y -= roundf(_slot_flash * 28.0)
			StatusMarks.draw_element(_canvas, queue.slots[i], pos, 3.0, tint)
			if last and ready:
				_draw_glyph(Glyph.FUSE_READY, center + Vector2((i - 2) * 72, 0), 1.5)
		if named and quick < 0:
			_draw_glyph(Glyph.STAR, center + Vector2(-152, 0), 2)
		bottom -= 104
	if quick >= 0 and not spell.is_empty():
		var elements: Array = spell.elements
		var width := elements.size() * 44 + 80
		var row := Rect2(mid - width * 0.5, bottom - 62, width, 62)
		_draw_pixel_plaque(row, REGION_PLAQUE_HI)
		var badge := row.get_center() + Vector2(35 - width * 0.5, 0)
		_draw_glyph(Glyph.STAR if named else Glyph.ARROW_RIGHT, badge, 2)
		_draw_formula_icons(elements, row.get_center() + Vector2(22, 0), 2.0, 44.0)
		bottom -= 70
	return bottom


func _draw_overhead_plates() -> void:
	var vis := get_viewport().get_visible_rect().grow(-30)
	var training: Array[Rect2] = []
	for target: Node3D in get_tree().get_nodes_in_group("training_targets"):
		var at := target.global_position + Vector3.UP * 2.25
		if _rig.camera.is_position_behind(at) or target.global_position.distance_to(_player.global_position) > 14.0:
			continue
		var point := _rig.camera.unproject_position(at).round()
		if not vis.has_point(point):
			continue
		var marks := StatusMarks.active(target.combat_state)
		if not marks.is_empty():
			var sw := _marks_width(marks)
			var sr := _snap_rect(Rect2(point.x - sw * 0.5, point.y - 15.0, sw, 30.0))
			training.append(sr.grow(4.0))
			_draw_pixel_plaque(sr, REGION_PLAQUE_PLAIN, 1.5, Color(1, 1, 1, 0.90))
			_draw_head_marks(marks, sr.get_center())

	for plate in _enemy_plates(vis, training):
		if plate.bounds.has_area():
			_draw_enemy_plate(plate)

	if not _player.physical_enabled:
		_draw_diegetic_icon_hints(vis)


func _reserve_hud(vis: Rect2) -> void:
	_plate_layout.begin(vis)
	_plate_layout.occupied.append(Rect2(0, 0, 482, 168))
	for w in _widgets:
		if w.get("hidden", false):
			continue
		var half: Vector2 = w.extent if w.has("extent") else Vector2.ONE * w.r
		var control := Rect2(w.c - half, half * 2)
		if w.kind in ["quick", "physical", "item", "cycle", "sneak"]:
			control = control.grow_individual(12, 12, 12, 32)
		_plate_layout.occupied.append(control.grow(6.0))
	var size := get_viewport().get_visible_rect().size
	var h := 32.0
	if _player.has_prepared_spell():
		h += 104.0 if not _player.queue.is_empty() else 0.0
		h += 70.0 if _player.armed_shortcut >= 0 else 0.0
	if _altar_element >= 0:
		h += 104.0
	if _toast_time > 0.0:
		h += 50.0
	_plate_layout.occupied.append(Rect2(size.x * 0.5 - 205, size.y - h, 410, h))
	var hero := _rig.camera.unproject_position(_player.global_position + Vector3.UP * 0.9)
	_plate_layout.heads.append(Rect2(hero - Vector2(60, 74), Vector2(120, 122)))


func _enemy_plates(vis: Rect2, training: Array[Rect2] = []) -> Array[Dictionary]:
	_reserve_hud(vis)
	_plate_layout.occupied.append_array(training)
	var plates: Array[Dictionary] = []
	for enemy: ElementalEnemy in get_tree().get_nodes_in_group("elemental_enemies"):
		if not enemy.active() or not enemy.is_visible_in_tree() or enemy.global_position.distance_squared_to(_player.global_position) > 256.0:
			continue
		var slime := enemy.kind == "mire_slime"
		# 留出波冠跳起、岩衛抬頭與晶翼展開的高度，血條本身不跟著上下跳。
		var at := enemy.global_position + Vector3.UP * (1.17 if slime else 1.74)
		if _rig.camera.is_position_behind(at):
			continue
		var point := _rig.camera.unproject_position(at).round()
		var face := _rig.camera.unproject_position(enemy.global_position + Vector3.UP * (0.46 if slime else 1.1))
		if not vis.has_point(point) and not vis.has_point(face):
			continue
		_plate_layout.heads.append(Rect2(face - Vector2(27, 20), Vector2(54, 40)))
		var cs := enemy.combat_state
		var notice := enemy.notice_time > 0.0 and not cs.is_immobilized()
		var marks := StatusMarks.active(cs)
		plates.append({"enemy": enemy, "point": point, "marks": marks, "focus": false,
			"notice": notice, "bar": Rect2(), "tag": Rect2(), "mark": Rect2(), "bounds": Rect2(), "pointer": Rect2(),
			"has_bar": notice or cs.health < cs.max_health or cs.shield_remaining > 0.0 or not marks.is_empty()})
	var focus := _focus_plate(plates)
	_focus_enemy = focus.get("enemy")
	_focus_id = 0
	if focus.is_empty():
		return plates
	_focus_id = focus.enemy.get_instance_id()
	focus.focus = true
	focus.has_bar = true
	plates.erase(focus)
	_place_enemy_plate(focus)
	# 同優先度依實例順序排，兩隻怪交換前後位置時不交換版位。
	plates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.notice != b.notice:
			return a.notice
		return a.enemy.get_instance_id() < b.enemy.get_instance_id())
	for plate in plates:
		if plate.has_bar:
			_place_enemy_plate(plate)
	plates.append(focus)
	return plates


func _place_enemy_plate(plate: Dictionary) -> void:
	var focus: bool = plate.focus
	var enemy: ElementalEnemy = plate.enemy
	var center: Vector2 = plate.point - Vector2(0, 46 if focus else 15)
	var size := Vector2(80, 8) if focus else Vector2(40, 6)
	var bar := Rect2(center - size * 0.5, size)
	# 指標固定朝向頭頂，金框、護甲、標籤與警戒／處決圖示一起避讓。
	var box := Rect2(center - Vector2(60, 16), Vector2(120, 32)) if focus \
		else Rect2(center - Vector2(26, 10), Vector2(52, 18))
	if focus:
		var pointer := Rect2(plate.point - Vector2(15, 28), Vector2(30, 24))
		if _plate_layout.free_at(pointer, false):
			plate.pointer = pointer
			_plate_layout.occupied.append(pointer)
	var tag := Rect2()
	var mark := Rect2()
	if focus and not plate.marks.is_empty():
		var width := _marks_width(plate.marks)
		tag = Rect2(center.x - floorf(width / 2), center.y - 47, width, 30)
		box = box.merge(tag)
	var finisher := _player.physical.target_id == enemy.get_instance_id()
	if finisher or plate.notice:
		var pixels := 48 if finisher else (38 if focus else 30)
		mark = Rect2(center.x - (56 if focus else 24) - pixels, center.y - pixels * 0.5, pixels, pixels)
		box = box.merge(mark)
	var shift := _plate_layout.place(enemy.get_instance_id(), box, focus)
	if not shift.is_finite():
		return
	plate.bounds = Rect2(box.position + shift, box.size)
	plate.bar = Rect2(bar.position + shift, bar.size)
	if mark.has_area():
		plate.mark = Rect2(mark.position + shift, mark.size)
	if tag.has_area():
		plate.tag = Rect2(tag.position + shift, tag.size)


## 處決或背刺目標優先，其次是瞄準方向上最近的，沒有瞄準就取身邊最近的。
## 現任目標有少許優勢，避免兩隻怪距離相近時來回跳動。
func _focus_plate(plates: Array[Dictionary]) -> Dictionary:
	var best := {}
	var lowest := INF
	var aiming := _player.aim_input.length() > 0.2
	for plate in plates:
		var enemy: ElementalEnemy = plate.enemy
		var id := enemy.get_instance_id()
		if _player.physical.target_id == id:
			return plate
		var offset := enemy.global_position - _player.global_position
		offset.y = 0.0
		var score := offset.length()
		if aiming:
			score += offset.angle_to(_player.aim_dir) * 12.0
		if id == _focus_id:
			score -= 0.8
		if score < lowest:
			lowest = score
			best = plate
	return best


func _draw_enemy_plate(plate: Dictionary) -> void:
	var enemy: ElementalEnemy = plate.enemy
	var cs := enemy.combat_state
	var bar: Rect2 = plate.bar
	var center := bar.get_center()
	var frame := REGION_TARGET if plate.focus else REGION_MINOR
	_canvas.draw_texture_rect_region(HUD_ATLAS, Rect2(center - frame.size, frame.size * 2), frame)
	var ratio := clampf(cs.health / maxf(cs.max_health, 1.0), 0.0, 1.0)
	var width := maxf(1.0, roundf(bar.size.x * ratio))
	_canvas.draw_rect(Rect2(bar.position, Vector2(width, bar.size.y)), Color("#ec4760") if plate.focus else Color("#c55063"))
	_canvas.draw_rect(Rect2(bar.position, Vector2(width, 2)), Color("#ffaaa1") if plate.focus else Color("#f78279"))
	if cs.shield_max_hp > 0.0 and cs.shield_remaining > 0.0:
		var armor := clampf(cs.shield_hp / cs.shield_max_hp, 0.0, 1.0)
		var thick := 4.0 if plate.focus else 2.0
		var strip := Rect2(bar.position.x, bar.position.y - thick - 3, bar.size.x, thick)
		_canvas.draw_rect(strip.grow(1.0), COL_PLAQUE)
		_canvas.draw_rect(Rect2(strip.position, Vector2(roundf(strip.size.x * armor), thick)), COL_GOLD_BRIGHT)
	if plate.pointer.has_area():
		var tip: Vector2 = plate.pointer.get_center() + Vector2(0, roundf(2.0 * sin(_anim_t * 5.0)))
		_canvas.draw_texture_rect_region(HUD_ATLAS, Rect2(tip - REGION_POINTER.size, REGION_POINTER.size * 2), REGION_POINTER)
	if plate.tag.has_area():
		_draw_pixel_plaque(plate.tag, REGION_PLAQUE_PLAIN, 1.5)
		_draw_head_marks(plate.marks, plate.tag.get_center())
	if not plate.mark.has_area():
		return
	if _player.physical.target_id == enemy.get_instance_id():
		var ready := _player.physical.prompt_id() != 0
		var tint := Color.WHITE if ready else Color(1.0, 0.75, 0.75, 0.65)
		var icon := AMBUSH_ICON if _player.physical.ambush else Action.EXECUTE
		_draw_physical_icon(plate.mark.get_center(), icon, plate.mark.size.x / GLYPH_TILE, tint)
	else:
		var alert := int(enemy.awareness.state == EnemyAwareness.State.CHASE)
		var src := Rect2(alert * GLYPH_TILE, 0, GLYPH_TILE, GLYPH_TILE)
		var opacity := minf(1.0, enemy.notice_time * 6.0)
		_canvas.draw_texture_rect_region(AWARENESS_MARKS, plate.mark, src, Color(1, 1, 1, opacity))


## 無字像素圖示環境引導（ELEMENT_HUD.md + GAME_QUALITY 克制與引導）：
## 靠近尚未觸發的引路火盆、水窪、霜晶、礦車或秘術講台時，浮現純 19×19 像素圖示提示，觸發一次即永久收起。
func _draw_diegetic_icon_hints(vis: Rect2) -> void:
	var rt: Node = get_tree().get_first_node_in_group("spell_runtime")
	if rt == null:
		return
	var env_list: Variant = rt.get("env_objects")
	if env_list is Array:
		for obj: Dictionary in env_list:
			var kind := str(obj.get("kind", ""))
			var pos: Vector3 = obj.get("pos", Vector3.ZERO)
			if pos.distance_to(_player.global_position) > 6.2:
				continue
			var tokens: Array = []
			match kind:
				"brazier":
					if not bool(obj.get("lit", false)):
						tokens = [Elements.Type.FIRE]
				"puddle":
					if not bool(obj.get("interacted", false)) and float(obj.get("frozen_remaining", 0.0)) <= 0.0:
						tokens = [Elements.Type.ICE, Elements.Type.LIGHTNING]
				"frost_crystal":
					if bool(obj.get("active", false)):
						tokens = [Elements.Type.FIRE, Elements.Type.EARTH]
				"mine_cart":
					if not bool(obj.get("interacted", false)):
						tokens = [Elements.Type.MAGNETISM, Elements.Type.LIGHTNING]
			if tokens.is_empty():
				continue
			var anchor := pos + Vector3(0, 1.48 if kind != "puddle" else 0.72, 0)
			if _rig.camera.is_position_behind(anchor):
				continue
			var pt := _rig.camera.unproject_position(anchor).round()
			if vis.has_point(pt):
				_draw_icon_hint_bubble(pt, tokens)

	# 森林降雨秘術書講台：解鎖後至熟練前，於講台上方以純像素圖示展示「水＋冰 ▸ 鎖鏈 ▸ 霧＋水＋水」組招流程
	var def_obj: Variant = rt.get("_def")
	if def_obj is SceneDef and (def_obj as SceneDef).interactions.has("rain_book"):
		var bp: Vector2 = (def_obj as SceneDef).interactions["rain_book"]
		var bpos := Vector3(bp.x, 1.65, bp.y - 0.65)
		if bpos.distance_to(_player.global_position) <= 6.5 and not _rig.camera.is_position_behind(bpos):
			var pt := _rig.camera.unproject_position(bpos).round()
			if vis.has_point(pt) and _player.knowledge.is_unlocked("rain") and not _player.knowledge.is_mastered("rain"):
				_draw_icon_hint_bubble(pt, [
					Elements.Type.WATER, Elements.Type.ICE,
					-100 - Glyph.ARROW_RIGHT, -100 - Glyph.FUSE_READY, -100 - Glyph.ARROW_RIGHT,
					Elements.Type.MIST, Elements.Type.WATER, Elements.Type.WATER,
				])


func _draw_icon_hint_bubble(screen_pt: Vector2, tokens: Array) -> void:
	var bob := roundf(sin(_anim_t * 3.2) * 2.0)
	var step := 23.0
	var bw := roundf(float(tokens.size()) * step + 14.0)
	var rect := _snap_rect(Rect2(screen_pt.x - bw * 0.5, screen_pt.y - 16.0 + bob, bw, 30.0))
	if not _plate_layout.free_at(rect.grow(4.0)):
		return
	_plate_layout.occupied.append(rect.grow(4.0))
	_draw_pixel_plaque(rect, REGION_PLAQUE_PLAIN, 1.5, Color(1, 1, 1, 0.92))
	var start_x := rect.get_center().x - float(tokens.size() - 1) * step * 0.5
	for i in tokens.size():
		var t: int = int(tokens[i])
		var c := Vector2(start_x + float(i) * step, rect.get_center().y)
		if t <= -100:
			_draw_glyph(-(t + 100), c, 1.0)
		else:
			StatusMarks.draw_element(_canvas, t, c, 1.0)


## 頭頂至多兩個提示，讓出警戒與背刺的位置。
func _marks_width(marks: Array[String]) -> float:
	return mini(marks.size(), 2) * 30.0 + 16.0


func _draw_head_marks(marks: Array[String], point: Vector2) -> void:
	var count := mini(marks.size(), 2)
	for i in count:
		StatusMarks.draw(_canvas, STATUS_ICONS, marks[i], point + Vector2((i - (count - 1) * 0.5) * 30, 0), 1.5)
