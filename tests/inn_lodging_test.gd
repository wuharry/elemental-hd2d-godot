extends "res://tests/shop_rooms_test.gd"
## 沿用店屋測試的 E、觸控與過門等待。只在街上設定起點，從進門到下樓全程實走。
## godot --headless --fixed-fps 60 --path . --script res://tests/inn_lodging_test.gd

const LANDING := 2.585
const FOOT := Vector2(6.12, 0.15)


func _walk(goal: Vector2, climbing := false) -> void:
	var in_contact := true
	var largest_rise := 0.0
	for i in 135:
		var d := goal - Vector2(player.position.x, player.position.z)
		if d.length() <= 0.055:
			break
		var input := Vector3(d.x, 0, d.y).normalized().rotated(Vector3.UP, -player.camera_yaw)
		player.move_input = Vector2(input.x, input.z) * minf(1.0, d.length() / 0.42)
		var previous := player.position.y
		await physics_frame
		in_contact = in_contact and player.is_on_floor()
		largest_rise = maxf(largest_rise, absf(player.position.y - previous))
	player.move_input = Vector2.ZERO
	await _settle()
	if climbing:
		_check(in_contact and largest_rise < 0.12 and largest_rise > 0.01, "每幀沿階面升降 %s" % largest_rise)
	_check(goal.distance_to(Vector2(player.position.x, player.position.z)) < 0.11,
		"%s 實走到 %s，實際 %s" % [main.world.def.id, goal, player.position])


func _through(action: String, touch := false) -> bool:
	var ready: bool = main.hud._interaction == action and not main._gate_charging
	_check(ready, "門口應提示 " + action + "，實際 " + main.hud._interaction)
	if not ready:
		return false
	await _enter(touch)
	var arrived: bool = main.world.def.id == action.trim_prefix("go_")
	_check(arrived, "過門 " + action)
	return arrived


func _room(id: String, touch: bool) -> void:
	var door := "go_" + id
	var stand: Vector2 = main.world.def.interactions[door]
	await _walk(stand)
	_check(absf(player.position.y - LANDING) < 0.025, id + " 到門前踩在走廊上")
	player.queue.clear()
	player.queue.add(E.WATER)
	if not await _through(door, touch):
		return
	_check(player.aim_dir.is_equal_approx(Vector3.FORWARD) and not main.hud._outdoor, id + " 進門面向房內")
	_check(main._nearest_interaction().is_empty() and player.queue.slots == [E.WATER], id + " 帶水入房")
	var runtime: SpellRuntime = main.spell_runtime
	var fires := runtime.env_objects.filter(func(obj: Dictionary) -> bool: return obj.kind == "brazier")
	var basins := get_nodes_in_group("shop_stations")
	_check(fires.size() == 1 and basins.size() == 1, id + " 暖爐與盥洗架各一")
	if fires.size() != 1 or basins.size() != 1:
		return
	var fire: Dictionary = fires[0]
	var basin: ShopStation = basins[0]
	_check(fire.lit and basin.key == "washstand" and basin.state == "water", id + " 火亮、有清水")
	_check(player.arm_shortcut(0), id + " 選降雨")
	player.cast_queue(Vector3.FORWARD)
	_check(player.queue.slots == [E.WATER] and player.knowledge.cooldown_left("rain") == 0
		and main.world_clock.rain_remaining == 0, id + " 屋內禁雨，保留原配方和快捷")
	await _walk(Vector2(2 if id == "inn_east" else 0, 0.10))
	player.cast_queue(Vector3.FORWARD)
	_check(not fire.lit and not fire.flame_root.visible, id + " 水扇澆熄火與煙")
	player.queue.add(E.FIRE)
	player.cast_queue(Vector3.FORWARD)
	_check(fire.lit and fire.flame_root.visible, id + " 火扇重燃")
	await _walk(Vector2(-1.45, 1.25))
	player.queue.add(E.ICE)
	player.cast_queue(Vector3.LEFT)
	await _settle(36)
	_check(basin.state == "frozen", id + " 盥洗盆結冰")
	player.queue.add(E.FIRE)
	player.cast_queue(Vector3.LEFT)
	_check(basin.state == "water", id + " 冰融化")
	var origin := player.position + Vector3.UP * 0.9
	player.queue.add(E.EARTH)
	player.cast_queue(Vector3.LEFT)
	await _settle(36)
	var hit := runtime._trace(origin, origin + Vector3.LEFT * 4, [player.get_rid()])
	_check(hit.get("collider") == basin.body, id + " 土彈後家具仍擋路")
	player.queue.add(E.FIRE)
	player.queue.add(E.ARCANE)
	_check(player.queue.fuse_last_two(), id + " 融合光")
	player.cast_queue(Vector3.BACK)
	_check(runtime.fx._lights.any(func(slot: Dictionary) -> bool:
		return slot.life == TimeOfDay.PRESETS.indoor_light.seconds), id + " 角落留下餘光")
	if id == "inn_east":
		player.queue.add(E.ICE)
		player.cast_queue(Vector3.LEFT)
		await _settle(36)
		await _walk(Vector2(2, 0.1))
		player.queue.add(E.WATER)
		player.cast_queue(Vector3.FORWARD)
		_check(not fire.lit and basin.state == "frozen", "離開套房前爐熄、盆凍")
	player.queue.add(E.ICE)
	await _walk(Vector2(0, 2.87))
	if not await _through("go_tavern", not touch):
		return
	_check(player.position.distance_to(Vector3(stand.x, LANDING, stand.y)) < 0.045
		and player.is_on_floor(), id + " 回到原門前")
	_check(player.aim_dir.is_equal_approx(Vector3.BACK), id + " 出房面向迴廊")
	_check(player.queue.slots == [E.ICE] and not is_instance_valid(basin), id + " 帶冰回走廊，卸載房間")
	visited += 1


func _tour() -> void:
	var street: Vector2 = main.world.def.interactions.go_tavern
	var out: Vector2 = main.world.def.entry_directions.go_tavern
	main._place_player(street + out * 2.65)
	await _settle()
	await _walk(street + out * 0.55)
	if not await _through("go_tavern"):
		return
	await _walk(Vector2(0, 2.77))
	await _walk(Vector2(FOOT.x, 2.77))
	await _walk(FOOT)
	await _walk(Vector2(FOOT.x, -1.73), true)
	var middle := player.position
	await _settle(30)
	_check(middle.y > 1.1 and middle.y < 1.6 and middle.distance_to(player.position) < 0.015
		and main._nearest_interaction().is_empty(), "半途放開搖桿停在階上，沒有房門提示")
	await _walk(Vector2(FOOT.x, -4.02), true)
	var rt: SpellRuntime = main.spell_runtime
	var points := rt.aim_points({"cast_type": "zone", "range": 0.0}, Vector3.LEFT)
	_check(absf(points[0].y - LANDING - 0.03) < 0.015, "貼身法術落在迴廊樓板")
	player.queue.add(E.MIST)
	player.cast_queue(Vector3.LEFT)
	_check(not rt.zones.is_empty() and absf(rt.zones[0].node.global_position.y - LANDING - 0.03) < 0.05,
		"迴廊放霧，實體法術留在二樓")
	for room: String in ["inn_east", "inn_middle", "inn_west"]:
		await _room(room, room == "inn_middle")
		if main.world.def.id != "tavern":
			return
	await _walk(Vector2(FOOT.x, -4.02))
	if not await _through("go_inn_east"):
		return
	var saved: Dictionary = main.spell_runtime.inn_state()
	var stove := get_first_node_in_group("interactive_hearths") as Build.HearthGlow
	_check(not saved.lit and not stove.visible and saved.washstand == "frozen", "走訪別房後套房爐火和冰盆維持")
	await _walk(Vector2(0, 2.87))
	if not await _through("go_tavern", true):
		return
	await _walk(FOOT, true)
	_check(absf(player.position.y) < 0.015, "下樓回到一樓")
	await _walk(Vector2(FOOT.x, 2.77))
	await _walk(Vector2(0, 2.77))
	# 從櫃台西側繞進服務走道，正上方是第二扇門。
	await _walk(Vector2(0, -3.64))
	await _walk(Vector2(4, -3.64))
	_check(main._nearest_interaction().is_empty() and player.position.y < 0.02, "不能隔著吧檯樓板進客房")
	await _walk(Vector2(0, -3.64))
	await _walk(Vector2(0, 3.42))
	await _through("go_village", true)
	_check(main._inn_rooms.is_empty() and main.hud._outdoor, "離開旅店清理局部狀態，恢復戶外提示")
	_check(player.position.distance_to(Vector3(street.x + out.x * 2.65, 0, street.y + out.y * 2.65)) < 0.05,
		"原路返回村莊東街")


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	player = main.player
	player.knowledge.unlock_named("rain")
	for i in SpellKnowledge.PROTOTYPE_MASTERY_USES:
		player.knowledge.record_use("rain")
	player.knowledge.equip_shortcut(0, [E.MIST, E.WATER, E.WATER], "rain")
	await _tour()
	_check(visited == 3, "三間客房均完成往返")
	main.free()
	print("inn lodging: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
