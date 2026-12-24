extends SceneDef
## 花根越過一汪天井水。石橋是捷徑，留出池後的小徑與前方的溢洪道。
const LEVEL := -0.32
const WATER := Rect2(-4, -8, 8, 16)
const DRIP_CENTER := Vector2(0, -4.2)


func _init() -> void:
	id = "root_hollow"
	title = "垂燈根窟"
	define_shortcut(WorldRoutes.CRYPT_GRATE, Vector2(-7.5, -11.4), Vector2.DOWN)
	play_half = Vector2(17, 13)
	world_size = 48
	outer_ground = false
	player_start = Vector3(0.86, 0, 0.6)
	interactions = {"go_wind_gorge": Vector2(-15.6, 0), "go_sewer": Vector2(10.5, -11.6), "go_prism_vault": Vector2(-10.5, 11.6)}
	entry_directions["go_sewer"] = Vector2.DOWN
	entry_directions["go_prism_vault"] = Vector2.UP
	bridges = [Rect2(-4, -2, 8, 4)]
	paths = [
		{"pts": [Vector2(-17, 0), Vector2(8, 0), Vector2(10.5, -2), Vector2(10.5, -13)], "width": 3.2},
		{"pts": [Vector2(-7.5, -9.6), Vector2(-7.5, -11.2)], "width": 2.0},
		{"pts": [Vector2(-8, 9.6), Vector2(-10.5, 13)], "width": 1.8},
	]
	for side: int in [-1, 1]:
		paths.append({"pts": [Vector2(-11, 0), Vector2(-8, side * 9.6), Vector2(8, side * 9.6), Vector2(11, 0)], "width": 1.8})
		for z: float in [-6, 6]:
			dirt_spots.append({"c": Vector2(side * 5, z), "r": 4.8})
	ground = {
		"base": "flagstone", "base_tint": Color("#8280a0"), "base_roughness": 0.55,
		"dirt": "dirt", "dirt_tint": Color("#437e83"),
		"path": "cobble", "path_tint": Color("#c1adba"), "path_roughness": 0.46,
		"side": "stone_wall", "side_tint": Color("#564865"),
	}
	grass_count = 1750
	grass_tints = [Color("#428077"), Color("#729d94"), Color("#469593")]
	flower_count = 0
	backdrop = {"kind": "walls", "wall": "stone_wall", "wall_tint": Color("#594e72"),
		"height": 10.0, "east_height": 1.2, "skylight": Rect2(-5.5, -8, 8, 8)}
	ambient = {"dust": true, "fireflies": true}


func is_void(p: Vector2) -> bool:
	return super.is_void(p) or absf(p.x) > 18 or absf(p.y) > 14 or (WATER.has_point(p) and (absf(p.y) < 6 or absf(p.x) < 3))


func can_grow(p: Vector2) -> bool:
	return dirt_at(p) > 0.36 and path_at(p) < 0.1 and not near_void(p, 0.45)


func populate(w: GameWorld) -> void:
	w.add_child(SetPieces.water_fill(WATER, LEVEL, Vector2(0, 0.12), Color("#0a213e"), Color("#218287")))
	w.place(SetPieces.stone_bridge(8.6, 4), Vector2.ZERO)
	w.place(SetPieces.root_door(), Vector2(-16.65, 0), 90)
	w.place(SetPieces.root_door(), Vector2(10.5, -12.48))
	# 西南花門嵌著紫晶，另一側就是稜光晶窟。
	w.place(SetPieces.root_door(true), Vector2(-10.5, 12.48), 180)
	w.place(SetPieces.crystals(46, Color("#b48cff"), 0.9), Vector2(-13.2, 11.0))
	for side: int in [-1, 1]:
		w.place(SetPieces.lantern_root(-side, 1.08 if side < 0 else 0.78, 5 + side), Vector2(side * 5.18, -4.65 + side * 0.88))
		w.place(SetPieces.lantern_root(-side, 0.72, 24 + side), Vector2(side * 6.55, 7.45), 25 * side)
		w.place(SetPieces.lantern_root(side, 1.42, 8 + side), Vector2(side * 3.5, -11.8))
		w.place(SetPieces.lantern_root(-side, 0.88, 18 + side), Vector2(side * 14.8, 11.4))
		w.place(TownPieces.seed_post(2.6), Vector2(side * 9.45, 2.4), -side * 90)
		w.place(TownPieces.seed_post(2.24), Vector2(side * 4.5, -2.23), -side * 90)
		w.place(SetPieces.crystals(17 + side, Color("#59daed"), 1.32), Vector2(side * 4.62, 3.6))
		w.place(SetPieces.crystals(36 + side, Color("#809bff"), 1.72), Vector2(side * 3.75, -7.3))
		w.place(SetPieces.broken_pillar(12 + side), Vector2(side * 13.45, -4.8))
		w.place(SetPieces.broken_pillar(21 + side), Vector2(side * 11.8, 6.3))
		w.place(SetPieces.wall_moss(9 + side, 6), Vector2(side * 6.5, -12.4), 0, 5.8)
		for i in 6:
			var offset := sin(i * 2.55 + side)
			if i != 2 and i != 3:
				w.place(SetPieces.mushrooms(6 + i + side, i % 2 == 0), Vector2(side * (4.85 + 0.53 * offset), -5.4 + 2.27 * i))
			if side < 0 or i not in [2, 3]:
				w.place(SetPieces.mushrooms(19 + i, (i + side) % 3 == 0), Vector2(side * (6.5 + i * 1.7), -4.6 - 1.32 * offset))
			if side > 0 or i not in [3, 4]:
				w.place(PropBuilder.rock(31 + i, 1.6 + 0.6 * cos(i)), Vector2(side * (1.6 + i * 2.75), 12.6))
		var drip := DRIP_CENTER + Vector2(side * 1.8, 0)
		w.add_child(AmbientLife.drips(w.v3(drip, 4), Vector3(0.7, 0.15, 0.5)))
		w.add_child(AmbientLife.splash(w.v3(drip, LEVEL + 0.04), 0.22))
	w.place(SetPieces.ruin_arch(), Vector2(0, -11.85))
	w.place(TownPieces.banner_post(Color("#cc6239"), 3.4), Vector2(-13.6, 2.8))
	w.place(SetPieces.lantern_root(1, 0.88, 37), Vector2(-15.1, -6.6))
	w.place(SetPieces.crystals(26, Color("#5ce1cf"), 0.78), Vector2(-13.5, -2.7))
	w.place(SetPieces.drain_pipes(11.2), Vector2(16.45, -6.4), 90, 0.66)
	w.place(SetPieces.drain_pipes(4.0), Vector2(14.6, -12.46), 0, 1.8)
	w.place(SetPieces.wall_torch(), Vector2(13.3, -12.15), 0, 2.65)
	w.place(TownPieces.lantern_post(), Vector2(12.45, -5.4), -90)
	w.place(SetPieces.puddle(Vector2(3.1, 1.4)), Vector2(11.4, -7.7))
	w.place(SetPieces.gear(1.18, 0.35, Color("#ba8450"), 0.14), Vector2(10.5, -12.45), 0, 5.22).rotation_degrees.x = 90
