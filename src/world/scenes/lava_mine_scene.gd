extends SceneDef
## 深淵熔岩礦坑：地下城更深處的廢棄礦坑。一道南北向的裂谷把大廳切成東西兩半，谷底 5.5 公尺下是熔岩，
## 由下往上打出橘紅色的光；木橋與礦軌橋跨過裂谷，北壁正中是封死的黑曜紅符文門。
## 室內場景：沒有外圍地面，鏡頭那一側不蓋牆。
## 玩法上預留的互動：狹橋（擊退墜落）、鐵軌與礦車（導電／磁力）、熔岩（遇水凝固）。

const HALL := Vector2(21.0, 13.0)
const CHASM_HALF := 3.1
const CHASM_FLOOR := -5.5
const DOOR := Vector2(-15.0, -11.4)
const GATE_X := -4.0
const MOSS := [{"c": Vector2(-17.0, 4.0), "r": 2.2}, {"c": Vector2(17.5, 10.5), "r": 2.0}]


func _init() -> void:
	id = "lava_mine"
	title = "深淵熔岩礦坑"
	player_start = Vector3(-1.5, 0.0, 0.6)
	play_half = Vector2(20.0, 12.0)
	interactions = {"go_dungeon": DOOR}
	paths = [
		{"pts": [Vector2(-15, -13), Vector2(-15, -6), Vector2(-6, -1.6), Vector2(4, -1.0), Vector2(21, -1.0)], "width": 2.4},
		{"pts": [Vector2(GATE_X, -1.6), Vector2(GATE_X, -13)], "width": 2.8},
		{"pts": [Vector2(-21, 7), Vector2(21, 7)], "width": 1.8},
		{"pts": [Vector2(15.5, -13), Vector2(15.5, 13)], "width": 1.8},
	]
	dirt_spots = MOSS
	bridges = [Rect2(4.4, -2.3, 8.2, 2.6), Rect2(4.4, 5.8, 8.2, 2.4)]
	ground = {
		"base": "flagstone", "base_tint": Color("#9a929c"),
		"dirt": "dirt", "dirt_tint": Color("#8a7468"),
		"path": "cobble", "path_tint": Color("#a89c98"),
		"side": "stone_wall", "side_tint": Color("#6a5c60"),
		"path_roughness": 0.85, "base_roughness": 0.85,
	}
	grass_count = 900
	flower_count = 0
	grass_tints = [Color("#6f8a6a"), Color("#8a9a78"), Color("#a09a70")]
	outer_ground = false
	backdrop = {"kind": "walls", "wall": "stone_wall", "wall_tint": Color("#77707c"), "trim_tint": Color("#5a5460"), "height": 9.0, "skylight": Rect2(-17.0, -9.0, 4.0, 4.0)}
	ambient = {"dust": true, "fireflies": false, "clouds": false, "birds": 4, "bird_height": Vector2(4.5, 7.0), "bird_tint": Color("#2a2430"), "bird_orbit": 0.55, "snow": false}


## 裂谷中心線：南北走向（鏡頭順著谷看得到谷底），東西略微擺動。
func _chasm_x(z: float) -> float:
	return 8.5 + 0.8 * sin(z * 0.2)


func is_void(p: Vector2) -> bool:
	if absf(p.x) > HALL.x or absf(p.y) > HALL.y:
		return true
	return absf(p.x - _chasm_x(p.y)) < CHASM_HALF


func _in_moss(p: Vector2) -> bool:
	for m in MOSS:
		if p.distance_to(m["c"]) < m["r"]:
			return true
	return false


func can_grow(p: Vector2) -> bool:
	return _in_moss(p) and not near_void(p, 0.3) and path_at(p) < 0.2


func grow_density(_p: Vector2) -> float:
	return 1.0


func populate(w: GameWorld) -> void:
	_chasm(w)
	# --- 木橋與礦軌橋，橋頭各一座掛油燈的木支架 ---
	w.place(SetPieces.plank_bridge(8.2, 2.6), Vector2(8.5, -1.0))
	w.place(SetPieces.timber_support(3.4, 3.2, true), Vector2(4.2, -1.0), 90.0)
	w.place(SetPieces.timber_support(3.4, 3.2, true), Vector2(12.8, -1.0), 90.0)
	w.place(SetPieces.plank_bridge(8.2, 2.4), Vector2(8.5, 7.0))
	w.place(SetPieces.mine_rail(41.0), Vector2(0.0, 7.0), 0.0, 0.09)
	w.place(SetPieces.mine_cart(1, true), Vector2(7.6, 7.0), 0.0, 0.1)
	w.place(SetPieces.timber_support(3.2, 3.2, true), Vector2(4.2, 7.0), 90.0)
	w.place(SetPieces.timber_support(3.2, 3.2), Vector2(12.8, 7.0), 90.0)
	# --- 東岸：南北向礦軌、礦車、齒輪與補給 ---
	w.place(SetPieces.mine_rail(25.0), Vector2(15.5, 0.0), 90.0)
	w.place(SetPieces.mine_cart(2, false), Vector2(15.5, -6.5), 90.0)
	w.place(SetPieces.mine_cart(3, true), Vector2(15.5, 2.6), 90.0)
	w.place(SetPieces.timber_support(3.0, 3.0, true), Vector2(15.5, -11.8))
	w.place(SetPieces.timber_support(3.0, 3.0), Vector2(15.5, 11.6))
	var bronze := Color("#b8863c")
	w.place(SetPieces.gear(2.0, 0.3, bronze, 0.22), Vector2(18.2, 10.0), 0.0, 0.16)
	Build.collider(w, Vector3(3.8, 2.0, 3.8), Vector3(18.2, 1.0, 10.0))
	w.place(PropBuilder.crate(0.8), Vector2(18.4, -4.0), 12.0)
	w.place(PropBuilder.crate(0.6), Vector2(19.0, -3.1), 40.0)
	w.place(PropBuilder.barrel(), Vector2(18.6, -9.6))
	w.place(PropBuilder.log_pile(), Vector2(18.6, 4.4), 84.0)
	w.place(SetPieces.brazier(), Vector2(13.4, -4.6))
	# --- 西岸：符文門、地下城來的門、石柱與火光 ---
	w.place(SetPieces.rune_gate(), Vector2(GATE_X, -HALL.y))
	w.place(SetPieces.brazier(), Vector2(GATE_X - 3.8, -9.6))
	w.place(SetPieces.brazier(), Vector2(GATE_X + 3.8, -9.6))
	w.place(SetPieces.candles(801), Vector2(GATE_X - 1.9, -10.6))
	w.place(SetPieces.candles(802), Vector2(GATE_X + 1.9, -10.6))
	w.place(SetPieces.portcullis_gate(2.6, 3.0), Vector2(DOOR.x, -HALL.y))
	w.place(SetPieces.timber_support(4.2, 3.9), Vector2(DOOR.x, -11.6))
	for x in [-19.0, -10.2, 2.4, 13.0, 18.5]:
		w.place(SetPieces.wall_torch(), Vector2(x, -HALL.y), 0.0, 3.2)
	var wall_gear := w.place(SetPieces.gear(2.0, 0.3, bronze, 0.3), Vector2(-10.5, -HALL.y + 0.25), 0.0, 6.2)
	wall_gear.rotation_degrees.x = 90.0
	var wall_gear_b := w.place(SetPieces.gear(1.2, 0.3, Color("#8a909c"), -0.5), Vector2(-7.7, -HALL.y + 0.25), 0.0, 5.0)
	wall_gear_b.rotation_degrees.x = 90.0
	w.place(SetPieces.brazier(), Vector2(-9.0, 3.2))
	w.place(SetPieces.mine_cart(4, false), Vector2(-6.0, 7.0), 0.0, 0.1)
	w.place(SetPieces.broken_pillar(31), Vector2(-18.0, -1.5), 60.0)
	w.place(SetPieces.broken_pillar(32), Vector2(1.5, 3.4), 200.0)
	w.place(SetPieces.timber_support(3.2, 3.4), Vector2(-11.0, 12.4))
	w.place(SetPieces.timber_support(3.2, 3.4), Vector2(-1.0, 12.6))
	w.place(PropBuilder.crate(0.8), Vector2(-13.0, 9.6), 12.0)
	w.place(PropBuilder.crate(0.6), Vector2(-12.2, 10.4), 40.0)
	w.place(PropBuilder.barrel(), Vector2(-14.2, 10.0))
	w.place(PropBuilder.barrel(), Vector2(1.6, -4.4))
	w.place(PropBuilder.crate(0.7), Vector2(-9.6, -5.0), 30.0)
	w.place(SetPieces.crystals(95, Color("#b48cff"), 1.0), Vector2(-19.0, 10.6))
	w.place(SetPieces.crystals(96, Color("#b48cff"), 0.9), Vector2(19.0, -11.0))
	for c in [Vector3(-6.0, 4.5, -6.0), Vector3(2.0, 5.5, -5.5), Vector3(-12.0, 4.0, 3.5), Vector3(8.5, 3.0, 2.8), Vector3(8.2, 3.6, -7.5), Vector3(17.0, 5.0, 6.4)]:
		w.place(SetPieces.chain(c.y), Vector2(c.x, c.z), w.rng.randf() * 90.0, 10.0)
	for m in MOSS:
		w.place(SetPieces.mushrooms(int(m["c"].x * 3.0) + 240, true), m["c"] + Vector2(0.6, -0.4))
	var placed := 0
	var tries := 0
	while placed < 20 and tries < 900:
		tries += 1
		var p := Vector2(w.rng.randf_range(-19, 19), w.rng.randf_range(-11, 11.5))
		if near_void(p, 1.0) or path_at(p) > 0.1:
			continue
		w.place(PropBuilder.rock(w.rng.randi(), w.rng.randf_range(0.5, 1.1)), p, w.rng.randf() * 360.0)
		placed += 1
	w.add_child(AmbientLife.drips(Vector3(-8.0, 8.0, 0.0), Vector3(10.0, 0.2, 10.0)))


## 裂谷：谷底熔岩、由下往上的暖紅光、火星，以及兩側岩壁錯落的岩架。
func _chasm(w: GameWorld) -> void:
	w.place(SetPieces.lava_floor(Vector2(30.0, 9.6), 1), Vector2(8.5, 0.0), 90.0, CHASM_FLOOR)
	for z in [-10.0, -4.0, 2.5, 9.0]:
		w.place(SetPieces.lava_light(), Vector2(_chasm_x(z), z), 0.0, -3.4)
		w.fires.append(Vector3(_chasm_x(z + 2.0), CHASM_FLOOR + 0.1, z + 2.0))
	var rock := Mats.tri("stone_wall", Color("#7a6c70"), 0.95, 1.5)
	var rock_dark := Mats.tri("stone_wall", Color("#544a50"), 0.95, 1.5)
	for zi in range(-13, 13):
		var z := zi + 0.5
		var cx := _chasm_x(z)
		for side: int in [-1, 1]:
			var face := cx + side * CHASM_HALF
			var depth := w.rng.randf_range(0.6, 1.4)
			for tier in 3:
				if w.rng.randf() < 0.3:
					depth += w.rng.randf_range(1.2, 1.9)
					continue
				var out := snappedf(w.rng.randf_range(0.375, 1.0), 0.125)
				Build.box(w, Vector3(out, 0.5, 1.0), Vector3(face - side * out * 0.5, -depth - 0.25, z), rock if tier == 0 else rock_dark)
				depth += w.rng.randf_range(1.2, 1.9)
