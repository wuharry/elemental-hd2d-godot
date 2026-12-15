extends SceneTree
## 沿村莊、彩棚市集、鐘塔廣場、螢光瀑谷實際換區。每區輪過四季，檢查光影、天氣和碰撞。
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


func _cross(target: String) -> bool:
	var key := "go_" + target
	var def: SceneDef = main.world.def
	if not def.interactions.has(key):
		_check(false, def.id + " 缺少 " + key)
		return false
	var gate: Vector2 = def.interactions[key]
	main.player.position = Vector3(gate.x, 0, gate.y)
	main._update_interaction()
	main.interact()
	_check(main.world.def.id == target, def.id + " → " + target)
	return main.world.def.id == target


func _collisions(world: GameWorld) -> Array[String]:
	var layout: Array[String] = []
	for shape: CollisionShape3D in world.find_children("*", "CollisionShape3D", true, false):
		if shape.shape is BoxShape3D:
			layout.append(str(shape.global_transform, shape.shape.size))
	layout.sort()
	return layout


func _run() -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await physics_frame
	var tod: TimeOfDay = main.time_of_day
	main.player.accept_keyboard = false
	main.player.queue.add(Elements.Type.WATER)
	main.set_season("spring")
	tod.set_time("dusk", true)
	tod.set_weather("rain", true)
	for id: String in ["market", "plaza", "falls"]:
		var incoming: String = main.current_season
		if not _cross(id):
			break
		_check(main.world.def.season == incoming, id + " 保留入口季節 " + incoming)
		var layout := _collisions(main.world)
		var spawn: Vector3 = main.player.position
		for i in 4:
			var season: String = SceneDef.SEASONS[(SceneDef.SEASONS.find(incoming) + i) % 4]
			if i > 0:
				main.hud.emit_signal("season_requested", season)
			await process_frame
			var def: SceneDef = main.world.def
			var label := id + " " + season
			var village := Scenes.make("village", season)
			_check(def.supports_seasons and def.season == season and main.hud.get("_season") == season
				and main.hud.get("_supports_seasons"), label + " HUD 同步")
			_check(def.ground["base"] == village.ground["base"] and def.grass_atlas == village.grass_atlas
				and def.flower_atlas == village.flower_atlas and def.ambient == village.ambient, label + " 植被與天氣同步")
			_check(def.ground["path"] == ("dirt" if id == "falls" else "cobble"), label + " 保留道路材質")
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
	main.switch_scene("village")
	_check(main.world.def.season == main.current_season, "回村保留河岸選擇的季節")
	print("river seasons: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
