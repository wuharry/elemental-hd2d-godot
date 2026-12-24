extends SceneDef
## 稜光晶窟：寒崖北壁紫晶裂隙的另一面，把雪山主線接到染坊環線。
## 西口回寒崖前庭，東口沿根鬚走到垂燈根窟南壁；北側晶龕是整座洞最大的一簇紫晶。

const WEST := Vector2(-18.6, -1.0)
const EAST := Vector2(18.6, 3.0)
const SHRINE := Vector2(-6.0, -7.8)
const ALCOVE := Vector2(7.5, -9.6)
const POOL := Rect2(-3.5, 2.5, 9, 5)


func _init() -> void:
	id = "prism_vault"
	title = "稜光晶窟"
	play_half = Vector2(20, 13)
	world_size = 56
	outer_ground = false
	player_start = Vector3(-12.5, 0, -0.4)
	interactions["go_cavern_entry"] = WEST
	interactions["go_root_hollow"] = EAST
	entry_directions["go_cavern_entry"] = Vector2.RIGHT
	entry_directions["go_root_hollow"] = Vector2.LEFT
	env_props = [
		{"kind": "frost_crystal", "pos": Vector2(-2.0, -3.2)},
		{"kind": "puddle", "pos": Vector2(11.5, 6.0), "radius": 1.3, "spawn_mesh": true},
		{"kind": "brazier", "pos": Vector2(-14.5, 2.4), "lit": false},
	]
	encounters = [
		{"kind": "frost_sentinel", "pos": Vector2(1.5, -3.8), "level": 9, "facing": Vector2.LEFT},
		{"kind": "mire_slime", "pos": Vector2(12.0, 5.6), "level": 9, "facing": Vector2.LEFT},
		{"kind": "stone_golem", "pos": Vector2(9.5, -5.6), "level": 10, "facing": Vector2.DOWN},
	]
	paths = [
		{"pts": [WEST + Vector2(-4, 0), WEST, Vector2(-10, -0.6), Vector2(-3, -1.2), Vector2(6, -1.0), Vector2(12, 2.6), EAST, EAST + Vector2(4, 0)], "width": 2.8},
		{"pts": [Vector2(-3, -1.2), Vector2(4, -5.5), ALCOVE], "width": 2.0},
		{"pts": [Vector2(-10, -0.6), SHRINE + Vector2(0, 1)], "width": 1.9},
		{"pts": [Vector2(-10, -0.6), Vector2(-8, 9.5), Vector2(10, 10), Vector2(12, 2.6)], "width": 1.8},
	]
	dirt_spots = [{"c": Vector2(-14, 8), "r": 3.0}, {"c": Vector2(15, -8), "r": 2.8}, {"c": Vector2(-14, -8), "r": 2.4}]
	ground = {
		"base": "flagstone", "base_tint": Color("#8a84a8"), "base_roughness": 0.42,
		"dirt": "dirt", "dirt_tint": Color("#5b6f8a"),
		"path": "cobble", "path_tint": Color("#bdb4cf"), "path_roughness": 0.4,
		"side": "stone_wall", "side_tint": Color("#4d4766"),
	}
	grass_count = 1400
	flower_count = 0
	grass_tints = [Color("#5f8a96"), Color("#7aa8b0"), Color("#9c8ac8")]
	backdrop = {"kind": "walls", "wall": "stone_wall", "wall_tint": Color("#5e5680"), "trim_tint": Color("#4a4466"),
		"height": 9.5, "east_height": 1.4, "skylight": Rect2(-8, -6, 6, 5)}
	ambient = {"dust": true, "fireflies": true, "birds": 3, "bird_height": Vector2(4.5, 7.0), "bird_tint": Color("#28243a"), "bird_orbit": 0.6}


func is_void(p: Vector2) -> bool:
	return super.is_void(p) or absf(p.x) > 21 or absf(p.y) > 14 or POOL.has_point(p)


func can_grow(p: Vector2) -> bool:
	return dirt_at(p) > 0.4 and path_at(p) < 0.1 and not near_void(p, 0.5)


func populate(w: GameWorld) -> void:
	w.add_child(SetPieces.water_fill(POOL, -0.34, Vector2(0.1, 0), Color("#1a1840"), Color("#4a5aa8")))
	# 西口：寒崖裂隙的背面，同一種紫晶。
	w.place(SetPieces.fissure(4.2), WEST + Vector2(-1.1, 0), 90)
	w.place(SetPieces.crystals(401, Color("#b48cff"), 1.3), WEST + Vector2(1.6, -2.4))
	w.place(SetPieces.crystals(402, Color("#c8a0ff"), 1.0), WEST + Vector2(1.4, 2.2))
	# 東口：根窟那一頭的花門與藍晶。
	w.place(SetPieces.root_door(true), EAST + Vector2(1.05, 0), -90)
	w.place(SetPieces.crystals(403, Color("#59daed"), 1.1), EAST + Vector2(-2.0, -2.6))
	w.place(SetPieces.lantern_root(-1, 0.9, 404), Vector2(16.0, 9.5))
	# 晶簇林：大小交錯，冷光為主，三盞暖火點出路線。
	var spots := [
		[Vector2(-15, -9), 1.6, "#b48cff"], [Vector2(-9, -10), 1.2, "#86c8ff"], [Vector2(-1, -10.5), 1.8, "#c8a0ff"],
		[Vector2(14, -10), 1.5, "#86c8ff"], [Vector2(17.5, -4), 1.1, "#b48cff"], [Vector2(-17, 7), 1.4, "#59daed"],
		[Vector2(-4, 11), 1.2, "#b48cff"], [Vector2(6, 11.5), 1.0, "#86c8ff"], [Vector2(-1.5, 2.0), 0.9, "#c8a0ff"],
		[Vector2(6.5, 2.0), 0.8, "#59daed"],
	]
	for i in spots.size():
		w.place(SetPieces.crystals(410 + i, Color(spots[i][2]), spots[i][1]), spots[i][0])
	w.place(SetPieces.brazier(), Vector2(-11.0, 2.4))
	w.place(SetPieces.brazier(), ALCOVE + Vector2(-3.0, 2.2))
	w.place(SetPieces.crystals(460, Color("#b987ff"), 2.1), ALCOVE + Vector2(0, -1.2))
	w.place(SetPieces.broken_pillar(461), SHRINE, 20)
	w.place(SetPieces.brazier(), Vector2(13.0, -1.5))
	w.place(SetPieces.candles(420), SHRINE + Vector2(-2.6, 1.0))
	w.place(PropBuilder.campfire(), Vector2(-14.0, -3.5))
	w.place(PropBuilder.lamp_post(true), Vector2(-9.0, 1.6), 150)
	w.place(SetPieces.tent(Color("#5e6a88")), Vector2(-15.5, -6.2), 170)
	w.place(PropBuilder.crate(0.7), Vector2(-12.0, -5.0), 18)
	w.place(PropBuilder.barrel(), Vector2(-11.2, -5.6))
	for x: float in [-6.0, 2.5, 13.0]:
		w.place(SetPieces.broken_pillar(int(x) + 430), Vector2(x, 8.5), x * 11)
	w.place(SetPieces.pillar(7.0), Vector2(-3.5, -12.0))
	w.place(SetPieces.pillar(7.0), Vector2(11.5, -12.0))
	for c: Vector3 in [Vector3(-8, 5.2, 4), Vector3(3, 5.6, -2), Vector3(10, 4.8, 6.5), Vector3(16, 5.0, -2)]:
		w.place(SetPieces.chain(c.y), Vector2(c.x, c.z), c.x * 7, 9.8)
	for i in 6:
		w.place(SetPieces.mushrooms(440 + i, true), Vector2(-16.0 + i * 6.4, 12.2 - (i % 2) * 1.4))
	w.place(SetPieces.wall_moss(450, 4.0), Vector2(-12, -13))
	w.place(SetPieces.wall_moss(451, 3.2), Vector2(2, -13))
	w.place(SetPieces.puddle(Vector2(2.0, 1.1)), Vector2(11.5, 6.0), 10)
	w.add_child(AmbientLife.drips(Vector3(1, 8.5, 0), Vector3(16, 0.2, 10)))
	w.add_child(AmbientLife.splash(Vector3(1.0, -0.3, 4.6), 0.8))
