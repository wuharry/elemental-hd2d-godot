extends SceneDef
## 星環楔石主殿（56m × 40m，對照 nexus1 概念圖）：
## 獨立於凡人城鎮之外、懸立於雲霧斷崖上的上古環形巨石聖殿（《惡魔靈魂》楔之神殿 ×《黑魂 1／3》傳火祭祀場）。
## 左側石橋與西崖缺口可俯瞰雲海下的青瓦鐘塔與遠方雪峰；中央下沉星盤水渠圍繞「楔火盆」拉出暖光長倒影；
## 北側半弧石台環立四座元素拱心石碑（Archstones）；東壁嵌有需從黑曜灰燼熔爐最深處由內解鎖的「上古星環升降籠」。

const FOREST_GATE := Vector2(-24.2, 2.4)
const HEARTH := Vector2(0.0, 0.4)
const WATER_LEVEL := -0.25
const CHANNELS := [
	Rect2(-6.8, -2.0, 3.0, 4.8),
	Rect2(3.8, -2.0, 3.0, 4.8),
	Rect2(-2.4, -5.8, 4.8, 2.2),
	Rect2(-6.2, 4.4, 3.0, 2.0),
	Rect2(3.2, 4.4, 3.0, 2.0),
]
const WEST_VISTA_VOID := Rect2(-48.0, -36.0, 17.5, 28.0)


func _init() -> void:
	id = "astral_nexus"
	title = "星環楔石主殿"
	world_size = 108.0
	play_half = Vector2(28.0, 20.0)
	player_start = Vector3(0.0, 0.0, 4.35)

	define_shortcut(WorldRoutes.ABYSS_LIFT, Vector2(19.5, -5.5), Vector2.DOWN)
	define_archstone(WorldRoutes.ARCH_FOREST, Vector2(-9.2, -8.4))
	define_archstone(WorldRoutes.ARCH_BELFRY, Vector2(-3.8, -9.6))
	define_archstone(WorldRoutes.ARCH_CRYPT, Vector2(3.8, -9.6))
	define_archstone(WorldRoutes.ARCH_FOUNDRY, Vector2(9.2, -8.4))

	interactions = {
		"go_forest": FOREST_GATE,
		"rest_hearth": Vector2(0.0, 2.35),
	}
	entry_directions["go_forest"] = Vector2.RIGHT

	ponds = CHANNELS.duplicate()
	paths = [
		{"pts": [Vector2(-36.0, 2.4), FOREST_GATE, Vector2(-11.5, 2.0), Vector2(0.0, 2.4), Vector2(12.5, 1.6), Vector2(19.5, -1.5), Vector2(19.5, -4.6)], "width": 3.2},
		{"pts": [Vector2(-11.5, -5.4), Vector2(-8.6, -6.4), Vector2(-2.9, -7.4), Vector2(2.9, -7.4), Vector2(8.6, -6.4), Vector2(12.5, -5.2)], "width": 3.0},
		{"pts": [Vector2(-11.5, 2.0), Vector2(-10.5, -5.8)], "width": 2.4},
		{"pts": [Vector2(12.5, 1.6), Vector2(11.0, -5.8)], "width": 2.4},
		{"pts": [Vector2(0.0, 2.4), Vector2(0.0, 12.5)], "width": 2.8},
		{"pts": [Vector2(-10.5, 9.5), Vector2(0.0, 11.5), Vector2(11.5, 9.2)], "width": 2.2},
	]
	dirt_spots = [
		{"c": HEARTH, "r": 5.8},
		{"c": Vector2(-8.6, -7.4), "r": 3.2},
		{"c": Vector2(-2.9, -8.4), "r": 3.2},
		{"c": Vector2(2.9, -8.4), "r": 3.2},
		{"c": Vector2(8.6, -7.4), "r": 3.2},
		{"c": Vector2(19.5, -4.5), "r": 3.6},
	]
	ground = {
		"base": "grass_ground", "base_tint": Color("#b4cca6"),
		"dirt": "flagstone", "dirt_tint": Color("#b8b4c4"),
		"path": "flagstone", "path_tint": Color("#cfc8d4"),
		"side": "stone_wall", "side_tint": Color("#7e8094"),
		"path_roughness": 0.56, "base_roughness": 0.88,
	}
	grass_count = 19000
	flower_count = 2200
	grass_tints = [Color("#86b07a"), Color("#bad6a2"), Color("#dcd89c")]
	backdrop = {
		"kind": "terraces", "cliff_tint": Color("#8b92a8"), "top": "flagstone",
		"tree_tint_a": Color("#86ab8c"), "tree_tint_b": Color("#5e8474"), "snow": false,
	}
	ambient = {
		"dust": true, "fireflies": true, "clouds": true, "birds": 4, "petals": true, "snow": false,
	}


func is_void(p: Vector2) -> bool:
	return super.is_void(p) or WEST_VISTA_VOID.has_point(p)


func can_grow(p: Vector2) -> bool:
	if p.length() < 9.2 or (absf(p.x) < 14.5 and p.y < -6.2):
		return false
	return super.can_grow(p)


func populate(w: GameWorld) -> void:
	# --- 中央下沉星盤水渠與楔火盆（The Last Night 濕石板暖火長倒影） ---
	w.place(SetPieces.nexus_hearth(), HEARTH)
	var stone_rim := Mats.tri("stone_wall", Color("#7c7a8c"), 0.92, 1.4)
	var basin_mat := Mats.tri("flagstone", Color("#344454"), 0.85, 1.2)
	for r: Rect2 in CHANNELS:
		var c := r.get_center()
		Build.box(w, Vector3(r.size.x, 0.24, r.size.y), Vector3(c.x, WATER_LEVEL - 0.34, c.y), basin_mat)
		var barrier := Build.collider(w, Vector3(r.size.x, 2.0, r.size.y), Vector3(c.x, 1.0, c.y))
		barrier.set_meta("spell_passthrough", true)
		for side: float in [-1.0, 1.0]:
			Build.box(w, Vector3(r.size.x + 0.24, 0.34, 0.16), Vector3(c.x, -0.14, c.y + side * r.size.y * 0.5), stone_rim)
			Build.box(w, Vector3(0.16, 0.34, r.size.y), Vector3(c.x + side * r.size.x * 0.5, -0.14, c.y), stone_rim)
	var water_node := Node3D.new()
	SetPieces.Water.add_surface(water_node, CHANNELS, WATER_LEVEL, 0.08,
		SetPieces.water_mat(Vector2(0.04, 0.02), Color("#102838"), Color("#2c6878")))
	SetPieces.Water.add_reflections(water_node, CHANNELS, WATER_LEVEL, true)
	w.add_child(water_node)

	for pd in [[Vector2(-2.2, 2.2), Vector2(1.6, 1.0)], [Vector2(2.4, 2.0), Vector2(1.5, 0.95)], [Vector2(0.2, -2.6), Vector2(1.7, 1.0)]]:
		w.place(SetPieces.puddle(pd[1]), pd[0], w.rng.randf() * 25.0)

	# --- 北側半弧高台：四座《惡魔靈魂》元素拱心石碑與殘破覆苔雙柱列 ---
	var arch_order := [
		[WorldRoutes.ARCH_FOREST, 14.0],
		[WorldRoutes.ARCH_BELFRY, 5.0],
		[WorldRoutes.ARCH_CRYPT, -5.0],
		[WorldRoutes.ARCH_FOUNDRY, -14.0],
	]
	for item: Array in arch_order:
		var key: String = item[0]
		var yaw: float = item[1]
		var pos: Vector2 = archstones[key]
		w.place(SetPieces.archstone(key, archstones_open.get(key, false)), pos, yaw)

	w.place(SetPieces.vine_colonnade(401, 4.6, 4.8), Vector2(-12.2, -9.2), 22.0)
	w.place(SetPieces.vine_colonnade(402, 4.4, 5.0), Vector2(-5.8, -11.2), 10.0)
	w.place(SetPieces.vine_colonnade(403, 4.4, 5.0), Vector2(0.0, -11.6), 0.0)
	w.place(SetPieces.vine_colonnade(404, 4.4, 5.0), Vector2(5.8, -11.2), -10.0)
	w.place(SetPieces.vine_colonnade(405, 4.6, 4.8), Vector2(12.2, -9.2), -22.0)
	w.place(SetPieces.decorative_stairs(5.2, 5, false), Vector2(-13.4, -12.6), 18.0)
	w.place(SetPieces.decorative_stairs(5.2, 5, false), Vector2(13.4, -12.6), -18.0)
	w.place(SetPieces.candles(901), Vector2(-5.6, -8.4))
	w.place(SetPieces.candles(902), Vector2(0.0, -9.0))
	w.place(SetPieces.candles(903), Vector2(5.6, -8.4))

	# --- 西側（x = -28 .. -12）：森林星門石橋入口 ＋ 雲海下遠眺青瓦鐘塔與雪峰（DS1 空間錨定，對照 nexus1 左景） ---
	w.place(SetPieces.corbel_arch(3.8, 4.0, false, Color("#9ca0b0"), true), FOREST_GATE + Vector2(-0.6, 0.0), 90.0)
	w.place(SetPieces.brazier(), Vector2(-18.6, -1.2))
	w.place(SetPieces.brazier(), Vector2(-18.6, 5.8))
	w.place(SetPieces.broken_pillar(411), Vector2(-16.2, -5.8), 35.0)
	w.place(SetPieces.broken_pillar(412), Vector2(-21.8, 8.4), 140.0)
	# 斷崖矮護欄與鐵鏈，隔著雲霧俯瞰下方鐘塔與西北雪峰
	for z_post: float in [-8.5, -4.5, -0.5]:
		w.place(SetPieces.pillar(2.2), Vector2(-25.8, z_post))
	w.place(TownPieces.clock_valley(), Vector2(-34.5, -17.0), 16.0, -8.4)
	w.place(SetPieces.basalt_needle(51, 9.5, 5.4, true), Vector2(-41.0, -28.0), 0.0, -3.5)
	w.place(SetPieces.basalt_needle(52, 7.6, 4.6, true), Vector2(-35.5, -31.0), 0.0, -4.0)

	# --- 東側（x = +14 .. +28）：深淵回環「上古星環升降籠」石殿壁面（ABYSS_LIFT，對照 nexus1 右景） ---
	w.place(SetPieces.temple_facade(11.2, 7.2), threshold + Vector2(0.0, -2.0))
	w.place(SetPieces.rock_cliff(16.0, 7.8, 61, Color("#82869a"), false), threshold + Vector2(1.0, -4.6))
	w.place(SetPieces.brazier(), threshold + Vector2(-3.4, 0.8))
	w.place(SetPieces.brazier(), threshold + Vector2(3.4, 0.8))
	w.place(PropBuilder.crate(0.8), Vector2(23.8, -1.2), 16.0)
	w.place(PropBuilder.crate(0.65), Vector2(24.5, -0.4), 42.0)
	w.place(PropBuilder.barrel(), Vector2(23.4, 0.2))

	# --- 外環環境敘事細節與前景焦外框景（S10 / S11） ---
	var trees_pos := [
		Vector2(-23.5, 11.8), Vector2(-16.5, 14.2), Vector2(17.5, 13.8), Vector2(24.2, 10.6),
		Vector2(24.8, -13.5), Vector2(-19.5, -13.8),
	]
	var tree_tints := [Color("#d8ecc0"), Color("#c4e2b4"), Color("#e8e2a8")]
	for i in trees_pos.size():
		w.tree(trees_pos[i], 1.1 + 0.12 * (i % 3), tree_tints[i % tree_tints.size()])
	w.place(SetPieces.broken_pillar(413), Vector2(-8.8, 15.2), 20.0)
	w.place(SetPieces.broken_pillar(414), Vector2(9.2, 15.4), 195.0)
	w.place(SetPieces.cairn(62), Vector2(-14.2, 6.2))
	w.place(SetPieces.cairn(63), Vector2(14.6, 5.8))
	w.place(PropBuilder.lamp_post(true), Vector2(-7.8, 8.6), 30.0)
	w.place(PropBuilder.lamp_post(true), Vector2(8.2, 8.6), 150.0)
	for ch_pos: Vector3 in [Vector3(-12.5, 4.4, 16.2), Vector3(12.8, 4.6, 16.0), Vector3(19.5, 5.4, -3.2)]:
		w.place(SetPieces.chain(ch_pos.y), Vector2(ch_pos.x, ch_pos.z), 15.0, 9.2)
	for gm: Vector2 in [Vector2(-12.2, -9.4), Vector2(12.4, -9.2), Vector2(-15.4, 4.6), Vector2(15.8, 4.2)]:
		w.place(SetPieces.mushrooms(int(gm.x * 7.0 + gm.y * 3.0) + 600, true), gm)
	w.scatter(36, Rect2(-27, -19, 54, 38), func(rng: RandomNumberGenerator, p: Vector2) -> Node3D:
		if p.distance_to(FOREST_GATE) < 4.5 or p.distance_to(threshold) < 5.0:
			return null
		if rng.randf() < 0.55:
			return TreeBuilder.bush(rng.randi(), rng.randf_range(0.75, 1.25), Color("#bcd8a6"))
		return PropBuilder.rock(rng.randi(), rng.randf_range(0.65, 1.3)))
