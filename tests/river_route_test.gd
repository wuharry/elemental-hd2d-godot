extends SceneTree
## 每半公尺用主角碰撞形狀掃描所有區域。鎖住與開通後的捷徑都須走得到。

## 店屋、井、職業據點、符文門和機關保留互動，其他 go_ 連接應實走換區。
const MANUAL_LINKS := [
	["village", "tavern"], ["village", "tailor"], ["village", "bakery"], ["village", "apothecary"],
	["dye_quay", "dyeworks"], ["plaza", "clocktower"],
	["tavern", "inn_west"], ["tavern", "inn_middle"], ["tavern", "inn_east"],
	["village", "sewer"], ["forest", "workshop"], ["sewer", "shadow_court"], ["lava_mine", "ash_foundry"],
]

## 陳設調整後仍要能沿地面從門內走到工作區。吧檯後的走道不可隔著櫃台判定可達。
const SHOP_AISLES := {
	"tavern": {"爐前": Vector2(-4, -0.45), "酒架與吧檯之間": Vector2(3.04, -3.64), "樓梯下端": Vector2(6.05, 0.12)},
	"inn_west": {"爐前": Vector2(0, 0.1), "盥洗": Vector2(-1.45, 1.25), "床側": Vector2(2, -1.36)},
	"inn_middle": {"爐前": Vector2(0, 0.1), "盥洗": Vector2(-1.45, 1.25), "西床": Vector2(-1.82, -1.36), "東床": Vector2(1.82, -1.36)},
	"inn_east": {"爐前": Vector2(2, 0.1), "盥洗": Vector2(-1.45, 1.25), "床側": Vector2(-0.66, -1.36)},
	"bakery": {"窯前": Vector2(-2.72, -1.52), "備料桌": Vector2(-4.14, 0.22), "販售櫃台": Vector2(4.14, -0.58)},
	"tailor": {"織機": Vector2(-2.57, -1.9), "裁剪桌": Vector2(-4.77, 0.38), "試衣鏡": Vector2(2.35, -2.61)},
	"apothecary": {"藥鍋": Vector2(0, -0.7), "研磨桌": Vector2(-2.67, 0.86), "蒸餾器": Vector2(4.29, 0.61)},
	"dyeworks": {"染缸": Vector2(0, -0.72), "調色桌": Vector2(2.31, -0.26)},
	"clocktower": {"星象儀": Vector2(0, 0.28), "望遠鏡": Vector2(4.15, 1.83), "星圖桌": Vector2(-4.75, 0.38)},
}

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
	if def.id == "tavern":
		await _walk_gallery(def, player)
	player.free()
	world.free()


func _check_routes(def: SceneDef, player: Player) -> void:
	var pending := {}
	var aisles: Dictionary = SHOP_AISLES.get(def.id, {})
	pending.merge(aisles)
	for action: String in def.interactions:
		if action.begins_with("go_") or action.begins_with("unlock_") or action.begins_with("warp_") \
				or action.begins_with("attune_") or action.begins_with("inspect_") \
				or action in ["to_altar", "to_village", "mage_workshop", "shadow_court", "rest_hearth", "wardrobe"]:
			# 上層入口由已掃到的梯腳沿著實體階梯走到，避免吧檯後的採樣點隔樓板通過。
			if not def.landing_heights.has(action):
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
			if aisles.has(key) and player.test_move(pose, Vector3(offset.x, 0, offset.y)):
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


func _walk_gallery(def: SceneDef, player: Player) -> void:
	var foot: Vector2 = SHOP_AISLES.tavern["樓梯下端"]
	player.position = Vector3(foot.x, 0, foot.y)
	player.set_physics_process(true)
	await physics_frame
	for name: String in ["go_inn_east", "go_inn_middle", "go_inn_west"]:
		var door: Vector2 = def.interactions[name]
		var goal := Vector3(door.x, def.landing_heights[name], door.y)
		for frame in 125:
			var diff := goal - player.position
			if diff.length() < 0.1:
				break
			player.move_input = Vector2(diff.x, diff.z).normalized()
			await physics_frame
		if player.position.distance_to(goal) >= 0.1 or not player.is_on_floor():
			printerr("FAIL: tavern stair → ", name, " at ", player.position)
			failures += 1
			return
