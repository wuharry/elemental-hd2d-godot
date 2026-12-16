extends SceneTree
## 從市集繞進風峽再折返，經廣場、瀑谷、森林與祭壇回村。逐季檢查天氣、碰撞及訓練狀態。
## godot --headless --path . --script res://tests/river_seasons_test.gd

var main: Node
var passed := 0
var failed := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label)


func _cross(target: String, action := "") -> bool:
	var key := "go_" + target if action.is_empty() else action
	var def: SceneDef = main.world.def
	if not def.interactions.has(key):
		_check(false, def.id + " 缺少 " + key)
		return false
	var gate: Vector2 = def.interactions[key]
	main.player.position = Vector3(gate.x, 0, gate.y)
	main._update_interaction()
	main.interact()
	if not action.is_empty():
		await create_timer(main.GATE_CHARGE_SECONDS + 0.15).timeout
	_check(main.world.def.id == target, def.id + " → " + target)
	return main.world.def.id == target


func _collisions(world: GameWorld) -> Array[String]:
	var layout: Array[String] = []
	for shape: CollisionShape3D in world.find_children("*", "CollisionShape3D", true, false):
		# 敵人會自主移動，場景靜態碰撞才應全數對齊。
		if shape.shape is BoxShape3D and shape.get_parent() is StaticBody3D:
			layout.append(str(shape.global_transform, shape.shape.size))
	layout.sort()
	return layout


func _run() -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await physics_frame
	var tod: TimeOfDay = main.time_of_day
	var dev := OS.is_debug_build() and OS.get_cmdline_user_args().has("--dev")
	main.player.accept_keyboard = false
	main.player.queue.add(Elements.Type.WATER)
	main.set_season("spring")
	tod.set_time("dusk", true)
	tod.set_weather("rain", true)
	for id: String in ["market", "dye_quay", "wind_gorge", "dye_quay", "market", "plaza", "falls", "forest"]:
		var incoming: String = main.current_season
		if not await _cross(id):
			break
		_check(main.world.def.season == incoming, id + " 保留入口季節 " + incoming)
		var layout := _collisions(main.world)
		var spawn: Vector3 = main.player.position
		var runtime: SpellRuntime = main.spell_runtime
		if id == "forest":
			runtime.toggle_turret()
			runtime.enemies[0].combat_state.health -= 7.0
		var health := runtime.enemies[0].combat_state.health if id == "forest" else 0.0
		for i in 4:
			var season: String = SceneDef.SEASONS[(SceneDef.SEASONS.find(incoming) + i) % 4]
			if i > 0:
				if dev:
					main.hud.emit_signal("season_requested", season)
				else:
					main.set_season(season)
			await process_frame
			var def: SceneDef = main.world.def
			var label := id + " " + season
			var village := Scenes.make("village", season)
			_check(def.supports_seasons and def.season == season and main.current_season == season,
				label + " 場景與世界季節同步")
			if dev:
				_check(main.hud.get("_season") == season and main.hud.get("_supports_seasons"),
					label + " DEV 天象鈕同步")
			_check(def.ground["base"] == village.ground["base"] and def.grass_atlas == village.grass_atlas
				and def.flower_atlas == village.flower_atlas and def.ambient == village.ambient, label + " 植被與天氣同步")
			_check(def.ground["path"] == ("dirt" if id in ["falls", "forest", "wind_gorge"] else "cobble"), label + " 保留道路材質")
			if id == "forest":
				_check(def.ground["path_roughness"] == 1.0 and def.bridges.size() == 2, label + " 森林雙橋與土路")
				_check(runtime == main.spell_runtime and runtime.turret_mode == Elements.Type.FIRE
					and runtime.enemies[0].terrain == def and runtime.enemies[0].combat_state.health == health,
					label + " 切季不重置訓練或敵人")
				_check(get_nodes_in_group("spell_runtime").size() == 1 and runtime.get_parent() == main.world,
					label + " 場上法術與新佈景相連")
			_check(main.player.position.distance_to(spawn) < 0.03 and main.player.queue.slots == [Elements.Type.WATER],
				label + " 換季保留位置和佇列")
			_check(_collisions(main.world) == layout, label + " 換季碰撞不動")
			_check(tod.current == "dusk" and tod.weather == "rain" and tod.is_snowing() == (season == "winter"),
				label + " 保留時段與天氣，冬雨轉雪")
			if season == "winter":
				var storms := get_nodes_in_group("snow_only")
				_check(storms.size() == 1 and storms[0].emitting and is_zero_approx(tod.rain_intensity)
					and get_nodes_in_group("rain_only").all(func(p: Node) -> bool: return not p.emitting),
					label + " 雪粒取代雨滴")
				_check(def.flower_count == 0 and main.world.butterfly_homes.is_empty() and main.world.leaf_emitters.is_empty()
					and def.houses.all(func(h: Dictionary) -> bool: return h.get("snow", false)), label + " 積雪與冬眠")
			else:
				_check(get_nodes_in_group("snow_only").is_empty() and tod.rain_intensity > 0.0, label + " 暖季下雨")
	if main.world.def.id == "forest" and await _cross("village", "to_village"):
		_check(main.world.def.season == "spring" and tod.weather == "rain", "森林經傳送門回村保留春雨")
		main.set_season("winter")
		if await _cross("forest", "to_altar"):
			_check(main.world.def.season == "winter" and tod.is_snowing()
				and main._nearest_altar() == Elements.Type.EARTH, "從冬季村莊抵達雪中土祭壇")
			if await _cross("falls"):
				_check(main.world.def.season == "winter" and tod.is_snowing() and tod.current == "dusk",
					"從森林往瀑谷延續黃昏降雪")
				var at := Vector2(main.player.position.x, main.player.position.z)
				_check(main.world.def.path_info(at).x < 0.05 and main._nearest_interaction().is_empty(),
					"森林往瀑谷的落點在北口土路中央，已離開互動範圍")
	print("river seasons: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
