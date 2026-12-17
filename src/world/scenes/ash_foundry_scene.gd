extends SceneDef
## 黑曜灰燼熔爐（68m × 38m，對照 loop4 概念圖）：
## 《黑魂 1／3》終局火山聖所與垂直大回環——西翼穿過熔岩礦坑預留的「黑曜紅符文大門」承接發光礦車鐵軌；
## 中段為冷卻白灰覆蓋的黑曜熔鐵十字渠、方格鐵格柵橋、懸吊熔鐵坩堝與八角青銅大齒輪；
## 東端高台沐浴在銀藍天光井下，立有第四領域「緋紅熔爐界碑」與垂直貫穿地層直達星環主殿的「上古星環升降籠」（ABYSS_LIFT）。

const HALL := Vector2(34.0, 19.0)
const MINE_GATE := Vector2(-24.5, -15.6)
const CHASM_FLOOR := -5.5
const WEST_TRENCH := Rect2(-8.2, -11.5, 5.2, 24.5)
const EAST_TRENCH := Rect2(6.6, -11.5, 5.2, 24.5)


func _init() -> void:
	id = "ash_foundry"
	title = "黑曜灰燼熔爐"
	world_size = 96.0
	play_half = Vector2(33.0, 18.0)
	outer_ground = false
	player_start = Vector3(-1.0, 0.0, 1.4)

	define_shortcut(WorldRoutes.ABYSS_LIFT, Vector2(21.5, -12.2), Vector2.DOWN)
	define_archstone(WorldRoutes.ARCH_FOUNDRY, Vector2(27.8, -6.8))

	interactions = {
		"go_lava_mine": MINE_GATE,
	}
	entry_directions["go_lava_mine"] = Vector2.DOWN

	env_props = [
		{"kind": "mine_cart", "pos": Vector2(-19.5, 2.5), "yaw": 90.0},
		{"kind": "mine_cart", "pos": Vector2(-14.0, 8.4), "yaw": 0.0},
		{"kind": "lava_vent", "pos": Vector2(-0.8, -6.2), "radius": 1.30},
		{"kind": "lava_vent", "pos": Vector2(15.6, 2.8), "radius": 1.30},
		{"kind": "crate", "pos": Vector2(-26.5, 6.4)},
	]
	encounters = [
		{"kind": "stone_golem", "pos": Vector2(-0.6, -2.4), "level": 13, "facing": Vector2.LEFT,
			"social": "squad", "group_id": "crucible_guard", "role": "guard"},
		{"kind": "ember_sentinel", "pos": Vector2(1.4, 7.6), "level": 14, "facing": Vector2.LEFT,
			"social": "squad", "group_id": "crucible_guard", "role": "captain", "report_range": 14.0},
		{"kind": "ember_sentinel", "pos": Vector2(16.4, -1.8), "level": 14, "facing": Vector2.LEFT,
			"social": "squad", "group_id": "crucible_guard", "role": "sentry", "report_range": 14.0},
		{"kind": "stone_golem", "pos": Vector2(16.8, 7.8), "level": 13, "facing": Vector2.LEFT,
			"social": "squad", "group_id": "crucible_guard", "role": "reserve"},
	]

	bridges = [
		Rect2(-8.6, -2.6, 6.0, 3.0),
		Rect2(-8.6, 7.0, 6.0, 2.8),
		Rect2(6.2, -2.6, 6.0, 3.0),
		Rect2(6.2, 7.0, 6.0, 2.8),
	]
	paths = [
		{"pts": [MINE_GATE, Vector2(-24.5, -1.0), Vector2(-12.0, -1.0), Vector2(0.0, -1.0), Vector2(14.5, -1.0), Vector2(21.5, -4.5), Vector2(21.5, -11.3)], "width": 2.8},
		{"pts": [Vector2(-28.0, 8.4), Vector2(-12.0, 8.4), Vector2(0.0, 8.4), Vector2(16.5, 8.4), Vector2(27.8, 8.4), Vector2(27.8, -5.2)], "width": 2.4},
		{"pts": [Vector2(21.5, -4.5), Vector2(27.8, -5.2)], "width": 2.4},
		{"pts": [Vector2(-19.5, -11.5), Vector2(-19.5, 13.5)], "width": 2.1},
	]
	# 地表材質：深黑曜玄武岩石板 ＋ 煙灰火山岩斑塊（避免過白像積雪，突顯鐵格柵下的亮橘熔岩光）
	ground = {
		"base": "flagstone", "base_tint": Color("#948ca2"),
		"dirt": "stone_wall", "dirt_tint": Color("#585264"),
		"path": "cobble", "path_tint": Color("#888092"),
		"side": "stone_wall", "side_tint": Color("#4a4458"),
		"path_roughness": 0.76, "base_roughness": 0.78,
	}
	grass_count = 0
	flower_count = 0
	backdrop = {
		"kind": "walls", "wall": "stone_wall", "wall_tint": Color("#666276"),
		"trim_tint": Color("#4c485c"), "height": 10.2,
		"skylight": Rect2(14.5, -15.5, 13.5, 11.0),
	}
	ambient = {
		"dust": true, "fireflies": false, "clouds": false,
		"birds": 4, "bird_height": Vector2(5.0, 7.8), "bird_tint": Color("#28222e"), "bird_orbit": 0.65, "snow": false,
	}


func ash_at(p: Vector2) -> float:
	var patch := FoliageField.patch(p, 0.11, 8.3)
	var east_glow := smoothstep(4.0, 22.0, p.x) * 0.35
	return smoothstep(0.38, 0.74, patch + east_glow)


func dirt_at(p: Vector2) -> float:
	return ash_at(p)


func is_void(p: Vector2) -> bool:
	if super.is_void(p) or absf(p.x) > HALL.x or absf(p.y) > HALL.y:
		return true
	return WEST_TRENCH.has_point(p) or EAST_TRENCH.has_point(p)


func can_grow(_p: Vector2) -> bool:
	return false


func populate(w: GameWorld) -> void:
	_magma_trenches(w)
	# 四座跨熔岩渠方格鐵格柵橋（下方亮橘熔岩光直透鐵格，對照 loop4 中景）
	w.place(SetPieces.iron_grate_bridge(6.0, 3.0), Vector2(-5.6, -1.1))
	w.place(SetPieces.iron_grate_bridge(6.0, 2.8), Vector2(-5.6, 8.4))
	w.place(SetPieces.iron_grate_bridge(6.0, 3.0), Vector2(9.2, -1.1))
	w.place(SetPieces.iron_grate_bridge(6.0, 2.8), Vector2(9.2, 8.4))

	# --- 西翼（x = -33 .. -9）：黑曜紅符文大門入口、發光礦車調度軌與工具木架（對照 loop4 左景） ---
	w.place(SetPieces.rune_gate(4.0, 4.8), Vector2(MINE_GATE.x, -HALL.y))
	w.place(SetPieces.brazier(), Vector2(MINE_GATE.x - 4.0, -16.2))
	w.place(SetPieces.brazier(), Vector2(MINE_GATE.x + 4.0, -16.2))
	w.place(SetPieces.mine_rail(28.0), Vector2(-19.5, 0.5), 90.0, 0.08)
	w.place(SetPieces.mine_rail(18.0), Vector2(-19.0, 8.4), 0.0, 0.08)
	w.place(SetPieces.mine_cart(21, true), Vector2(-19.5, -8.5), 90.0, 0.09)
	w.place(SetPieces.mine_cart(22, true), Vector2(-25.5, 8.4), 0.0, 0.09)
	w.place(SetPieces.timber_support(3.6, 3.8, true), Vector2(-19.5, -12.4))
	w.place(SetPieces.anvil(), Vector2(-14.2, -4.6), 25.0)
	w.place(PropBuilder.crate(0.85), Vector2(-28.8, -5.2), 12.0)
	w.place(PropBuilder.crate(0.65), Vector2(-28.0, -4.4), 38.0)
	w.place(PropBuilder.barrel(), Vector2(-29.2, -3.6))

	# --- 中段（x = -3 .. +6）：懸吊熔鐵坩堝龍門架、八角咬合銅齒輪與鍛鐵砧群（拉入開場中景焦點，對照 loop4） ---
	w.place(SetPieces.forge_crucible(), Vector2(-0.8, -8.2))
	var bronze := Color("#c48a3e")
	var g1 := w.place(SetPieces.gear(2.2, 0.3, bronze, 0.25), Vector2(-10.5, -HALL.y + 0.3), 0.0, 5.8)
	g1.rotation_degrees.x = 90.0
	var g2 := w.place(SetPieces.gear(1.45, 0.28, Color("#8c94a4"), -0.38), Vector2(-7.2, -HALL.y + 0.32), 0.0, 4.5)
	g2.rotation_degrees.x = 90.0
	w.place(SetPieces.pillar(7.6), Vector2(-12.2, -15.4))
	w.place(SetPieces.pillar(7.6), Vector2(11.8, -15.4))
	w.place(SetPieces.anvil(), Vector2(2.4, 3.2), -18.0)
	w.place(SetPieces.anvil(), Vector2(1.8, 12.2), 12.0)
	w.place(SetPieces.brazier(), Vector2(-0.8, 3.6))
	for op in [[Vector2(-13.8, -6.8), true], [Vector2(2.6, -9.8), true], [Vector2(14.2, 12.8), true], [Vector2(-14.5, 13.4), false]]:
		w.place(SetPieces.ore_pile(int(op[0].x * 9.0 + op[0].y * 7.0) + 700, op[1]), op[0])

	# --- 東端聖所（x = +13 .. +33）：銀藍天光井、上古星環升降籠（ABYSS_LIFT）與第四領域「緋紅熔爐界碑」（對照 loop4 右景） ---
	w.place(SetPieces.brazier(), threshold + Vector2(-3.2, 0.9))
	w.place(SetPieces.brazier(), threshold + Vector2(3.2, 0.9))
	w.place(SetPieces.decorative_stairs(4.2, 5, false), Vector2(15.2, -13.6), 0.0)
	var sky_gear := w.place(SetPieces.gear(1.85, 0.32, bronze, 0.20), Vector2(21.5, -HALL.y + 0.35), 0.0, 6.8)
	sky_gear.rotation_degrees.x = 90.0
	w.place(SetPieces.archstone(WorldRoutes.ARCH_FOUNDRY, archstones_open.get(WorldRoutes.ARCH_FOUNDRY, false)), archstones[WorldRoutes.ARCH_FOUNDRY], -15.0)
	w.place(SetPieces.candles(951), archstones[WorldRoutes.ARCH_FOUNDRY] + Vector2(-1.8, 0.5))
	w.place(SetPieces.candles(952), archstones[WorldRoutes.ARCH_FOUNDRY] + Vector2(1.8, 0.5))
	w.place(PropBuilder.crate(0.8), Vector2(29.6, 11.8), 16.0)
	w.place(PropBuilder.crate(0.65), Vector2(30.4, 12.6), 44.0)

	for x_t: float in [-30.0, -15.0, 4.5, 15.0, 29.5]:
		w.place(SetPieces.wall_torch(), Vector2(x_t, -HALL.y), 0.0, 3.4)

	# --- 極前景焦外框景：深色木樑門架、懸吊鐵鏈與黑曜斷柱（對照 loop4 左上／右下框景） ---
	w.place(SetPieces.timber_support(5.0, 4.8), Vector2(-15.5, 16.2))
	w.place(SetPieces.broken_pillar(711), Vector2(-2.5, 14.8), 22.0)
	w.place(SetPieces.broken_pillar(712), Vector2(22.5, 14.6), 195.0)
	for c in [Vector3(-12.0, 5.2, 11.5), Vector3(1.5, 4.6, -4.5), Vector3(17.5, 5.6, -6.5), Vector3(25.5, 5.4, -9.5), Vector3(14.0, 5.0, 12.8)]:
		w.place(SetPieces.chain(c.y), Vector2(c.x, c.z), 30.0, 10.6)
	w.add_child(AmbientLife.drips(Vector3(-16.0, 8.8, 2.0), Vector3(14.0, 0.2, 12.0)))


func _magma_trenches(w: GameWorld) -> void:
	var rock := Mats.tri("stone_wall", Color("#645c70"), 0.95, 1.5)
	var rock_dark := Mats.tri("stone_wall", Color("#443e50"), 0.95, 1.5)
	for trench: Rect2 in [WEST_TRENCH, EAST_TRENCH]:
		var c := trench.get_center()
		w.place(SetPieces.lava_floor(Vector2(trench.size.y + 2.0, trench.size.x + 1.4), int(absf(c.x) * 3.0) + 5), c, 90.0, CHASM_FLOOR)
		for z in [-8.5, -2.5, 3.5, 9.5]:
			w.place(SetPieces.lava_light(11.5, 4.0), Vector2(c.x, z), 0.0, -3.2)
			w.fires.append(Vector3(c.x, CHASM_FLOOR + 0.12, z + 1.0))
		for zi in range(int(trench.position.y), int(trench.end.y)):
			var z := zi + 0.5
			for side: int in [-1, 1]:
				var face := c.x + side * (trench.size.x * 0.5)
				var out := snappedf(w.rng.randf_range(0.375, 0.875), 0.125)
				var y := -w.rng.randf_range(1.0, 2.8)
				Build.box(w, Vector3(out, 0.55, 1.0), Vector3(face - side * out * 0.5, y, z), rock if zi % 2 == 0 else rock_dark)
