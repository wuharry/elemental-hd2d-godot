extends SceneTree
## godot --headless --fixed-fps 60 --path . --script res://tests/shop_rooms_test.gd
## 用真實玩家、進門預載與施法碰撞來驗證。每列從同一位置朝北瞄準工作台。
const Routes := preload("res://tests/adventure_route_test.gd")
const E := Elements.Type
const CASES := {
	"tailor": ["village", "loom", Vector2(-2.57, 0.45), "moon",
		{E.FIRE:"flame", E.LIGHTNING:"bolt", E.ICE:"snow", E.WATER:"moon"}],
	"bakery": ["village", "oven", Vector2(-2.72, 0.45), "dough", {E.FIRE:"baked", E.WATER:"dough"}],
	"apothecary": ["village", "cauldron", Vector2(0, 1.2), "tonic",
		{E.FIRE:"boiling", E.WATER:"bloom", E.ICE:"frozen", E.LIGHTNING:"tonic"}],
	"dyeworks": ["dye_quay", "vat", Vector2(0, 1.47), "clean",
		{E.FIRE:"red", E.ICE:"indigo", E.LIGHTNING:"gold", E.WATER:"clean"}],
	"clocktower": ["plaza", "orrery", Vector2(0, 1.47), "idle",
		{E.LIGHTNING:"spin", E.ICE:"frost", E.WATER:"tide", E.FIRE:"idle"}],
}
var passed := 0
var failed := 0
var main: Node
var player: Player
var transitions := 0
var visited := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label)


func _settle(count := 5) -> void:
	for i in count:
		await physics_frame


func _enter(touch: bool) -> void:
	for pressed: bool in [true, false]:
		if touch:
			var tap := InputEventScreenTouch.new()
			tap.position = root.get_final_transform() * main.hud._interact_widget.c
			tap.pressed = pressed
			root.push_input(tap)
		else:
			var event := InputEventKey.new()
			event.keycode = KEY_E
			event.physical_keycode = KEY_E
			event.pressed = pressed
			root.push_input(event)
	await Routes.wait_for_transition(main)
	await _settle()


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	player = main.player
	player.knowledge.unlock_named("rain")
	for i in SpellKnowledge.PROTOTYPE_MASTERY_USES:
		player.knowledge.record_use("rain")
	player.knowledge.equip_shortcut(0, [E.MIST, E.WATER, E.WATER], "rain")
	main.set_season("winter")
	var touch := false
	for room: String in CASES:
		await _visit(room, touch)
		touch = not touch
	_check(visited == CASES.size(), "五間店均完成往返")
	main.free()
	print("shop rooms: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _visit(room: String, touch: bool) -> void:
	var spec: Array = CASES[room]
	var outside: String = spec[0]
	main.switch_scene(outside)
	await _settle()
	var door := "go_" + room
	var street: Vector2 = main.world.def.interactions[door]
	var landing: Vector2 = street + main.world.def.entry_directions[door] * 2.65
	main._place_player(street)
	player.queue.clear()
	player.queue.add(E.FIRE)
	await _settle()
	_check(not main._gate_charging and main.hud._interaction == door, room + " 門口停留")
	if main.hud._interaction != door:
		return
	await _enter(touch)
	_check(main.world.def.id == room and main._nearest_interaction().is_empty(), room + " 進店不自動回頭")
	var stations := get_nodes_in_group("shop_stations")
	_check(stations.size() == 1 and stations[0].key == spec[1], room + " 工作台登記一次")
	if main.world.def.id != room or stations.size() != 1:
		return
	var station: ShopStation = stations[0]
	_check(not TownPieces.leaf_snow and not main.world.def.outer_ground, room + " 冬季不帶戶外積雪")
	_check(station.state == spec[3] and player.queue.slots == [E.FIRE], room + " 初始狀態與待發元素")
	var body := station.body
	main._place_player(spec[2])
	await _settle()
	var origin := player.position + Vector3.UP * 0.9
	var runtime: SpellRuntime = main.spell_runtime
	var ray := runtime._trace(origin, origin + Vector3.FORWARD * 5, [player.get_rid()])
	_check(ray.get("collider") == body, room + " 施法位置能直視工作台")
	_check(player.arm_shortcut(0), room + " 選擇降雨")
	player.cast_queue(Vector3.FORWARD)
	_check(player.knowledge.cooldown_left("rain") == 0 and player.queue.slots == [E.FIRE]
		and main.world_clock.rain_remaining == 0, room + " 禁雨不消耗快捷與佇列")
	player.queue.clear()
	# 背向施法應該落空。光束在室內可留下局部照明。
	player.queue.add(E.FIRE)
	player.queue.add(E.ARCANE)
	player.queue.fuse_last_two()
	player.cast_queue(Vector3.BACK)
	var lamps: Array = runtime.fx._lights
	_check(station.state == spec[3] and lamps.any(func(slot: Dictionary) -> bool:
		return slot.life == TimeOfDay.PRESETS.indoor_light.seconds), room + " 反向照明不會誤觸")
	station.changed.connect(func(_mode: String) -> void: transitions += 1)
	for element: int in spec[4]:
		var before := transitions
		player.queue.add(element)
		player.cast_queue(Vector3.FORWARD)
		await _settle(36)
		var expected: String = spec[4][element]
		_check(player.queue.is_empty() and station.state == expected and transitions == before + 1,
			"%s 單次命中 %s，實際 %s" % [room, expected, station.state])
		var visible := 0
		for variant: Node3D in station._variants:
			if variant.is_visible_in_tree():
				visible += 1
		_check(visible == 1, room + " 只有一種狀態可見")
	player.queue.add(E.EARTH)
	player.cast_queue(Vector3.FORWARD)
	await _settle(36)
	var hit := runtime._trace(origin, origin + Vector3.FORWARD * 5, [player.get_rid()])
	_check(is_instance_valid(body) and hit.get("collider") == body, room + " 土彈不擊毀家具")
	player.queue.add(E.ICE)
	main._place_player(main.world.def.interactions["go_" + outside])
	await _settle()
	_check(main.hud._interaction == "go_" + outside and not main._gate_charging, room + " 回程提示")
	if main.hud._interaction != "go_" + outside:
		return
	await _enter(not touch)
	_check(not is_instance_valid(station) and get_nodes_in_group("shop_stations").is_empty(), room + " 卸載動態物件")
	var pos := Vector2(player.position.x, player.position.z)
	_check(main.world.def.id == outside and pos.distance_to(landing) < 0.1 and main._nearest_interaction().is_empty(),
		"%s 原門回街上 %s，實際 %s" % [room, landing, pos])
	_check(player.queue.slots == [E.ICE] and main.rig.follow_limit == Vector2.INF, room + " 出門不清佇列並還原鏡頭")
	print("checked ", room, " door ", street, " landing ", pos)
	visited += 1
