extends SceneTree
## 冒險主線路線測試：載入真正的 main 場景，從村莊一路互動走到熔岩礦坑再折返。
## 每一站檢查：互動後真的換到目標場景、落點不在空洞裡、落點沒有卡在碰撞體中（至少三個方向走得動）、
## 抵達後不在任何互動範圍內（不會原地連環觸發），而且從落點走得回那扇門。
## 用法：godot --headless --path . --script res://tests/adventure_route_test.gd

const ROUTE := ["village", "forest", "frost_pass", "snow", "cavern_entry", "dungeon", "lava_mine"]

var _failed := 0
var _passed := 0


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


## 站到互動點上按互動，等過場結束。
func _use(main: Node, action: String) -> void:
	var point: Vector2 = main.world.def.interactions[action]
	main.player.position = Vector3(point.x, main.world.def.player_start.y, point.y)
	main.player.velocity = Vector3.ZERO
	await _frames(3)
	main._update_interaction()
	main.interact()
	await create_timer(0.6).timeout
	await _frames(3)


func _arrival_checks(main: Node, expected: String, back_action: String) -> void:
	var def: SceneDef = main.world.def
	_check(def.id == expected, "抵達 %s（實際 %s）" % [expected, def.id])
	if def.id != expected:
		return
	var at := Vector2(main.player.position.x, main.player.position.z)
	_check(not def.is_void(at), "%s 落點不在空洞裡 %s" % [expected, at])
	_check(absf(at.x) < def.play_half.x and absf(at.y) < def.play_half.y, "%s 落點在活動範圍內 %s" % [expected, at])
	_check(_free_directions(main.player) >= 3, "%s 落點沒有卡在碰撞體裡 %s" % [expected, at])
	# 村莊的傳送門是既有設計：回村落在門前 1.3 公尺，仍在互動範圍內，但要再按一次才會傳送。
	if expected != "village" or back_action == "go_sewer":
		_check(main._nearest_interaction() == "", "%s 抵達後不在互動範圍內（實際 %s）" % [expected, main._nearest_interaction()])
	if back_action != "" and def.interactions.has(back_action):
		# 朝回程的門走過去，確認真的走得到互動範圍。
		var door: Vector2 = def.interactions[back_action]
		for i in 240:
			var here := Vector2(main.player.position.x, main.player.position.z)
			if here.distance_to(door) < 1.2:
				break
			var dir := here.direction_to(door)
			main.player.move_input = Vector2(dir.x, dir.y).rotated(main.player.camera_yaw)
			await physics_frame
		main.player.move_input = Vector2.ZERO
		var here := Vector2(main.player.position.x, main.player.position.z)
		_check(here.distance_to(door) < 1.85, "%s 從落點走得回 %s（距離 %.2f）" % [expected, back_action, here.distance_to(door)])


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
	main.player.set_physical_enabled(true)
	await _walk_loop(main, ["village", "sewer", "root_hollow", "wind_gorge", "dye_quay", "market", "plaza", "falls", "forest", "astral_nexus", "forest", "falls", "plaza", "village"])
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
