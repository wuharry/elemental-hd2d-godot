extends SceneDef
## 沉水古墓水脈（62m × 34m，對照 loop3 概念圖）：
## 《黑魂 1》兩大地下系統破壁暗道——西翼承接「垂燈根窟／城鎮水道」的巨型方塊樹根、六瓣暖光垂花與方形銅排水管，
## 並設從內側扳開直通垂燈根窟的水閘古梯（CRYPT_GRATE）；中段為天光斜射的淺水石棺迴廊與第三領域「幽紫根墓界碑」；
## 東翼拾級接通「地下城大廳」西翼石棺墓室。

const HALL := Vector2(32.0, 18.0)
const DUNGEON_GATE := Vector2(28.2, -1.0)
const WATER_LEVEL := -0.32
const WEST_POOL := Rect2(-13.5, -7.5, 5.4, 15.5)
const EAST_POOL := Rect2(7.5, -7.5, 5.0, 15.5)
const MOSS := [
	{"c": Vector2(-23.5, 4.5), "r": 3.4}, {"c": Vector2(-17.5, -5.0), "r": 3.2},
	{"c": Vector2(-2.5, 9.5), "r": 2.8}, {"c": Vector2(16.5, -10.5), "r": 2.6},
	{"c": Vector2(21.0, 9.5), "r": 2.6},
]


func _init() -> void:
	id = "sunken_crypt"
	title = "沉水古墓水脈"
	world_size = 96.0
	play_half = Vector2(31.0, 17.0)
	outer_ground = false
	player_start = Vector3(0.0, 0.0, 1.6)

	define_shortcut(WorldRoutes.CRYPT_GRATE, Vector2(-21.5, -13.2), Vector2.DOWN)
	define_archstone(WorldRoutes.ARCH_CRYPT, Vector2(0.0, -7.2))

	interactions = {
		"go_dungeon": DUNGEON_GATE,
	}
	entry_directions["go_dungeon"] = Vector2.LEFT

	env_props = [
		{"kind": "puddle", "pos": Vector2(-3.2, -1.2), "radius": 1.50, "spawn_mesh": true},
		{"kind": "puddle", "pos": Vector2(15.6, -1.0), "radius": 1.45, "spawn_mesh": true},
		{"kind": "brazier", "pos": Vector2(4.5, 2.2), "lit": false},
		{"kind": "crate", "pos": Vector2(-18.5, 6.2)},
	]
	encounters = [
		{"kind": "mire_slime", "pos": Vector2(-16.2, 4.4), "level": 9, "facing": Vector2.RIGHT,
			"social": "pack", "group_id": "crypt_pool"},
		{"kind": "mire_slime", "pos": Vector2(-15.0, 6.2), "level": 9, "facing": Vector2.UP,
			"social": "pack", "group_id": "crypt_pool"},
		{"kind": "stone_golem", "pos": Vector2(16.8, -5.8), "level": 10, "facing": Vector2.DOWN},
		{"kind": "ember_sentinel", "pos": Vector2(20.4, 5.2), "level": 10, "facing": Vector2.LEFT},
	]

	bridges = [
		Rect2(-14.0, -2.5, 6.4, 3.0),
		Rect2(7.0, -2.5, 6.0, 3.0),
		Rect2(-14.0, -10.8, 6.4, 2.4),
		Rect2(7.0, 8.2, 6.0, 2.4),
	]
	paths = [
		{"pts": [Vector2(-26.5, -1.0), Vector2(-11.0, -1.0), Vector2(0.0, -1.0), Vector2(10.0, -1.0), DUNGEON_GATE, Vector2(31.0, -1.0)], "width": 3.0},
		{"pts": [Vector2(-21.5, -12.3), Vector2(-21.5, -1.0), Vector2(-21.5, 10.5)], "width": 2.4},
		{"pts": [Vector2(-21.5, -9.6), Vector2(-10.8, -9.6), Vector2(-4.0, -9.6), Vector2(0.0, -5.4), Vector2(0.0, -1.0)], "width": 2.2},
		{"pts": [Vector2(0.0, -1.0), Vector2(0.0, 9.4), Vector2(10.0, 9.4), Vector2(21.5, 9.4), Vector2(24.5, -1.0)], "width": 2.2},
	]
	dirt_spots = MOSS
	ground = {
		"base": "flagstone", "base_tint": Color("#8b8aa4"),
		"dirt": "flagstone", "dirt_tint": Color("#53847e"),
		"path": "brick", "path_tint": Color("#b89fa4"),
		"side": "stone_wall", "side_tint": Color("#5c536c"),
		"base_roughness": 0.56, "path_roughness": 0.52,
	}
	grass_count = 3200
	flower_count = 0
	grass_tints = [Color("#48867a"), Color("#72a494"), Color("#56968a")]
	backdrop = {
		"kind": "walls", "wall": "brick", "wall_tint": Color("#7c7288"),
		"trim_tint": Color("#5e5870"), "height": 9.6, "east_height": 1.6,
		"skylight": Rect2(-17.5, -9.5, 11.5, 8.5),
	}
	ambient = {
		"dust": true, "fireflies": true, "clouds": false,
		"birds": 4, "bird_height": Vector2(4.6, 7.2), "bird_tint": Color("#2a2430"), "bird_orbit": 0.65, "snow": false,
	}


func is_void(p: Vector2) -> bool:
	if super.is_void(p) or absf(p.x) > HALL.x or absf(p.y) > HALL.y:
		return true
	return WEST_POOL.has_point(p) or EAST_POOL.has_point(p)


func _in_moss(p: Vector2) -> bool:
	for m in MOSS:
		if p.distance_to(m["c"]) < m["r"]:
			return true
	return false


func can_grow(p: Vector2) -> bool:
	return _in_moss(p) and not near_void(p, 0.4) and path_at(p) < 0.16


func grow_density(_p: Vector2) -> float:
	return 1.0


func populate(w: GameWorld) -> void:
	# 雙沉水墓渠共用單一 -0.32m 鏡像反射平面（與垂燈根窟水位一致）
	var water_node := Node3D.new()
	var pools := [WEST_POOL, EAST_POOL]
	SetPieces.Water.add_surface(water_node, pools, WATER_LEVEL, 0.1,
		SetPieces.water_mat(Vector2(0.0, 0.35), Color("#0b243e"), Color("#237e84")))
	SetPieces.Water.add_reflections(water_node, pools, WATER_LEVEL, true)
	for r: Rect2 in pools:
		var c := r.get_center()
		Build.box(w, Vector3(r.size.x, 0.4, r.size.y), Vector3(c.x, WATER_LEVEL - 1.0, c.y), Mats.tri("flagstone", Color("#344452")))
	w.add_child(water_node)

	w.place(SetPieces.stone_bridge(6.2, 3.0), Vector2(-10.8, -1.0))
	w.place(SetPieces.stone_bridge(5.8, 3.0), Vector2(10.0, -1.0))
	w.place(SetPieces.stone_bridge(6.2, 2.4), Vector2(-10.8, -9.6))
	w.place(SetPieces.stone_bridge(5.8, 2.4), Vector2(10.0, 9.4))

	# --- 西翼（x = -31 .. -13）：巨型方塊樹根、六瓣暖金垂花燈、城鎮方形銅排水管與通往垂燈根窟的水閘捷徑（對照 loop3 左景） ---
	w.place(SetPieces.lantern_root(1, 1.22, 31), Vector2(-17.8, -4.8))
	w.place(SetPieces.lantern_root(1, 0.96, 32), Vector2(-25.6, 7.6), 20.0)
	w.place(SetPieces.lantern_root(-1, 0.88, 33), Vector2(-14.6, 11.4), -15.0)
	w.place(SetPieces.culvert(), Vector2(-11.2, -16.8))
	w.place(SetPieces.drain_pipes(11.5), Vector2(-30.8, -3.5), 90.0, 2.6)
	w.place(SetPieces.drain_pipes(9.2), Vector2(-26.5, -17.2), 0.0, 3.4)
	w.add_child(AmbientLife.splash(Vector3(-12.2, WATER_LEVEL + 0.05, -7.0), 1.4))
	w.add_child(AmbientLife.drips(Vector3(-15.0, 5.4, -3.5), Vector3(4.5, 0.2, 3.5)))
	w.place(SetPieces.crystals(601, Color("#5ee0f2"), 1.28), Vector2(-16.2, -8.4))
	w.place(SetPieces.crystals(602, Color("#9284ff"), 1.15), Vector2(-26.8, -6.2))
	for i in 7:
		w.place(SetPieces.mushrooms(620 + i, true), Vector2(-27.5 + i * 2.1, 12.2 - (i % 2) * 1.4))

	# --- 中島（x = -8 .. +7）：第三領域「幽紫根墓界碑」、石棺群、斜傾斷柱與暖火盆水波反光（對照 loop3 中景） ---
	w.place(SetPieces.archstone(WorldRoutes.ARCH_CRYPT, archstones_open.get(WorldRoutes.ARCH_CRYPT, false)), archstones[WorldRoutes.ARCH_CRYPT])
	w.place(SetPieces.brazier(), Vector2(-4.4, -3.6))
	w.place(SetPieces.brazier(), Vector2(-4.2, 4.4))
	w.place(SetPieces.brazier(), Vector2(4.4, -4.2))
	w.place(SetPieces.sarcophagus(0.16), Vector2(-4.8, -7.2), 0.0)
	w.place(SetPieces.sarcophagus(-0.14), Vector2(4.8, 6.2), 0.0)
	w.place(SetPieces.sarcophagus(0.12), Vector2(-3.6, 12.6), 90.0)
	w.place(SetPieces.broken_pillar(611), Vector2(-5.4, 1.4), 35.0)
	w.place(SetPieces.broken_pillar(612), Vector2(4.6, -9.8), 150.0)
	for pd in [[Vector2(-1.6, 2.8), Vector2(1.8, 1.05)], [Vector2(2.4, -3.2), Vector2(1.6, 0.95)], [Vector2(18.5, 1.8), Vector2(1.7, 1.0)]]:
		w.place(SetPieces.puddle(pd[1]), pd[0], w.rng.randf() * 30.0)

	# --- 東翼（x = +13 .. +31）：地下聖堂磚石階梯、赤紅掛旗與通往地下城西翼墓室的鐵柵門（對照 loop3 右景） ---
	w.place(SetPieces.temple_facade(10.6, 6.8), Vector2(HALL.x, -1.0), -90.0)
	w.place(SetPieces.portcullis_gate(3.0, 3.3, true), Vector2(play_half.x - 0.1, DUNGEON_GATE.y), -90.0)
	w.place(SetPieces.decorative_stairs(3.8, 5, false), Vector2(26.5, -7.2), -90.0)
	w.place(SetPieces.decorative_stairs(3.8, 5, false), Vector2(26.5, 5.4), -90.0)
	w.place(SetPieces.brazier(), Vector2(26.4, -4.2))
	w.place(SetPieces.brazier(), Vector2(26.4, 2.2))
	w.place(SetPieces.sarcophagus(-0.15), Vector2(21.5, -10.8), 90.0)
	w.place(SetPieces.sarcophagus(0.14), Vector2(16.2, 13.4), 90.0)
	for x_p: float in [-5.5, 4.8, 15.5, 25.0]:
		w.place(SetPieces.pillar(7.2), Vector2(x_p, -15.2))
	for x_t: float in [-14.0, -3.5, 6.0, 18.5, 27.5]:
		w.place(SetPieces.wall_torch(), Vector2(x_t, -HALL.y), 0.0, 3.2)
	w.place(SetPieces.banner(Color("#8e2838"), 3.2), Vector2(12.5, -HALL.y), 0.0, 7.2)
	w.place(SetPieces.banner(Color("#8e2838"), 3.2), Vector2(21.5, -HALL.y), 0.0, 7.2)
	w.place(SetPieces.wall_moss(631, 4.2), Vector2(-8.0, -HALL.y), 0.0, 4.2)
	w.place(SetPieces.wall_moss(632, 3.8), Vector2(16.0, -HALL.y), 0.0, 4.0)
	for c in [Vector3(-19.5, 4.6, 11.5), Vector3(-6.2, 5.0, -6.5), Vector3(14.5, 4.8, 11.8), Vector3(23.5, 5.2, -5.5)]:
		w.place(SetPieces.chain(c.y), Vector2(c.x, c.z), 20.0, 10.0)
	w.place(PropBuilder.crate(0.8), Vector2(26.8, 12.2), 14.0)
	w.place(PropBuilder.barrel(), Vector2(27.8, 12.8))
