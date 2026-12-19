extends SceneTree
## godot --path . --script res://tools/benchmark_travel.gd -- --dev
## 實時測量走近出口、換區與恢復操作的 process_frame 間隔。非 GPU FPS，勿加 --fixed-fps。
## 可設 TRAVEL_MAX_MS 讓超過門檻的單幀回傳非零。--headless 可另測 CPU 路徑。

var main: Node
var failed := false


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.player.accept_keyboard = false
	for i in 90:
		await process_frame
	# 直接站在傳送門前，刻意不給整段路的預載時間。接著實走石板路及橋，各走一趟來回。
	await _cross("to_altar", "forest", Vector2(-36, 2.2))
	await _cross("to_village", "village", Vector2(2.1, -9.8))
	await _cross("go_market", "market", Vector2(21.5, 0.6))
	await _cross("go_village", "village", Vector2(-9, 0))
	await _cross("go_plaza", "plaza", Vector2(4.5, 12))
	await _cross("go_village", "village", Vector2(-10, -10))
	print("travel: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)


func _cross(action: String, target: String, start: Vector2) -> void:
	var def: SceneDef = main.world.def
	if not def.interactions.has(action):
		printerr("FAIL: %s 缺少 %s" % [def.id, action])
		failed = true
		return
	var walk := def.is_walk_exit(action)
	main._place_player(start)
	for i in 30:
		await process_frame
	var before := Time.get_ticks_usec()
	var last := before
	var peak := 0
	var approach_peak := 0
	var trigger := 0 if walk else before
	var arrival := 0
	var control := 0
	var settled := 0
	if not walk:
		main.interact()
	while last - before < 15000000 and settled < 15:
		if walk and not trigger:
			var at := Vector2(main.player.position.x, main.player.position.z)
			main.player.move_input = at.direction_to(def.exit_point(action)).rotated(main.player.camera_yaw)
		await process_frame
		var now := Time.get_ticks_usec()
		if not trigger and main._gate_charging:
			trigger = last
			main.player.move_input = Vector2.ZERO
		if trigger:
			peak = maxi(peak, now - last)
		else:
			approach_peak = maxi(approach_peak, now - last)
		if main.world.def.id == target:
			if not arrival:
				arrival = now
			if not main._gate_charging:
				if not control:
					control = now
				settled += 1
		last = now
	main.player.move_input = Vector2.ZERO
	if settled < 15 or not trigger:
		printerr("FAIL: %s → %s，實際 %s %s" % [def.id, target, main.world.def.id, main.player.position])
		failed = true
		return
	print("%s → %s | approach peak %.1f ms | arrival %.1f ms | control %.1f ms | transition peak %.1f ms" % [
		def.id, target, approach_peak / 1000.0, (arrival - trigger) / 1000.0, (control - trigger) / 1000.0, peak / 1000.0])
	var limit := OS.get_environment("TRAVEL_MAX_MS").to_float()
	if limit > 0 and maxi(peak, approach_peak) > limit * 1000:
		failed = true
		printerr("FAIL: frame > %.1f ms" % limit)
