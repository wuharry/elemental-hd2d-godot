extends SceneTree
## 每半公尺用主角碰撞形狀掃描所有區域。鎖住與開通後的捷徑都須走得到。
var failures := 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var routes := WorldRoutes.new()
	for key: String in WorldRoutes.LINKS:
		routes.unlock(key, WorldRoutes.LINKS[key][0])
	for id: String in Scenes.LIST:
		var def := Scenes.make(id)
		await _scan(def)
		if not def.shortcut_id.is_empty():
			await _scan(Scenes.make(id, "winter", routes))
	print("river routes: %d failures" % failures)
	quit(1 if failures else 0)


func _scan(def: SceneDef) -> void:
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


func _check_routes(def: SceneDef, player: Player) -> void:
	var pending := {}
	for action: String in def.interactions:
		if action.begins_with("go_") or action.begins_with("unlock_") or action.begins_with("warp_") \
				or action.begins_with("attune_") or action.begins_with("inspect_") \
				or action in ["to_altar", "to_village", "mage_workshop", "shadow_court", "rest_hearth"]:
			pending[action] = def.interactions[action]
	var start := Vector2(def.player_start.x, def.player_start.z)
	for bridge: Rect2 in def.bridges:
		pending[str(bridge)] = bridge.get_center()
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
	print("%s%s: %d reachable samples" % [def.id, " (open)" if def.shortcut_open else "", todo.size()])
	if not pending.is_empty():
		printerr("FAIL: %s unreachable %s" % [def.id, pending.keys()])
		failures += 1
