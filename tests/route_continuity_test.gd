extends SceneTree
## godot --headless --fixed-fps 60 --path . --script res://tests/route_continuity_test.gd
## 只在起點擺位。用同一指的螢幕事件或實體鍵事件過圖，落地不補發按下。

const Routes := preload("res://tests/adventure_route_test.gd")
const FINGER := 3
enum During { HOLD, RELEASE, CANCEL, STEER }

var main: Node
var player: Player
var center: Vector2
var radius: float
var finger_at: Vector2
var passed := 0
var failed := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label, " 位置 ", player.position, " 輸入 ", player.move_input)


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


func _at() -> Vector2:
	return Vector2(player.position.x, player.position.z)


func _touch(pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = FINGER
	event.position = root.get_final_transform() * (center if pressed else finger_at)
	event.pressed = pressed
	event.canceled = canceled
	root.push_input(event)


func _drag(world_dir: Vector2) -> void:
	finger_at = center + world_dir.rotated(player.camera_yaw) * radius
	var event := InputEventScreenDrag.new()
	event.index = FINGER
	event.position = root.get_final_transform() * finger_at
	root.push_input(event)


func _check_stop(label: String) -> void:
	var start := _at()
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	_touch(false)
	await _steps(9)
	_check(player.move_input.is_zero_approx(), label + " 放手歸零")
	_check(_at().distance_to(start) <= speed * speed / (2.0 * Player.BRAKE) + 0.025, label + " 只走完煞車距離")
	var stopped := _at()
	await _steps(6)
	_check(stopped.distance_to(_at()) < 0.002, label + " 停穩")


func _cross(target: String, during := During.HOLD) -> bool:
	var scene: SceneDef = main.world.def
	var action := "go_" + target
	var label := scene.id + " → " + target
	_check(scene.is_walk_exit(action), label + " 步行出口")
	var outward := scene.exit_normal(action)
	var edge := scene.exit_point(action)
	# 直走從路口前出發，留出預載時間。放手與取消另從冷載入的門口出發。
	var lateral := 0.32 if during == During.HOLD else 0.0
	main._place_player(edge - outward * 1.15 + outward.orthogonal() * lateral)
	if during == During.HOLD or during == During.STEER:
		var deadline := Time.get_ticks_msec() + Routes.TRANSITION_TIMEOUT_MS
		while (not main._vista or main._vista.action != action or not main._pending or not main._pending.finished()) \
				and Time.get_ticks_msec() < deadline:
			await process_frame
		_check(main._vista and main._vista.other.id == target and main._vista.get_child_count() > 0, label + " 跨線前看得見鄰區")
		_check(not main._vista or main._vista.find_children("*", "CollisionObject3D", true, false).is_empty(), label + " 鄰區不提前啟動碰撞")
	await _steps(3)
	for widget: Dictionary in main.hud._widgets:
		if widget.kind == "move":
			center = widget.c
			radius = widget.r
			break
	_touch(true)
	_drag(outward)
	for i in 120:
		await physics_frame
		if main._gate_charging or main.world.def != scene:
			break
	_check(not paused and not main.get_children().any(func(n: Node) -> bool: return n.get_script() == main.RouteCurtain), label + " 無遮幕或暫停")
	if not main._gate_charging and main.world.def == scene:
		_check(false, label + " 未進入過渡")
		_touch(false)
		return false
	if during == During.STEER:
		# 已備妥時，交換可能在兩次物理回呼之間完成。
		var forward: Vector2 = outward if main.world.def == scene else -main.world.def.exit_normal("go_" + scene.id)
		_drag(forward.orthogonal())
	elif during != During.HOLD:
		_touch(false, during == During.CANCEL)
	await Routes.wait_for_transition(main)
	if main.world.def.id != target:
		_check(false, label + " 未抵達")
		return false
	var dest: SceneDef = main.world.def
	var back := "go_" + scene.id
	var normal := dest.exit_normal(back)
	var delta := _at() - dest.exit_point(back)
	_check(delta.dot(normal) <= 0.01 and delta.dot(normal) > -0.48 and absf(delta.dot(normal.orthogonal()) + lateral) < 0.12, label + " 保留橫向位置且無跳步")
	_check(main._vista and main._vista.other.id == scene.id and not paused, label + " 過線後保留原區")
	var landing := _at()
	await _steps(14)
	if during == During.HOLD:
		var forward := -dest.exit_normal(back)
		_check((_at() - landing).dot(forward) > 0.38, label + " 不重按也往門內續走")
		if outward == -forward:
			# 兩邊都朝北。持續推得夠久，確實超過此處走回分界所需的時間。
			var here := _at()
			await _steps(56)
			_check(not main._gate_charging and main.world.def == dest and (_at() - here).dot(forward) > 0.0,
				label + " 持續推動不會自行折返")
		var turn := _at()
		var side := Vector2.DOWN if forward.x != 0 else Vector2.RIGHT
		if side.rotated(player.camera_yaw).dot(player.move_input) > 0.5:
			side = -side
		_drag(side)
		await _steps(14)
		_check((_at() - turn).dot(side) > 0.48, label + " 同指轉向立即生效")
		await _check_stop(label)
	elif during == During.STEER:
		_check((_at() - landing).dot(-normal.orthogonal()) > 0.48 and not main._gate_charging, label + " 過線時橫向拖曳依新方向走")
		await _check_stop(label)
	else:
		var finish := "途中取消" if during == During.CANCEL else "途中放開"
		_check(player.move_input.is_zero_approx() and _at().distance_to(landing) < 0.02, label + " " + finish + " 後不滑走")
		_drag(Vector2.DOWN)
		await _steps(5)
		_check(player.move_input.is_zero_approx(), label + " 忽略已結束觸點的拖曳")
	return true


func _key(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_W
	event.physical_keycode = KEY_W
	event.pressed = pressed
	Input.parse_input_event(event)


func _walk_back() -> void:
	player.accept_keyboard = true
	main._place_player(main.world.def.interactions.go_dungeon)
	await _steps(4)
	_key(true)
	for i in 120:
		await physics_frame
		if main._gate_charging or main.world.def.id == "dungeon":
			break
	await Routes.wait_for_transition(main)
	var landing := _at()
	await _steps(15)
	_check(main.world.def.id == "dungeon" and _at().y > landing.y + 0.85, "鍵盤 W 持續按住穿過礦坑北門，沿地牢窄軌向南")
	_key(false)
	await _steps(10)
	var stopped := _at()
	await _steps(6)
	_check(_at().distance_to(stopped) < 0.002, "放開 W 在地牢停穩")
	_key(true)
	await _steps(12)
	_check((_at() - stopped).rotated(player.camera_yaw).y < -0.4, "再次按 W 恢復螢幕原方向")
	_key(false)
	await _steps(10)


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	player = main.player
	player.accept_keyboard = false
	await _steps(4)
	if await _cross("market") and await _cross("village", During.RELEASE):
		await _cross("market", During.CANCEL)
	# 雪原向北的洞門接前庭西側，去程保持手指不動，回程跨線時改向。
	main.switch_scene("snow")
	if await _cross("cavern_entry"):
		await _cross("snow", During.STEER)
	main.switch_scene("dungeon")
	if await _cross("lava_mine"):
		var start := _at()
		_touch(true)
		_drag(Vector2.UP)
		await _steps(12)
		_check(_at().y < start.y - 0.4, "兩邊皆朝北的洞門，放開再推北不再自動轉向")
		await _check_stop("重新推動")
		await _walk_back()
	print("route continuity: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
