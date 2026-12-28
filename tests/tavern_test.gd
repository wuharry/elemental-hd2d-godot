extends SceneTree
## godot --headless --fixed-fps 60 --path . --script res://tests/tavern_test.gd

const E := Elements.Type
const Routes := preload("res://tests/adventure_route_test.gd")
var passed := 0
var failed := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", what)


func _settle() -> void:
	for i in 5:
		await physics_frame


func _run() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	var player: Player = main.player
	var street: Vector2 = main.world.def.interactions.go_tavern
	main._place_player(street)
	player.queue.add(E.WATER)
	await _settle()
	_check(not main._gate_charging and main.hud._interaction == "go_tavern", "靠近顯示旅店按鈕，停在門邊不會進屋")
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_E
		key.physical_keycode = KEY_E
		key.pressed = pressed
		root.push_input(key)
	await Routes.wait_for_transition(main)
	await _settle()
	_check(main.world.def.id == "tavern" and main._nearest_interaction().is_empty(), "E 進屋後離開回程觸發範圍")
	if main.world.def.id != "tavern" or main.spell_runtime.env_objects.is_empty():
		quit(1)
		return
	_check(player.queue.slots == [E.WATER], "過門不收杖，保留手動佇列")
	var rt: SpellRuntime = main.spell_runtime
	var hearth: Dictionary = rt.env_objects[0]
	var glow: Node3D = hearth.flame_root
	_check(hearth.lit and glow.is_visible_in_tree() and glow.get_child_count() > 3, "合批後保留獨立爐火")
	main._place_player(Vector2(-4, -0.45))
	await _settle()
	player.cast_queue(Vector3.FORWARD)
	_check(not hearth.lit and not glow.is_visible_in_tree() and player.queue.is_empty(), "水扇熄火、收掉燈光")
	_check(hearth.body.collision_layer != 0, "熄火不移除壁爐碰撞")
	player.queue.add(E.FIRE)
	player.cast_queue(Vector3.FORWARD)
	_check(hearth.lit and glow.is_visible_in_tree(), "火扇重新點亮")
	for element in [E.WATER, E.FIRE, E.EARTH]:
		player.queue.add(element)
	player.cast_queue(Vector3.FORWARD)
	_check(not hearth.lit, "窯燒泥流同時掃過壁爐與碰撞體只反應一次")
	player.queue.add(E.FIRE)
	player.cast_queue(Vector3.FORWARD)
	# 從西桌南邊隔桌瞄向爐口，再用土彈打同一張桌子。
	main._place_player(Vector2(-4.42, 2.99))
	await _settle()
	var origin := player.position + Vector3.UP * 0.9
	var table := rt._trace(origin, origin + Vector3.FORWARD * 2, [player.get_rid()])
	_check(not table.is_empty() and table.collider != hearth.body, "長桌有獨立碰撞")
	player.queue.add(E.EARTH)
	player.cast_queue(Vector3.FORWARD)
	await _settle()
	var after := rt._trace(origin, origin + Vector3.FORWARD * 2, [player.get_rid()])
	_check(not after.is_empty() and after.get("rid") == table.get("rid") and rt.projectiles.is_empty(), "土彈被攔下，桌子完好")
	main._place_player(Vector2(-1.3, -0.42))
	await _settle()
	player.queue.add(E.FIRE)
	player.queue.add(E.ARCANE)
	_check(player.queue.fuse_last_two() and player.queue.slots == [E.LIGHT], "室內正常融合光")
	player.cast_queue(Vector3.LEFT)
	var pool := rt.fx._lights
	var light := pool.filter(func(slot: Dictionary) -> bool:
		return slot.life == TimeOfDay.PRESETS.indoor_light.seconds and slot.light.position.x < -5.0)
	_check(light.size() == 1 and hearth.lit, "光束照亮西牆，未改變壁爐")
	for i in 375:
		await physics_frame
	_check(light.size() == 1 and not light[0].light.visible, "餘光淡出回收")
	var rain: Array[int] = [E.MIST, E.WATER, E.WATER]
	player.knowledge.unlock_named("rain")
	for i in 3:
		player.knowledge.record_use("rain")
	for element in rain:
		player.queue.add(element)
	player.cast_queue(Vector3.RIGHT)
	_check(player.queue.slots == rain and main.world_clock.rain_remaining == 0, "手搓降雨受阻，保留原配方")
	_check(player.knowledge.equip_shortcut(0, rain, "rain") and player.arm_shortcut(0), "選取降雨快捷")
	player.cast_queue(Vector3.RIGHT)
	_check(player.knowledge.cooldown_left("rain") == 0 and player.armed_shortcut == -1 and player.queue.slots == rain,
		"室內禁雨，快捷不扣冷卻")
	main.time_of_day.set_weather("rain", true)
	_check(main.time_of_day.rain_wetness == 0 and main.time_of_day.rain_intensity == 0, "戶外雨勢不會淋進屋內")
	main._place_player(main.world.def.interactions.go_village)
	await _settle()
	_check(main.hud._interaction == "go_village" and not main._gate_charging, "南面踏墊可點回村")
	var button: Dictionary = main.hud._interact_widget
	if not button.is_empty():
		for pressed: bool in [true, false]:
			var tap := InputEventScreenTouch.new()
			tap.position = root.get_final_transform() * button.c
			tap.pressed = pressed
			root.push_input(tap)
	await Routes.wait_for_transition(main)
	await _settle()
	_check(main.world.def.id == "village" and main.rig.follow_limit == Vector2.INF, "觸控出屋還原鏡頭")
	_check(is_equal_approx(Vector2(player.position.x, player.position.z).distance_to(street), 2.65)
		and main._nearest_interaction().is_empty(), "回同一間店的門外，不會自動折返")
	_check(not is_instance_valid(glow) and get_nodes_in_group("interactive_hearths").is_empty(), "過門清除爐火")
	player.cast_queue(Vector3.RIGHT)
	_check(main.world_clock.rain_remaining > 0 and player.queue.is_empty(), "出屋後可放原手動配方")
	main.switch_scene("dungeon")
	await _settle()
	var braziers: Array = main.spell_runtime.env_objects.filter(func(obj: Dictionary) -> bool: return obj.has("source"))
	_check(braziers.size() >= 4 and main.spell_runtime._spell_rejection(player.knowledge.manual_spell(rain), Vector3.LEFT) != "",
		"地牢高火盆也能互動，室內同樣禁雨")
	if not braziers.is_empty():
		var basin: Dictionary = braziers[0]
		main._place_player(Vector2(basin.pos.x, basin.pos.z + 2))
		await _settle()
		player.queue.add(E.WATER)
		player.cast_queue(Vector3.FORWARD)
		_check(not basin.lit and not basin.flame_root.visible, "水澆熄地牢石盆")
		player.queue.add(E.FIRE)
		player.cast_queue(Vector3.FORWARD)
		_check(basin.lit and basin.flame_root.visible, "火重燃地牢石盆")
	main.free()
	print("tavern: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
