extends Node3D
## 組裝根：把世界、光影、角色、鏡頭、HUD 接起來。這裡不放玩法或美術細節。
## 預設為玩家模式。僅在 Debug 版的 --dev 或 --capture 下接受以下參數（寫在 -- 後面）。
##   --dev       開放天象抽屜、F1–F12、T／G／R，V 切換怪物感知圖層，不讀寫玩家存檔
##   --physical  搭配 --dev 或 --capture 試玩物理職業
##   --capture   依序拍四個時段到 test_output/，拍完自動關閉
##   --nohud     不顯示 HUD（拍乾淨的場景圖用）
##   --time=dusk 指定開場時段（morning／day／dusk／night）
##   --pos=x,z   指定角色起點（檢查村莊其他角落用）
##   --shots=day,night  搭配 --capture，只拍指定時段；檔名加上 --tag=名稱 區分
##   --scene=forest  指定 Scenes.LIST 內的場景
##   --season=autumn 村莊、河岸和森林季節：spring／summer／autumn／winter；G 循環、F9–F12 直切
##   --weather=rain  天氣：clear／rain；R 切換晴雨
##   --altar-preview  搭配 --capture，拍攝靠近土祭壇時的提示

const CAPTURE_WARMUP_FRAMES := 150
const CAPTURE_SAMPLE_FRAMES := 120
const CAPTURE_SETTLE_FRAMES := 70
const CAPTURE_RENDER_SETTLE_FRAMES := 48
const INTERACTION_RADIUS := 1.85
const ALTAR_RADIUS := 1.25
const GATE_CHARGE_SECONDS := 0.24

const RouteAmbience := preload("res://src/world/route_ambience.gd")

var world: GameWorld
var ambience: RouteAmbience
var time_of_day: TimeOfDay
var player: Player
var rig: CameraRig
var hud: Node
var _options: Dictionary
var _dev_mode := false
var _awareness_debug: Control
var _nearby_action := ""
var _gate_charging := false
var current_season := "summer"
var spell_runtime: Node3D
var workshop: CanvasLayer
var court: CanvasLayer
var tactics: CanvasLayer
var wardrobe: CanvasLayer
var title_menu: CanvasLayer
var job_menu: CanvasLayer
var _keyboard_holds: Dictionary = {}
var _input_altar := -1
var _save_timer: Timer
var _persist_profile := false
var _profile_path := MageProfile.PATH
var _camera_shake := true


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	# 截圖可指定佈景，預設拍玩家畫面。Release 一律忽略開發參數。
	if not OS.is_debug_build() or not (args.has("--dev") or args.has("--capture")):
		args.clear()
	_dev_mode = args.has("--dev")
	_options = _read_options(args)
	if _options.is_empty():
		get_tree().quit(2)
		return
	if not _dev_mode and not args.has("--capture") and not OS.get_cmdline_args().has("--script"):
		_open_title()
	else:
		_start_game(args)


# 只準備讀檔與試裝用的角色。停在標題或返回重選時不建村莊、不啟動存檔計時器。
func _open_title(profile_path := MageProfile.PATH, settings_path := "user://title.cfg") -> void:
	_profile_path = profile_path
	set_process_unhandled_key_input(false)
	player = Player.new()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(player)
	_persist_profile = MageProfile.restore(player, profile_path)
	title_menu = load("res://src/ui/title_menu.gd").new()
	add_child(title_menu)
	title_menu.start_requested.connect(_start_adventure)
	title_menu.open(settings_path, FileAccess.file_exists(profile_path), _persist_profile)


func _start_adventure() -> void:
	if _persist_profile and not player.job_locked:
		title_menu.suspend()
		_open_job_menu(_profile_path)
		return
	_camera_shake = title_menu.camera_shake
	await title_menu.depart()
	title_menu.queue_free()
	title_menu = null
	player.process_mode = Node.PROCESS_MODE_INHERIT
	set_process_unhandled_key_input(true)
	_start_game(PackedStringArray())


func _start_game(args: PackedStringArray) -> void:
	var preview_altar: bool = args.has("--capture") and _options.has("altar_preview")
	current_season = _options["season"]
	var start: String = "forest" if preview_altar else _options["scene"]
	if not Scenes.can_enter(start, args.has("--physical")):
		start = "village"
	var def := Scenes.make(start, current_season)
	world = GameWorld.new(def)
	add_child(world)
	_batch_world()

	time_of_day = TimeOfDay.new()
	add_child(time_of_day)
	# 純截圖和無視窗回歸不啟動長時間播放。錄音工具會獨立掛載同一個混音器。
	if DisplayServer.get_name() != "headless" and not args.has("--capture"):
		ambience = RouteAmbience.new()
		add_child(ambience)

	if not player:
		player = Player.new()
		if args.has("--physical"):
			player.set_physical_enabled(true)
			player.equip_outfit(Player.PaperDoll.SHADOW_DEFAULT)
		add_child(player)
	player.position = def.player_start
	player.style_changed.connect(_cancel_input)
	player.spell_cast.connect(_on_spell_cast)
	world.def.apply_routes(player.routes)
	_refresh_archstone_visuals()
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = 0.6
	_save_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_save_timer)
	_save_timer.timeout.connect(_save_profile)
	player.knowledge.changed.connect(_schedule_save)
	player.kit.changed.connect(_schedule_save)

	rig = CameraRig.new()
	rig.target = player
	rig.reveal_foliage = not args.has("--no-reveal")
	add_child(rig)
	rig.camera.cull_mask &= ~TimeOfDay.REFLECTION_SUN_LAYER
	player.camera_yaw = rig.yaw()
	player.camera_pitch_deg = rig.pitch_deg
	player.aim_dir = Vector3.BACK.rotated(Vector3.UP, player.camera_yaw)

	if not args.has("--nohud") and ResourceLoader.exists("res://src/ui/hud.gd"):
		hud = (load("res://src/ui/hud.gd") as Script).new()
		add_child(hud)
		hud.call("setup", player, rig, time_of_day if _dev_mode else null)
		hud.interaction_requested.connect(interact)
		hud.element_replacement_requested.connect(_replace_at_altar)
		if _dev_mode:
			_awareness_debug = preload("res://src/ui/awareness_debug.gd").new()
			hud.add_child(_awareness_debug)
			hud.season_requested.connect(set_season)
			hud.weather_toggled.connect(toggle_weather)
		hud.settings_requested.connect(_open_workshop.bind(true))

	workshop = preload("res://src/ui/mage_workshop.gd").new()
	add_child(workshop)
	workshop.settings_changed.connect(_schedule_save)
	workshop.closed.connect(_close_workshop)
	wardrobe = preload("res://src/ui/wardrobe.gd").new()
	add_child(wardrobe)
	wardrobe.closed.connect(_close_player_menu)
	court = preload("res://src/ui/shadow_court.gd").new()
	add_child(court)
	court.closed.connect(_close_player_menu)
	tactics = preload("res://src/ui/field_loadout.gd").new()
	add_child(tactics)
	workshop.tactics_requested.connect(tactics.open.bind(player, workshop))
	court.tactics_requested.connect(tactics.open.bind(player, court))
	tactics.applied.connect(_save_profile)

	if preview_altar:
		_place_player(def.element_altars[Elements.Type.EARTH])
	elif _options.has("pos"):
		player.position = _options["pos"]
		rig.global_position = player.position + rig.look_offset
	_update_interaction()
	time_of_day.apply_scene(def)
	time_of_day.set_weather(_options["weather"], true)
	time_of_day.set_time(_options["time"], true)
	time_of_day.weather_changed.connect(_on_weather_changed)
	_setup_combat()
	_sync_hud_environment()
	_update_window_title()

	if args.has("--capture"):
		_lock_capture_input()
		_capture_all.call_deferred()


func _lock_capture_input() -> void:
	set_process_unhandled_key_input(false)
	player.accept_keyboard = false
	if hud != null:
		hud.set_process_input(false)


func _process(delta: float) -> void:
	if is_instance_valid(player) and is_instance_valid(rig):
		if ambience:
			ambience.update_mix(world.def, player.position, delta, time_of_day)
		player.camera_yaw = rig.yaw()
		player.camera_pitch_deg = rig.pitch_deg
		if world.shortcut:
			world.shortcut.approach(player.position)
		_update_interaction()


func _nearest_interaction() -> String:
	var at := Vector2(player.position.x, player.position.z)
	var nearest := ""
	var distance_limit := INTERACTION_RADIUS * INTERACTION_RADIUS
	for action: String in world.def.interactions:
		if action.begins_with("go_") and not Scenes.can_enter(action.trim_prefix("go_"), player.physical_enabled):
			continue
		if player.physical_enabled and action in ["rain_book", "mage_workshop"]:
			continue
		if not player.physical_enabled and action == "shadow_court":
			continue
		if world.shortcut and world.shortcut.opening and action == "go_" + world.def.shortcut_target:
			continue
		var distance := at.distance_squared_to(world.def.interactions[action])
		if distance <= distance_limit:
			nearest = action
			distance_limit = distance
	return nearest


func _update_interaction() -> void:
	_nearby_action = _nearest_interaction()
	var altar := _nearest_altar()
	if altar != _input_altar:
		_input_altar = altar
		_keyboard_holds.clear()
		player.cancel_element_holds()
	if hud:
		hud.set_interaction(_nearby_action, altar, world.def.shortcut_open and _nearby_action == "go_" + world.def.shortcut_target)


func _nearest_altar() -> int:
	if player.physical_enabled:
		return -1
	var at := Vector2(player.position.x, player.position.z)
	var nearest := -1
	var distance_limit := ALTAR_RADIUS * ALTAR_RADIUS
	for element: int in world.def.element_altars:
		var distance := at.distance_squared_to(world.def.element_altars[element])
		if distance <= distance_limit:
			nearest = element
			distance_limit = distance
	return nearest


func _replace_at_altar(slot: int, element: int) -> void:
	# 放開按鍵時再確認位置，避免邊走邊按時換成已離開的祭壇元素。
	if element >= 0 and not _gate_charging and _nearest_altar() == element:
		player.replace_element(slot, element)


func interact() -> void:
	if _gate_charging or job_menu or court.is_open() or wardrobe.is_open() or workshop.is_open():
		return
	# 另一根手指可能仍在推搖桿；放開互動鍵時再核對位置。
	if _nearest_interaction() != _nearby_action:
		_update_interaction()
		return
	if _nearby_action.begins_with("unlock_"):
		var key := _nearby_action.trim_prefix("unlock_")
		if key == world.def.shortcut_id and player.routes.unlock(key, world.def.id):
			world.def.apply_routes(player.routes)
			world.shortcut.activate()
			_update_interaction()
			_save_profile()
		return
	if _nearby_action.begins_with("attune_"):
		var key := _nearby_action.trim_prefix("attune_")
		if player.routes.attune(key, world.def.id):
			world.def.apply_routes(player.routes)
			_refresh_archstone_visuals()
			_rest_at_sanctuary("拱心界碑已共鳴 — 可歸返星環主殿")
			_update_interaction()
			_save_profile()
		return
	if _nearby_action.begins_with("inspect_"):
		var key := _nearby_action.trim_prefix("inspect_")
		player.notice.emit(WorldRoutes.ARCH_CLUES.get(key, "古老碑文尚在沉睡"))
		return
	if _nearby_action == "warp_nexus" or _nearby_action.begins_with("warp_"):
		_warp_archstone(_nearby_action)
		return
	if _nearby_action == "rest_hearth":
		_rest_at_sanctuary("楔火溫暖身心 — 狀態已回滿")
		return
	if _nearby_action.begins_with("go_"):
		var target := _nearby_action.trim_prefix("go_")
		if target == world.def.shortcut_target:
			_ride_shortcut(target)
		else:
			_travel_to_scene(target)
		return
	match _nearby_action:
		"to_altar", "to_village":
			_travel_through_gate(_nearby_action)
		"mage_workshop":
			_open_workshop()
		"shadow_court", "wardrobe":
			_cancel_input()
			if hud != null:
				hud.set_process_input(false)
				hud.hide()
			if _nearby_action == "shadow_court":
				court.open(player)
			else:
				wardrobe.open(player)
		"rain_book":
			if player.knowledge.unlock_named("rain"):
				player.notice.emit("習得秘術《降雨》")
			else:
				player.notice.emit("《降雨》已載入法典")
			spell_runtime.refresh_book()
		"training_turret":
			spell_runtime.toggle_turret()


func _ride_shortcut(target: String) -> void:
	if not world.def.shortcut_open or world.shortcut.opening:
		return
	_gate_charging = true
	_cancel_input()
	if hud:
		hud.hide()
	var curtain := CanvasLayer.new()
	curtain.layer = 90
	var shade := ColorRect.new()
	shade.color = Color("#100f1c")
	shade.modulate.a = 0
	curtain.add_child(shade)
	add_child(curtain)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = true
	await world.shortcut.travel(player, rig, shade, true)
	_travel_to_scene(target)
	await world.shortcut.travel(player, rig, shade, false)
	get_tree().paused = false
	curtain.queue_free()
	if hud:
		hud.show()
	_gate_charging = false


func _travel_through_gate(action: String) -> void:
	_gate_charging = true
	get_tree().call_group("waygate_fx", "pulse")
	await get_tree().create_timer(GATE_CHARGE_SECONDS).timeout
	if action == "to_altar":
		switch_scene("forest")
		_place_player(world.def.element_altars[Elements.Type.EARTH])
	else:
		switch_scene("village")
		_place_at_interaction("to_altar", 1.3)
	_update_interaction()
	get_tree().call_group("waygate_fx", "pulse")
	_gate_charging = false


func _warp_archstone(action: String) -> void:
	var key := WorldRoutes.arch_for_scene(world.def.id) if action == "warp_nexus" else action.trim_prefix("warp_")
	if key.is_empty() or not player.routes.is_open(key) or not WorldRoutes.ARCHSTONES.has(key):
		return
	var target: String = "astral_nexus" if action == "warp_nexus" else str(WorldRoutes.ARCHSTONES[key])
	_gate_charging = true
	get_tree().call_group("waygate_fx", "pulse")
	await get_tree().create_timer(GATE_CHARGE_SECONDS).timeout
	switch_scene(target)
	if world.def.archstones.has(key):
		var stand: Vector2 = world.def.archstones[key] + Vector2(0, 1.45)
		var inward: Vector2 = world.def.entry_directions.get(action, Vector2.DOWN)
		_place_player(stand + inward.normalized() * (INTERACTION_RADIUS + 0.55))
	_update_interaction()
	get_tree().call_group("waygate_fx", "pulse")
	_gate_charging = false


func _rest_at_sanctuary(message: String) -> void:
	player.combat_state.reset()
	player.kit.refill()
	player.notice.emit(message)


func _refresh_archstone_visuals() -> void:
	if world == null or world.def == null:
		return
	for key: String in world.def.archstones:
		var lit := player.routes.is_open(key)
		for node: Node in get_tree().get_nodes_in_group("archstone_glow_" + key):
			if node is Node3D:
				(node as Node3D).visible = lit


## 邊界過圖：在 go_<場景> 的門口互動就換到那張圖，落在對面那扇 go_<來源> 門往場內退一段的位置，
## 一抵達不會立刻又站在互動範圍裡。
func _travel_to_scene(target: String) -> void:
	if not Scenes.can_enter(target, player.physical_enabled) or not world.def.interactions.has("go_" + target):
		return
	var from: String = world.def.id
	switch_scene(target)
	var back := "go_" + from
	if world.def.interactions.has(back):
		var gate: Vector2 = world.def.interactions[back]
		if world.def.river_side != 0 and world.def.on_bridge(gate):
			# 沿橋心走到岸上，斜向出生點會把玩家放進橋欄。
			_place_player(Vector2(gate.x, world.def.river_center() - world.def.river_side * 5.2))
		else:
			_place_at_interaction(back, INTERACTION_RADIUS + 0.8)
	_update_interaction()


func _place_at_interaction(action: String, toward_spawn: float = 0.0) -> void:
	var point: Vector2 = world.def.interactions[action]
	var spawn := Vector2(world.def.player_start.x, world.def.player_start.z)
	var inward: Vector2 = world.def.entry_directions.get(action, point.direction_to(spawn))
	_place_player(point + inward.normalized() * toward_spawn)


func _place_player(point: Vector2) -> void:
	player.position = Vector3(point.x, world.def.player_start.y, point.y)
	rig.global_position = player.position + rig.look_offset


func switch_scene(id: String) -> void:
	if job_menu or not Scenes.can_enter(id, player.physical_enabled) or world.def.id == id:
		return
	if tactics.is_open():
		tactics.close()
	if workshop.is_open():
		workshop.close()
	if wardrobe.is_open():
		wardrobe.close()
	if court.is_open():
		court.close()
	_cancel_input()
	for bolt in get_tree().get_nodes_in_group("spell_previews"):
		bolt.free()
	world.free()
	var def := Scenes.make(id, current_season, player.routes)
	world = GameWorld.new(def)
	add_child(world)
	_batch_world()
	_refresh_archstone_visuals()
	if id in ["village", "astral_nexus"] and player.kit.refill() and player.physical_enabled:
		player.notice.emit("戰術腰帶已補滿")
	player.position = def.player_start
	player.velocity = Vector3.ZERO
	rig.global_position = player.position + rig.look_offset
	time_of_day.apply_scene(def)
	_setup_combat()
	_update_interaction()
	_sync_hud_environment()
	_update_window_title()


func set_season(season_name: String) -> void:
	if not SceneDef.SEASONS.has(season_name) or season_name == current_season:
		return
	current_season = season_name
	if world.def.supports_seasons:
		_cancel_input()
		var scene_id := world.def.id
		var saved_pos := player.position
		var saved_aim := player.aim_dir
		# 同區換季只重建佈景。保留敵人、訓練狀態與法術，並避開靜態網格合批。
		world.remove_child(spell_runtime)
		world.free()
		var def := Scenes.make(scene_id, current_season, player.routes)
		world = GameWorld.new(def)
		add_child(world)
		_batch_world()
		world.add_child(spell_runtime)
		spell_runtime.bind_terrain(world)
		player.position = saved_pos
		player.aim_dir = saved_aim
		player.velocity = Vector3.ZERO
		rig.global_position = player.position + rig.look_offset
		time_of_day.apply_scene(def)
		_update_interaction()
	_sync_hud_environment()
	_update_window_title()


func next_season() -> void:
	set_season(SceneDef.SEASONS[(SceneDef.SEASONS.find(current_season) + 1) % SceneDef.SEASONS.size()])


func toggle_weather() -> void:
	time_of_day.toggle_weather()
	_sync_hud_environment()
	_update_window_title()


func _sync_hud_environment() -> void:
	if _dev_mode and hud != null:
		hud.call("set_environment_state", world.def.supports_seasons, current_season, world.def.outer_ground)


func _update_window_title() -> void:
	var suffix := world.def.title
	if world.def.supports_seasons:
		suffix += " · " + SceneDef.SEASON_LABELS[current_season]
	if world.def.outer_ground and time_of_day.weather == "rain":
		suffix += " · " + time_of_day.weather_label()
	DisplayServer.window_set_title("elemental-hd2d-godot — " + suffix)


func _batch_world() -> void:
	if not _options["batching"]:
		return
	if world.shortcut:
		world.shortcut.batch_parts()
	for rotor: Node3D in get_tree().get_nodes_in_group("mill_rotors"):
		MeshBatcher.batch(rotor, 16.0, true)
	var counts := MeshBatcher.batch(world, 64.0, true)
	print("mesh batching: %d primitives -> %d batches" % [counts["sources"], counts["batches"]])


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or key.echo or _gate_charging:
		return
	if player.physical_enabled:
		if key.physical_keycode == KEY_C:
			if key.pressed:
				player.toggle_sneak()
			return
		if key.physical_keycode == KEY_TAB:
			if key.pressed:
				player.kit.cycle_needle()
			return
		if key.physical_keycode == KEY_SPACE:
			if key.pressed:
				player.request_physical(PhysicalCombat.Action.ATTACK, player.physical.prompt_id())
			return
		var slot := FieldKit.CODES.find(key.physical_keycode)
		if key.physical_keycode == KEY_SHIFT:
			slot = player.kit.slots.find("roll")
		if slot >= 0:
			var binding := player.kit.slots[slot]
			if FieldKit.SKILLS.has(binding):
				if key.pressed:
					player.request_physical(FieldKit.SKILLS[binding])
			elif key.pressed:
				player.begin_item(player.kit.item_for(binding), "item_%d" % slot)
			else:
				player.kit.release("item_%d" % slot)
			return
	if key.physical_keycode in [KEY_1, KEY_2, KEY_3, KEY_4]:
		var slot := int(key.physical_keycode - KEY_1)
		var source := "key_%d" % slot
		if key.pressed:
			if not _keyboard_holds.has(source):
				_keyboard_holds[source] = _nearest_altar()
				if _keyboard_holds[source] < 0:
					player.begin_element_hold(source, slot)
		else:
			if _keyboard_holds.has(source):
				var altar: int = _keyboard_holds[source]
				_keyboard_holds.erase(source)
				if altar >= 0 and _nearest_altar() == altar:
					_replace_at_altar(slot, altar)
				else:
					player.finish_element_hold(source, _nearest_altar() >= 0)
		return
	if key.physical_keycode == KEY_SPACE:
		player.mage_key(key.pressed)
		return
	if not key.pressed:
		return
	match key.physical_keycode:
		KEY_E: interact()
		KEY_Z: player.arm_shortcut(0)
		KEY_X: player.arm_shortcut(1)
		KEY_C: player.arm_shortcut(2)
		KEY_F: player.queue.fuse_last_two()
		KEY_ESCAPE:
			_save_profile()
			get_tree().quit()
		_:
			if _dev_mode:
				_handle_dev_key(key.physical_keycode)


func _handle_dev_key(code: Key) -> void:
	match code:
		KEY_F1: time_of_day.set_time("morning")
		KEY_F2: time_of_day.set_time("day")
		KEY_F3: time_of_day.set_time("dusk")
		KEY_F4: time_of_day.set_time("night")
		KEY_F5: switch_scene("village")
		KEY_F6: switch_scene("forest")
		KEY_F7: switch_scene("snow")
		KEY_F8: switch_scene("dungeon")
		KEY_F9: set_season("spring")
		KEY_F10: set_season("summer")
		KEY_F11: set_season("autumn")
		KEY_F12: set_season("winter")
		KEY_T: time_of_day.next_time()
		KEY_G: next_season()
		KEY_R: toggle_weather()
		KEY_V:
			if _awareness_debug:
				_awareness_debug.visible = not _awareness_debug.visible


func _on_spell_cast(spell: Dictionary, origin: Vector3, direction: Vector3) -> void:
	spell_runtime.cast_spell(spell, origin, direction)


func _setup_combat() -> void:
	var training := not world.def.training_targets.is_empty() or not world.def.encounters.is_empty()
	# 原型只有訓練與探索遭遇傷害；回到安全村莊時恢復，避免未定案死亡流程鎖住探索。
	if player.training_mode and not training:
		player.combat_state.reset()
	player.training_mode = training
	spell_runtime = preload("res://src/world/spell_runtime.gd").new()
	world.add_child(spell_runtime)
	spell_runtime.setup(player, time_of_day, player.knowledge)
	if hud:
		hud.aim_points = spell_runtime.aim_points
	if _awareness_debug:
		_awareness_debug.watch(spell_runtime)
	spell_runtime.feedback.connect(player.notice.emit)
	spell_runtime.impact.connect(func(strength: float) -> void:
		if _camera_shake and is_instance_valid(rig):
			rig.shake(strength))


func _open_job_menu(path: String = MageProfile.PATH) -> void:
	if job_menu or player.job_locked:
		return
	_cancel_input()
	if hud:
		hud.set_process_input(false)
		hud.hide()
	job_menu = preload("res://src/ui/job_menu.gd").new()
	add_child(job_menu)
	job_menu.confirmed.connect(_confirm_job.bind(path))
	if title_menu:
		job_menu.back_requested.connect(_return_to_title)
	job_menu.open(player, MageProfile.shadow_outfit(player, path))


func _return_to_title() -> void:
	job_menu.finish()
	job_menu = null
	title_menu.resume()


func _confirm_job(physical: bool, path: String) -> void:
	if not job_menu:
		return
	if MageProfile.choose_job(player, physical, path) != OK:
		job_menu.show_save_error()
		return
	job_menu.finish()
	job_menu = null
	if title_menu:
		_start_adventure()
		return
	_update_interaction()
	if hud:
		hud.show()
		hud.set_process_input(true)


func _open_workshop(settings_only: bool = false) -> void:
	if job_menu or court.is_open() or (player.physical_enabled and not settings_only):
		return
	_cancel_input()
	if hud != null:
		hud.set_process_input(false)
	workshop.open(player, settings_only)


func _close_workshop() -> void:
	if hud != null:
		hud.set_process_input(true)
	_save_profile()


func _close_player_menu(applied: bool) -> void:
	if hud != null:
		hud.show()
		hud.set_process_input(true)
	if applied:
		_save_profile()


func _cancel_input() -> void:
	player.cancel_physical()
	_keyboard_holds.clear()
	player.cancel_element_holds()
	player.move_input = Vector2.ZERO
	player.aim_input = Vector2.ZERO
	player.cancel_cast_selection()
	if hud != null:
		hud.cancel_input()


func _on_weather_changed(_weather: String) -> void:
	_sync_hud_environment()
	_update_window_title()


func _schedule_save() -> void:
	if _persist_profile:
		_save_timer.start()


func _save_profile() -> void:
	if _persist_profile and player.job_locked and MageProfile.save(player, _profile_path) != OK:
		player.notice.emit("設定儲存失敗；本次遊戲仍可繼續使用")


func _notification(what: int) -> void:
	if title_menu:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(player):
		_cancel_input()
		_save_profile()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(player):
		_save_profile()


func _read_options(args: PackedStringArray) -> Dictionary:
	var options := {"scene": "village", "season": "summer", "weather": "clear", "time": "day", "shots": TimeOfDay.ORDER.duplicate(), "tag": ""}
	options["batching"] = not args.has("--no-batching")
	var safe_tag := RegEx.new()
	safe_tag.compile("^[A-Za-z0-9_-]+$")
	for arg in args:
		if arg in ["--altar-preview", "--loadout-menu"]:
			options["altar_preview"] = true
			continue
		if arg in ["--dev", "--capture", "--physical", "--nohud", "--no-batching", "--no-reveal"]:
			continue
		var pair := arg.split("=", true, 1)
		if pair.size() != 2:
			push_error("Unknown option: " + arg)
			return {}
		var value := pair[1]
		match pair[0]:
			"--scene":
				if not Scenes.LIST.has(value):
					push_error("Unknown scene: " + value)
					return {}
				options["scene"] = value
			"--season":
				if not SceneDef.SEASONS.has(value):
					push_error("Unknown season: " + value)
					return {}
				options["season"] = value
			"--weather":
				if not TimeOfDay.WEATHERS.has(value):
					push_error("Unknown weather: " + value)
					return {}
				options["weather"] = value
			"--time", "--shots":
				var names := value.split(",") if pair[0] == "--shots" else PackedStringArray([value])
				for time_name in names:
					if not TimeOfDay.ORDER.has(time_name):
						push_error("Unknown time: " + time_name)
						return {}
				options["shots" if pair[0] == "--shots" else "time"] = Array(names) if pair[0] == "--shots" else value
			"--tag":
				if safe_tag.search(value) == null:
					push_error("Capture tag must contain only letters, numbers, underscores or hyphens")
					return {}
				options["tag"] = value
			"--pos":
				var coords := value.split(",")
				if coords.size() != 2 or not coords[0].is_valid_float() or not coords[1].is_valid_float():
					push_error("Position must be --pos=x,z")
					return {}
				var pos := Vector3(float(coords[0]), 0.0, float(coords[1]))
				if not pos.is_finite():
					push_error("Position must be finite")
					return {}
				options["pos"] = pos
			_:
				push_error("Unknown option: " + arg)
				return {}
	return options


func _save_capture(path: String) -> bool:
	# 被遮住的 macOS 視窗仍跑 process，但不一定繪圖。主動完成反射六面與霧的歷史幀再讀回。
	for i in CAPTURE_RENDER_SETTLE_FRAMES:
		RenderingServer.force_sync()
		RenderingServer.force_draw(false)
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty() or img.save_png(path) != OK:
		push_error("Could not save capture: " + path)
		get_tree().quit(1)
		return false
	print("captured ", path)
	print("rendered draw calls: ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	return true


## 視覺驗收用：四個時段各拍一張。必須開視窗跑，--headless 沒有畫面。
func _capture_all() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Capture requires a rendered window; remove --headless")
		get_tree().quit(2)
		return
	var dir := ProjectSettings.globalize_path("res://test_output")
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		push_error("Could not create capture directory: " + dir)
		get_tree().quit(1)
		return
	var t0 := Time.get_ticks_msec()
	for i in CAPTURE_WARMUP_FRAMES:
		await get_tree().process_frame
	var ms := float(Time.get_ticks_msec() - t0) / CAPTURE_WARMUP_FRAMES
	print("warmup: %.1f ms/process frame, draw calls %d, objects %d" % [ms,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
	# 暖機之後另量固定幀數，避免把首次 shader 編譯當成穩態效能。
	t0 = Time.get_ticks_usec()
	var total_draw_calls := 0
	for i in CAPTURE_SAMPLE_FRAMES:
		await get_tree().process_frame
		total_draw_calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	ms = float(Time.get_ticks_usec() - t0) / (CAPTURE_SAMPLE_FRAMES * 1000.0)
	print("steady process cadence: %.1f ms/frame, observed draw calls %.0f (%d frames; not a GPU FPS benchmark)" % [
		ms, float(total_draw_calls) / CAPTURE_SAMPLE_FRAMES, CAPTURE_SAMPLE_FRAMES])
	var shots: Array = _options["shots"]
	var tag: String = "_" + _options["tag"] if not _options["tag"].is_empty() else ""
	if _options.has("altar_preview") and _nearest_altar() != Elements.Type.EARTH:
		push_error("Altar capture did not reach the earth altar")
		get_tree().quit(1)
		return
	for time_name in shots:
		time_of_day.set_time(time_name, true)
		for i in CAPTURE_SETTLE_FRAMES:
			await get_tree().process_frame
		var path := "%s/shot_%s%s.png" % [dir, time_name, tag]
		if not _save_capture(path):
			return
	if not tag.is_empty():
		get_tree().quit()
		return
	# 用實際佇列拍滿四元素的村景，方便在遊戲尺寸核對按鍵與環繞光點。
	time_of_day.set_time("day", true)
	for element in player.loadout:
		player.queue.add(element)
	for i in CAPTURE_SETTLE_FRAMES:
		await get_tree().process_frame
	if not _save_capture("%s/shot_day_elements.png" % dir):
		return
	player.queue.clear()
	# 最後多拍一張「夜晚施法中」：確認排元素 → 融合 → 施放這條路走得通，也看法術光照在場景上的樣子
	time_of_day.set_time("night", true)
	for i in CAPTURE_SETTLE_FRAMES:
		await get_tree().process_frame
	player.queue.add(Elements.Type.WATER)
	player.queue.add(Elements.Type.FIRE)
	player.queue.fuse_last_two()
	player.queue.add(Elements.Type.LIGHTNING)
	player.cast_queue(Vector3(1, 0, 0.25))
	player.queue.add(Elements.Type.FIRE)
	player.queue.add(Elements.Type.FIRE)
	player.queue.add(Elements.Type.LIGHTNING)
	for i in 22:
		await get_tree().process_frame
	if not _save_capture("%s/shot_night_cast.png" % dir):
		return
	get_tree().quit()
