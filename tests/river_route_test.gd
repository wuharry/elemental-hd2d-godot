extends SceneTree
## 每半公尺用主角碰撞形狀掃描可達範圍。過圖測試另在 adventure_route_test。
var failures := 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	for id in ["village", "market", "plaza", "falls", "forest"]:
		var def := Scenes.make(id)
		var world := GameWorld.new(def)
		root.add_child(world)
		var player := Player.new()
		player.position = def.player_start
		root.add_child(player)
		player.set_physics_process(false)
		await physics_frame
		await physics_frame
		_check_routes(def, player)
		player.free()
		world.free()
	print("river routes: %d failures" % failures)
	quit(1 if failures else 0)


func _check_routes(def: SceneDef, player: Player) -> void:
	var pending := {}
	for action: String in def.interactions:
		if action.begins_with("go_") or action == "to_altar":
			pending[action] = def.interactions[action]
	var start := Vector2(def.player_start.x, def.player_start.z)
	var seen := {Vector2i.ZERO: true}
	var todo: Array[Vector2i] = [Vector2i.ZERO]
	var index := 0
	while index < todo.size():
		var cell := todo[index]
		index += 1
		var p := start + Vector2(cell) * 0.5
		if absf(p.x) > def.play_half.x or absf(p.y) > def.play_half.y:
			printerr("FAIL: %s leaked at %s" % [def.id, p])
			failures += 1
			return
		for key in pending.keys():
			if p.distance_to(pending[key]) < 1.2:
				pending.erase(key)
		var pose := Transform3D(Basis.IDENTITY, Vector3(p.x, 0.01, p.y))
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT]:
			var next := cell + d
			if seen.has(next) or player.test_move(pose, Vector3(d.x, 0, d.y) * 0.5):
				continue
			seen[next] = true
			todo.append(next)
	print("%s: %d reachable samples" % [def.id, todo.size()])
	if not pending.is_empty():
		printerr("FAIL: %s unreachable %s" % [def.id, pending.keys()])
		failures += 1
