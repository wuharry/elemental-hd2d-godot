extends SceneDef
## 深淵熔岩礦坑（擴建版 66m × 38m，對照 ref3_abyssal_lava_mine.jpg）：
## 左→右三色溫推進：
## 1) 西翼古石地牢區（冷藍天窗光束照亮淺灰石板、地下城鐵柵門與牆面三連咬合銅齒輪）
## 2) 中央 -5.5m 熔岩深谷（亮橘金像素熔岩河、錯落玄武岩架，雙橋跨谷：木板吊橋＋礦軌棧橋配暖金油燈）
## 3) 東岸黑曜石聖殿台地（深色玄武岩地表漸層、礦車調度軌、發光礦石堆與階梯黑曜紅符文大門）。

const HALL := Vector2(34.0, 20.0)
const CHASM_HALF := 3.5
const CHASM_FLOOR := -5.5
const DOOR := Vector2(-24.0, -16.8)
const TRACK_GATE := Vector2(-24.69, -18.35)
const ORE_TABLE := Vector2(-23.95, -6.6)
const ORE_LOAD := Vector2(-26.24, -8.25)
const RUNE_GATE_X := 23.5
const MOSS := [
	{"c": Vector2(-27.0, 6.0), "r": 2.8},
	{"c": Vector2(-18.5, -13.5), "r": 2.4},
	{"c": Vector2(-9.5, 12.5), "r": 2.2},
]


func _init() -> void:
	id = "lava_mine"
	title = "深淵熔岩礦坑"
	# 開場鏡頭同時收進：左側石砌齒輪與礦車、中央跨谷木橋與底部亮橘熔岩河、右岸黑曜紅符文門（對照 ref3）
	player_start = Vector3(-1.2, 0.0, 1.0)
	play_half = Vector2(33.0, 19.0)
	interactions = {"go_dungeon": DOOR, "go_ash_foundry": Vector2(RUNE_GATE_X, -16.8)}
	entry_directions["go_dungeon"] = Vector2(2.0, 6.3)
	entry_directions["go_ash_foundry"] = Vector2.DOWN
	env_props = [
		{"kind": "lava_vent", "pos": Vector2(2.4, 3.2), "radius": 1.25},
		{"kind": "crate", "pos": Vector2(-14.5, 6.2)},
		{"kind": "lava_vent", "pos": Vector2(14.2, 3.4), "radius": 1.30},
		{"kind": "mine_cart", "pos": Vector2(16.8, 8.5), "yaw": 0.0},
		{"kind": "mine_cart", "pos": Vector2(18.5, -2.0), "yaw": 90.0},
	]
	encounters = [
		# 北橋哨兵確認後才通報南橋的指揮者。岩衛留守橋頭，後備只出動一次。
		{"kind": "ember_sentinel", "pos": Vector2(13.6, -1.4), "level": 12, "facing": Vector2.LEFT,
			"social": "squad", "group_id": "east_bank", "role": "sentry", "report_range": 14.0,
			"patrol": [Vector2(13.6, -1.4), Vector2(13.6, -3.3)], "dwell": 1.6},
		{"kind": "stone_golem", "pos": Vector2(12.3, -0.7), "level": 12, "facing": Vector2.LEFT,
			"social": "squad", "group_id": "east_bank", "role": "guard"},
		{"kind": "ember_sentinel", "pos": Vector2(14.0, 8.4), "level": 14, "facing": Vector2.LEFT,
			"social": "squad", "group_id": "east_bank", "role": "captain", "report_range": 13.0},
		{"kind": "stone_golem", "pos": Vector2(16.0, -3.2), "level": 11, "facing": Vector2.LEFT,
			"social": "squad", "group_id": "east_bank", "role": "reserve"},
	]
	paths = [
		{"pts": [Vector2(DOOR.x, -HALL.y), DOOR, Vector2(-22, -10.5), Vector2(-12, -2.5), Vector2(2, -1.5), Vector2(14, -1.5), Vector2(RUNE_GATE_X, -4.5), Vector2(RUNE_GATE_X, -17.0)], "width": 2.6},
		{"pts": [Vector2(-30, 8.5), Vector2(-8, 8.5), Vector2(16, 8.5), Vector2(29, 8.5)], "width": 2.2},
		{"pts": [Vector2(-22, -10.5), Vector2(-22, 14.5)], "width": 2.0},
		{"pts": [Vector2(23.5, -4.5), Vector2(23.5, 15.0)], "width": 2.2},
	]
	bridges = [Rect2(2.8, -2.8, 9.4, 2.6), Rect2(3.1, 7.3, 9.4, 2.4)]
	# 地表材質左→右漸層：西翼淺冷石板（承接地下城）→ 東岸深色火山玄武岩
	ground = {
		"base": "flagstone", "base_tint": Color("#b8b4c6"),
		"dirt": "stone_wall", "dirt_tint": Color("#6c6478"),
		"path": "cobble", "path_tint": Color("#a8a0ac"),
		"side": "stone_wall", "side_tint": Color("#5c5466"),
		"path_roughness": 0.8, "base_roughness": 0.78,
	}
	grass_count = 1600
	flower_count = 0
	grass_tints = [Color("#6f9468"), Color("#8cb07c"), Color("#a6ab6e")]
	outer_ground = false
	# 西翼上方留一道天窗灑入冷銀藍光束，讓左側石板與右側熔岩形成強烈冷暖對比（ref3 左上冷灰藍層次）
	backdrop = {
		"kind": "walls", "wall": "stone_wall", "wall_tint": Color("#7c788c"),
		"trim_tint": Color("#5e5a6e"), "height": 9.8,
		"skylight": Rect2(-27.0, -14.5, 11.0, 8.5),
	}
	ambient = {"dust": true, "fireflies": false, "clouds": false, "birds": 5, "bird_height": Vector2(4.8, 7.6), "bird_tint": Color("#2a2430"), "bird_orbit": 0.65, "snow": false}


func _chasm_x(z: float) -> float:
	return 7.5 + 1.0 * sin(z * 0.16)


func basalt_at(p: Vector2) -> float:
	var t := (p.x - 1.5) / 14.0
	return smoothstep(0.25, 0.75, t + (FoliageField.patch(p, 0.12, 5.1) - 0.5) * 0.45)


func dirt_at(p: Vector2) -> float:
	return basalt_at(p)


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
	return _in_moss(p) and not near_void(p, 0.4) and path_at(p) < 0.2


func grow_density(_p: Vector2) -> float:
	return 1.0


func populate(w: GameWorld) -> void:
	_chasm(w)
	var bronze := Color("#c08c40")

	# --- 中央跨谷雙橋：主木板橋（z = -1.5）＋南側礦軌棧橋（z = 8.5），橋頭掛暖金油燈（ref3 中央焦點） ---
	w.place(SetPieces.plank_bridge(9.4, 2.6), Vector2(7.5, -1.5))
	w.place(SetPieces.timber_support(3.6, 3.5, true), Vector2(2.6, -1.5), 90.0)
	w.place(SetPieces.timber_support(3.6, 3.5, true), Vector2(12.4, -1.5), 90.0)
	# 橋西頭礦軌與微傾礦車（對應 ref3 橋前停駐礦車構圖，擺在主路旁不擋通行）
	w.place(SetPieces.mine_rail(9.5), Vector2(-3.2, 2.4), -12.0, 0.08)
	w.place(SetPieces.mine_cart(10, false), Vector2(0.2, 1.7), -12.0, 0.09)

	w.place(SetPieces.plank_bridge(9.4, 2.4), Vector2(7.8, 8.5))
	w.place(SetPieces.mine_rail(58.0), Vector2(-0.5, 8.5), 0.0, 0.09)
	w.place(SetPieces.mine_cart(1, true), Vector2(7.4, 8.5), 0.0, 0.1)
	w.place(SetPieces.mine_cart(4, false), Vector2(-13.5, 8.5), 0.0, 0.1)
	w.place(SetPieces.timber_support(3.4, 3.4, true), Vector2(2.9, 8.5), 90.0)
	w.place(SetPieces.timber_support(3.4, 3.4, true), Vector2(12.7, 8.5), 90.0)

	# --- 西翼（x = -33 .. +2）：地下城石磚鐵柵入口、牆面三連咬合銅齒輪、苔蘚殘柱與木架補給（ref3 左翼） ---
	# 與地下城對齊，兩側拼成同一座雙面鐵柵。門內留空，能望見另一頭的水道。
	var arch := exit_point("go_dungeon") + Vector2(0, -0.3)
	w.place(SetPieces.temple_facade(10.4, 4.75), arch)
	w.place(SetPieces.portcullis_gate(3.4, 3.6, true), arch)
	# 兩端都是北門，出門回頭時同一側的窄軌落在西邊。石路沿軌道往東南分岔。
	var spur := ORE_TABLE - TRACK_GATE
	var run := spur.length() - 1.34
	w.place(SetPieces.mine_rail(run), TRACK_GATE + spur.normalized() * run * 0.5, -rad_to_deg(spur.angle()), -0.045)
	w.place(TownPieces.sluice_inlay(10), ORE_TABLE, -rad_to_deg(spur.angle()))
	w.place(SetPieces.ore_pile(301), ORE_LOAD)
	w.place(SetPieces.brazier(), Vector2(DOOR.x - 3.6, -17.2))
	w.place(SetPieces.brazier(), Vector2(DOOR.x + 3.6, -17.2))
	# 牆面三顆互相咬合的銅／鐵齒輪（ref3 鐵柵門右側標誌細節）
	var g1 := w.place(SetPieces.gear(2.1, 0.3, bronze, 0.28), Vector2(-15.2, -HALL.y + 0.3), 0.0, 6.2)
	g1.rotation_degrees.x = 90.0
	var g2 := w.place(SetPieces.gear(1.4, 0.3, Color("#8e96a6"), -0.42), Vector2(-12.1, -HALL.y + 0.3), 0.0, 4.8)
	g2.rotation_degrees.x = 90.0
	var g3 := w.place(SetPieces.gear(1.15, 0.28, bronze, 0.5), Vector2(-14.6, -HALL.y + 0.32), 0.0, 3.2)
	g3.rotation_degrees.x = 90.0

	w.place(SetPieces.timber_support(3.8, 4.2, true), Vector2(-6.5, -6.2), 12.0)
	w.place(SetPieces.brazier(), Vector2(-6.8, -1.8))
	w.place(SetPieces.brazier(), Vector2(-19.5, 3.5))
	w.place(SetPieces.pillar(7.2), Vector2(-10.5, -14.8))
	w.place(SetPieces.pillar(7.2), Vector2(-30.5, -14.8))
	w.place(SetPieces.broken_pillar(31), Vector2(-28.0, -2.5), 60.0)
	w.place(SetPieces.broken_pillar(32), Vector2(-5.2, 4.8), 200.0)
	w.place(SetPieces.broken_pillar(33), Vector2(-17.0, 13.5), 125.0)
	w.place(PropBuilder.crate(0.85), Vector2(-8.2, -4.6), 10.0)
	w.place(PropBuilder.crate(0.65), Vector2(-7.4, -3.9), 36.0)
	w.place(PropBuilder.crate(0.6), Vector2(-7.9, -4.3), 4.0, 0.78)
	w.place(PropBuilder.barrel(), Vector2(-5.4, -4.4))
	w.place(PropBuilder.crate(0.8), Vector2(-26.5, 12.2), 18.0)
	w.place(PropBuilder.barrel(), Vector2(-27.6, 12.8))
	w.place(SetPieces.wall_moss(301, 3.8), Vector2(-18.0, -HALL.y), 0.0)
	w.place(SetPieces.wall_moss(302, 3.4), Vector2(-HALL.x, 5.0), 90.0)
	w.place(SetPieces.crystals(95, Color("#8fd8ff"), 1.05), Vector2(-30.5, 15.5))

	# --- 東岸（x = +13 .. +33）：玄武岩礦車調度區、發光礦石堆與階梯黑曜紅符文大門（ref3 右翼） ---
	w.place(SetPieces.rune_gate(4.0, 4.8), Vector2(RUNE_GATE_X, -HALL.y))
	w.place(SetPieces.brazier(), Vector2(RUNE_GATE_X - 4.2, -16.8))
	w.place(SetPieces.brazier(), Vector2(RUNE_GATE_X + 4.2, -16.8))
	w.place(SetPieces.candles(801), Vector2(RUNE_GATE_X - 2.3, -17.4))
	w.place(SetPieces.candles(802), Vector2(RUNE_GATE_X + 2.3, -17.4))

	w.place(SetPieces.mine_rail(34.0), Vector2(18.5, 0.5), 90.0, 0.08)
	w.place(SetPieces.mine_cart(2, true), Vector2(18.5, -8.5), 90.0, 0.09)
	w.place(SetPieces.mine_cart(3, true), Vector2(18.5, 3.8), 90.0, 0.09)
	w.place(SetPieces.timber_support(3.4, 3.6, true), Vector2(18.5, -13.5))
	w.place(SetPieces.timber_support(3.4, 3.4, true), Vector2(27.5, 2.5), 90.0)
	w.place(SetPieces.gear(2.2, 0.3, bronze, 0.22), Vector2(29.5, 13.5), 0.0, 0.16)
	Build.collider(w, Vector3(4.0, 2.0, 4.0), Vector3(29.5, 1.0, 13.5))
	w.place(SetPieces.brazier(), Vector2(15.2, -5.2))
	w.place(SetPieces.brazier(), Vector2(28.5, -4.8))
	for op in [[Vector2(15.0, -10.5), true], [Vector2(29.8, -11.5), true], [Vector2(29.5, 5.8), true], [Vector2(15.6, 13.8), false], [Vector2(-15.5, -5.5), false]]:
		w.place(SetPieces.ore_pile(int(op[0].x * 11.0 + op[0].y * 7.0) + 500, op[1]), op[0])
	w.place(PropBuilder.crate(0.8), Vector2(29.4, -7.2), 14.0)
	w.place(PropBuilder.crate(0.6), Vector2(30.1, -6.3), 42.0)
	w.place(PropBuilder.barrel(), Vector2(29.8, -13.8))
	w.place(PropBuilder.log_pile(), Vector2(29.6, 1.2), 84.0)
	w.place(SetPieces.crystals(96, Color("#b48cff"), 0.95), Vector2(30.8, -16.8))

	w.place(SetPieces.wall_torch(), Vector2(-30.5, -14.36), 0.0, 3.4)
	for x in [-11.0, 1.5, 15.5, 30.5]:
		w.place(SetPieces.wall_torch(), Vector2(x, -HALL.y), 0.0, 3.4)

	# --- 靠鏡頭極前景焦外框景：礦坑木樑門架、垂掛鐵鏈與斷柱（對應 ref3 前景散景框） ---
	w.place(SetPieces.timber_support(5.2, 4.8), Vector2(-10.5, 16.8))
	w.place(SetPieces.timber_support(4.8, 4.6, true), Vector2(15.5, 16.8))
	w.place(SetPieces.broken_pillar(34), Vector2(-3.8, 13.6), 25.0)
	for c in [
		Vector3(-6.5, 5.2, 10.5), Vector3(1.8, 5.6, -5.5), Vector3(-14.5, 4.5, 4.5),
		Vector3(7.5, 3.6, 3.2), Vector3(7.8, 4.0, -8.5), Vector3(21.5, 5.2, 8.5),
		Vector3(12.2, 5.8, 13.5),
	]:
		w.place(SetPieces.chain(c.y), Vector2(c.x, c.z), w.rng.randf() * 90.0, 10.6)

	for m in MOSS:
		w.place(SetPieces.mushrooms(int(m["c"].x * 3.0) + 240, true), m["c"] + Vector2(0.6, -0.4))
	var placed := 0
	var tries := 0
	while placed < 32 and tries < 1400:
		tries += 1
		var p := Vector2(w.rng.randf_range(-31.0, 31.0), w.rng.randf_range(-17.5, 17.5))
		if near_void(p, 1.2) or path_at(p) > 0.1 or p.distance_to(DOOR) < 3.5 or p.distance_to(Vector2(RUNE_GATE_X, -16.8)) < 3.8 or p.distance_to(Vector2(29.5, 13.5)) < 3.5:
			continue
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, TRACK_GATE, ORE_TABLE)) < 1.55 or p.distance_to(ORE_TABLE) < 2.35 or p.distance_to(ORE_LOAD) < 1.95:
			continue
		w.place(PropBuilder.rock(w.rng.randi(), w.rng.randf_range(0.5, 1.15)), p, w.rng.randf() * 360.0)
		placed += 1
	w.add_child(AmbientLife.drips(Vector3(-14.0, 8.5, 0.0), Vector3(16.0, 0.2, 15.0)))


## 裂谷：谷底亮橘金像素熔岩河、由下往上打的暖橘紅光、上升火星，以及兩側錯落玄武岩架。
func _chasm(w: GameWorld) -> void:
	w.place(SetPieces.lava_floor(Vector2(44.0, 10.4), 1), Vector2(7.5, 0.0), 90.0, CHASM_FLOOR)
	for z in [-15.0, -9.0, -3.0, 3.0, 9.0, 15.0]:
		w.place(SetPieces.lava_light(12.5, 4.4), Vector2(_chasm_x(z), z), 0.0, -3.3)
		w.fires.append(Vector3(_chasm_x(z + 1.5), CHASM_FLOOR + 0.12, z + 1.5))
	var rock := Mats.tri("stone_wall", Color("#72687c"), 0.95, 1.5)
	var rock_dark := Mats.tri("stone_wall", Color("#4e4658"), 0.95, 1.5)
	for zi in range(-20, 20):
		var z := zi + 0.5
		var cx := _chasm_x(z)
		for side: int in [-1, 1]:
			var face := cx + side * CHASM_HALF
			var depth := w.rng.randf_range(0.6, 1.4)
			for tier in 3:
				if w.rng.randf() < 0.28:
					depth += w.rng.randf_range(1.2, 1.85)
					continue
				var out := snappedf(w.rng.randf_range(0.375, 1.0), 0.125)
				Build.box(w, Vector3(out, 0.55, 1.0), Vector3(face - side * out * 0.5, -depth - 0.275, z), rock if tier == 0 else rock_dark)
				depth += w.rng.randf_range(1.2, 1.85)
