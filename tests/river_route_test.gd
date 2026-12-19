extends SceneTree
## 每半公尺用主角碰撞形狀掃描所有區域。鎖住與開通後的捷徑都須走得到。

## 井、職業據點、符文門和機關保留互動，其他 go_ 連接應實走換區。
const MANUAL_LINKS := [
	["village", "sewer"], ["forest", "workshop"], ["sewer", "shadow_court"], ["lava_mine", "ash_foundry"],
]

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
		var target := action.trim_prefix("go_")
		var walk := action.begins_with("go_") and target != def.shortcut_target
		for pair: Array in MANUAL_LINKS:
			if def.id in pair and target in pair:
				walk = false
		if def.is_walk_exit(action) != walk:
			printerr("FAIL: %s %s expected walk=%s" % [def.id, action, walk])
			failures += 1
		if walk:
			# 除了原來的門內站位，主角膠囊還要能真正穿過分界。
			var edge := def.exit_point(action)
			var outward := def.exit_normal(action)
			var gate: Vector2 = def.interactions[action]
			if not outward.is_normalized() or (edge - gate).dot(outward) <= 0.0:
				printerr("FAIL: %s %s invalid exit %s → %s" % [def.id, action, gate, edge])
				failures += 1
			pending["edge:" + action] = edge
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
		var pose := Transform3D(Basis.IDENTITY, Vector3(p.x, 0.01, p.y))
		for key: String in pending.keys():
			var offset: Vector2 = pending[key] - p
			if offset.length_squared() >= 1.2 * 1.2:
				continue
			if key.begins_with("edge:"):
				var outward := def.exit_normal(key.trim_prefix("edge:"))
				if offset.dot(outward) <= 0:
					continue
				var through := offset + outward * 0.02
				if player.test_move(pose, Vector3(through.x, 0, through.y)):
					continue
			pending.erase(key)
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
