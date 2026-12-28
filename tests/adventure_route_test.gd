extends SceneTree
## 冒險主線路線測試：載入真正的 main 場景，走過路口與橋面，特殊入口仍按互動。
## 每一站檢查：真的換到目標場景、落點在地面或橋面、落點沒有卡在碰撞體中（至少三個方向走得動）、
## 抵達後不在任何互動範圍內（不會原地連環觸發），而且從落點走得回那扇門。
## 用法：godot --headless --path . --script res://tests/adventure_route_test.gd

const ROUTE := ["village", "forest", "frost_pass", "snow", "cavern_entry", "dungeon", "lava_mine"]
const TRANSITION_TIMEOUT_MS := 30_000

var _failed := 0
var _passed := 0
var _crossed := {}


func _init() -> void:
	_run.call_deferred()


func _check(cond: bool, what: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: ", what)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _free_directions(player: CharacterBody3D) -> int:
	var free := 0
	for dir: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		if not player.test_move(player.global_transform, dir * 0.4):
			free += 1
	return free


## 過場可暫停物理，固定幀測試的遊戲時間也不代表載入耗時。
static func wait_for_transition(main: Node) -> void:
	var tree := main.get_tree()
	var deadline := Time.get_ticks_msec() + TRANSITION_TIMEOUT_MS
	while main._gate_charging:
		if Time.get_ticks_msec() >= deadline:
			printerr("FAIL: %s 過場逾時" % main.world.def.id)
			tree.quit(1)
			return
		await tree.process_frame


## 和四季測試共用同一條實走路徑。回傳空字串表示完成，否則說明卡在哪一步。
static func cross_exit(main: Node, action: String) -> String:
	var tree := main.get_tree()
	var origin: SceneDef = main.world.def
	if not origin.interactions.has(action):
		return "缺少出口"
	var player: Player = main.player
	player.move_input = Vector2.ZERO
	player.velocity = Vector3.ZERO
	main._place_player(origin.interactions[action])
	for i in 3:
		await tree.physics_frame
	if main._gate_charging or main.world.def != origin:
		return "停在門內就觸發過圖"
	main._update_interaction()
	if origin.is_walk_exit(action):
		if not main._nearest_interaction().is_empty() or not main.hud._interact_widget.is_empty():
			return "步行出口仍顯示互動提示"
		for down: bool in [true, false]:
			var event := InputEventKey.new()
			event.keycode = KEY_E
			event.physical_keycode = KEY_E
			event.pressed = down
			tree.root.push_input(event)
		await tree.physics_frame
		if main._gate_charging or main.world.def != origin:
			return "在門內按 E 就換區"
		var outward := origin.exit_normal(action)
		var edge := origin.exit_point(action)
		var remaining := INF
		for i in 180:
			if main._gate_charging or main.world.def != origin:
				break
			var here := Vector2(player.position.x, player.position.z)
			remaining = (edge - here).dot(outward)
			player.move_input = outward.rotated(player.camera_yaw)
			await tree.physics_frame
		player.move_input = Vector2.ZERO
		if main.world.def == origin and not main._gate_charging:
			return "走向 %s 未換區，實際位置 %s" % [edge, player.position]
		# 最後一次可觀察到的舊區位置，距離分界最多一個物理步。
		if remaining > Player.SPEED / Engine.physics_ticks_per_second + 0.01:
			return "距分界仍有 %.2f m 就觸發" % remaining
	else:
		if main._nearest_interaction() != action:
			return "特殊入口沒有互動提示"
		main.interact()
	await wait_for_transition(main)
	if origin.is_walk_exit(action):
		if tree.paused or main.get_children().any(func(node: Node) -> bool: return node.get_script() == main.RouteCurtain):
			return "步行跨線不應暫停或遮幕"
		if not main._vista or main._vista.other != origin or not main._vista.is_visible_in_tree():
			return "跨線後看不到原區"
		var back := "go_" + origin.id
		var dest: SceneDef = main.world.def
		var delta := Vector2(player.position.x, player.position.z) - dest.exit_point(back)
		if absf(delta.dot(dest.exit_normal(back))) > 0.5:
			return "落點偏離對面同一條分界 %s" % delta
	for i in 3:
		await tree.physics_frame
	if main._gate_charging or main.world.def == origin:
		return "沒有抵達或原地連環換區"
	return ""


func _use(main: Node, action: String) -> void:
	var origin: String = main.world.def.id
	var walk: bool = main.world.def.is_walk_exit(action)
	var error := await cross_exit(main, action)
	if walk and error.is_empty():
		_crossed[origin + "/" + action] = true
	_check(error.is_empty(), "%s %s %s" % [origin, action, error])
	if not error.is_empty():
		quit(1)


func _arrival_checks(main: Node, expected: String, back_action: String) -> void:
	var def: SceneDef = main.world.def
	_check(def.id == expected, "抵達 %s（實際 %s）" % [expected, def.id])
	if def.id != expected:
		return
	var at := Vector2(main.player.position.x, main.player.position.z)
	_check(not def.is_void(at) or def.on_bridge(at), "%s 落點在地面或橋面 %s" % [expected, at])
	_check(absf(at.x) < def.play_half.x and absf(at.y) < def.play_half.y, "%s 落點在活動範圍內 %s" % [expected, at])
	_check(_free_directions(main.player) >= 3, "%s 落點沒有卡在碰撞體裡 %s" % [expected, at])
	# 村莊的傳送門是既有設計：回村落在門前 1.3 公尺，仍在互動範圍內，但要再按一次才會傳送。
	if expected != "village" or back_action == "go_sewer":
		_check(main._nearest_interaction() == "", "%s 抵達後不在互動範圍內（實際 %s）" % [expected, main._nearest_interaction()])
	if back_action != "" and def.interactions.has(back_action):
		# 只走到門內，保留與自動換區分界的距離。
		var door: Vector2 = def.interactions[back_action]
		for i in 240:
			var here := Vector2(main.player.position.x, main.player.position.z)
			if here.distance_to(door) < 1.2 or main._gate_charging or main.world.def != def:
				break
			var dir := here.direction_to(door)
			main.player.move_input = Vector2(dir.x, dir.y).rotated(main.player.camera_yaw)
			await physics_frame
		main.player.move_input = Vector2.ZERO
		var here := Vector2(main.player.position.x, main.player.position.z)
		_check(here.distance_to(door) < 1.85 and not main._gate_charging and main.world.def == def,
			"%s 從落點走得回 %s 且不會提前折返（距離 %.2f）" % [expected, back_action, here.distance_to(door)])


func _run() -> void:
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(8)
	main.player.accept_keyboard = false
	for id in ROUTE:
		_check(Scenes.LIST.has(id), "%s 已登錄在 Scenes.LIST" % id)
	# 去程
	for i in range(1, ROUTE.size()):
		var action: String = "to_altar" if i == 1 else "go_" + ROUTE[i]
		_check(main.world.def.interactions.has(action), "%s 有往 %s 的出口" % [ROUTE[i - 1], ROUTE[i]])
		if not main.world.def.interactions.has(action):
			break
		await _use(main, action)
		await _arrival_checks(main, ROUTE[i], "" if i == 1 else "go_" + ROUTE[i - 1])
	# 回程
	for i in range(ROUTE.size() - 2, -1, -1):
		var action: String = "to_village" if i == 0 else "go_" + ROUTE[i]
		_check(main.world.def.interactions.has(action), "%s 有回 %s 的出口" % [ROUTE[i + 1], ROUTE[i]])
		if not main.world.def.interactions.has(action):
			break
		await _use(main, action)
		await _arrival_checks(main, ROUTE[i], "" if i == 0 or i == ROUTE.size() - 2 else "go_" + ROUTE[i + 1])
	# 石井往返都要留出走回互動點的空間。
	await _use(main, "go_sewer")
	await _arrival_checks(main, "sewer", "go_village")
	await _use(main, "go_village")
	await _arrival_checks(main, "village", "go_sewer")
	# 法師雙向往返，並驗證星環楔石主殿與三張《黑魂 1／3》閉環戰區的步行連通性。
	await _walk_loop(main, [
		"village", "market", "plaza", "village", "plaza", "falls", "forest", "astral_nexus", "forest",
		"frost_pass", "frost_belfry", "snow", "frost_belfry", "frost_pass", "snow", "cavern_entry",
		"dungeon", "sunken_crypt", "dungeon", "lava_mine", "ash_foundry", "lava_mine", "dungeon",
		"cavern_entry", "snow", "frost_pass", "forest", "falls", "plaza", "market",
		"dye_quay", "wind_gorge", "root_hollow", "sewer", "root_hollow", "wind_gorge", "dye_quay", "market", "village",
	])
	# 風峽上方的高地支線，以及把雪山接回染坊環線的晶窟。
	await _walk_loop(main, [
		"village", "market", "dye_quay", "wind_gorge", "storm_terrace", "wind_gorge", "root_hollow", "prism_vault",
		"cavern_entry", "prism_vault", "root_hollow", "sewer", "village",
	])
	main.player.set_physical_enabled(true)
	await _walk_loop(main, ["village", "sewer", "root_hollow", "wind_gorge", "dye_quay", "market", "plaza", "falls", "forest", "astral_nexus", "forest", "falls", "plaza", "village"])
	for id: String in Scenes.LIST:
		var scene := Scenes.make(id)
		for action: String in scene.interactions:
			if scene.is_walk_exit(action):
				var key := id + "/" + action
				_check(_crossed.has(key), "已實走 " + key)
	print("walk directions: ", _crossed.size())
	print("adventure route: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _walk_loop(main: Node, loop: Array) -> void:
	for i in range(1, loop.size()):
		var action: String = "go_" + loop[i]
		if not main.world.def.interactions.has(action):
			_check(false, "%s 缺少 %s" % [main.world.def.id, action])
			break
		await _use(main, action)
		_check(main._nearest_interaction() == "", "抵達 %s 已離開互動範圍" % loop[i])
		await _arrival_checks(main, loop[i], "go_" + loop[i - 1])
