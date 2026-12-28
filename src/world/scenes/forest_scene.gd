extends "res://src/world/seasonal_scene.gd"
## 森林河谷（擴建版 88m × 50m）：一條河穿過森林，雙木橋南北迴路、瀑布、西岸古林石環、
## 中央七元素祭壇與訓練場、東岸漸轉秋黃並預告霜林古道的古道口。

const RIVER := [Vector2(-10, -48), Vector2(-10, -22), Vector2(-6, -12), Vector2(-2, -6), Vector2(-2, 6), Vector2(2, 12), Vector2(6, 20), Vector2(6, 48)]
const RIVER_HALF := 2.3
const WATERFALL := Vector2(-10.0, -23.5)
const RIVER_BEND := Vector2(-1.3, -15.7)
const CAMP := Vector2(8.0, 5.5)
const WEST_GLADE := Vector2(-26.0, -5.0)
const SHRINE := Vector2(9.5, -10.6)
const ALTAR_ORDER := [Elements.Type.WATER, Elements.Type.ICE, Elements.Type.EARTH,
	Elements.Type.ARCANE, Elements.Type.FIRE, Elements.Type.LIGHTNING, Elements.Type.LIFE]
const ALTAR_SPACING := 1.60
const ALTAR_ROW_START := SHRINE - Vector2(4.0, 0)
const ALTAR_STAND_OFFSET := Vector2(0, 1.95)
## 東口：沿主路往東走到底，通往霜林古道；北崖星門通往城鎮外的星環楔石主殿。
const FROST_EXIT := Vector2(40.5, -3.2)
const NEXUS_EXIT := Vector2(19.5, -22.2)
const ARCH_POS := Vector2(16.0, -15.6)
const TRAINING_CLEARING := Rect2(11.5, -7.5, 8.5, 8.0)


func _init() -> void:
	super()
	id = "forest"
	summer_greenery = Color("#bddf9c")
	title = "森林河谷"
	world_size = 128.0
	play_half = Vector2(44.0, 25.0)
	player_start = Vector3(4.0, 0.0, 1.2)
	define_archstone(WorldRoutes.ARCH_FOREST, ARCH_POS)
	interactions = {
		"to_village": Vector2(2.1, -9.8),
		"go_workshop": WEST_GLADE + Vector2(0, -1.9),
		"rain_book": Vector2(13, -3),
		"training_turret": Vector2(18, 0),
		"go_frost_pass": FROST_EXIT,
		"go_falls": Vector2(14, 23.6),
		"go_astral_nexus": NEXUS_EXIT,
	}
	entry_directions["go_workshop"] = Vector2(-1.45, 2.25)
	entry_directions["go_astral_nexus"] = Vector2.DOWN
	entry_directions["go_falls"] = Vector2.UP
	training_targets = [Vector2(14, -5.5), Vector2(16, -5.5), Vector2(18, -5.5)]
	training_turret = Vector2(18, -1.5)
	env_props = [
		{"kind": "puddle", "pos": Vector2(25.2, -2.6), "radius": 1.55, "spawn_mesh": true},
		{"kind": "crate", "pos": Vector2(28.2, -5.4)},
		{"kind": "frost_crystal", "pos": Vector2(34.2, -5.2)},
	]
	encounters = [
		{"kind": "mire_slime", "pos": Vector2(24.6, -3.1), "level": 1, "facing": Vector2.LEFT,
			"social": "pack", "group_id": "east_pool"},
		{"kind": "mire_slime", "pos": Vector2(26.2, -2.0), "level": 2, "facing": Vector2.RIGHT,
			"social": "pack", "group_id": "east_pool", "dwell": 1.1,
			"patrol": [Vector2(27.8, -2.0), Vector2(26.2, -2.0)]},
		{"kind": "stone_golem", "pos": Vector2(30.2, -4.6), "level": 3, "facing": Vector2.DOWN},
	]
	for i in ALTAR_ORDER.size():
		element_altars[ALTAR_ORDER[i]] = ALTAR_ROW_START + Vector2(i * ALTAR_SPACING, 0) + ALTAR_STAND_OFFSET
	var aisle_left: Vector2 = element_altars[ALTAR_ORDER.front()]
	var aisle_right: Vector2 = element_altars[ALTAR_ORDER.back()]
	paths = [
		{"pts": [Vector2(13, 12), Vector2(14, 17), interactions["go_falls"], Vector2(14, 32)], "width": 2.5},
		{"pts": [Vector2(-54, 2.5), Vector2(-34, 1.6), Vector2(-16, 1), Vector2(-5, 0), Vector2(1, 0), Vector2(10, -1.5), Vector2(24, -2.8), FROST_EXIT, Vector2(56, -2.5)], "width": 2.4},
		{"pts": [Vector2(10, -1.5), Vector2(11, -6), SHRINE + ALTAR_STAND_OFFSET], "width": 1.6},
		{"pts": [interactions["to_village"], aisle_left, aisle_right], "width": 2.2},
		{"pts": [Vector2(11, -4), Vector2(18.5, -4)], "width": 3.5},
		{"pts": [Vector2(-24, 1.4), WEST_GLADE, Vector2(-16, -12)], "width": 1.8},
		{"pts": [Vector2(-14, 1.2), Vector2(-6, 14.0), Vector2(10, 14.0), Vector2(22, 6.0), Vector2(30, -2.6)], "width": 1.9},
		{"pts": [aisle_right, Vector2(17.8, -12.6), NEXUS_EXIT, Vector2(19.5, -30.0)], "width": 2.3},
		{"pts": [Vector2(1.2, -9.8), Vector2(-1.5, -12.0), RIVER_BEND, Vector2(-3.85, -19.1), Vector2(-4.0, -21.8), Vector2(-5.3, -22.8)], "width": 0.85},
	]
	dirt_spots = [
		{"c": CAMP, "r": 2.6},
		{"c": interactions["to_village"], "r": 2.2},
		{"c": WEST_GLADE, "r": 3.2},
		{"c": Vector2(31.0, 5.5), "r": 2.4},
		{"c": ARCH_POS, "r": 2.8},
		{"c": RIVER_BEND, "r": 2.4},
		{"c": RIVER_BEND + Vector2(1.35, -0.05), "r": 1.15},
	]
	for stand: Vector2 in element_altars.values():
		dirt_spots.append({"c": stand - ALTAR_STAND_OFFSET, "r": 2.5})
	bridges = [Rect2(-5.0, -1.25, 6.0, 2.5), Rect2(-0.2, 12.75, 6.8, 2.5)]
	ground = {
		"base": "grass_ground", "base_tint": Color("#cfe0b4"),
		"dirt": "dirt", "dirt_tint": Color("#e6d8c4"),
		"path": "dirt", "path_tint": Color("#f0dcb8"),
		"side": "stone_wall", "side_tint": Color("#8f8068"),
		"path_roughness": 1.0,
	}
	grass_count = 76000
	flower_count = 8800
	grass_tints = [Color("#86b46c"), Color("#c8e6a0"), Color("#e6de8c")]
	backdrop = {"kind": "terraces", "cliff_tint": Color("#9a9484"), "top": "grass_ground", "tree_tint_a": Color("#8fb47a"), "tree_tint_b": Color("#5f8a62"), "snow": false}
	ambient = {"dust": true, "fireflies": true, "clouds": true, "birds": 5, "snow": false}


func is_void(p: Vector2) -> bool:
	for i in RIVER.size() - 1:
		var a: Vector2 = RIVER[i]
		var b: Vector2 = RIVER[i + 1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		if p.distance_to(a + ab * t) < RIVER_HALF:
			return true
	return false


func can_grow(p: Vector2) -> bool:
	if TRAINING_CLEARING.grow(0.6).has_point(p):
		return false
	return super.can_grow(p)


func placement_steps() -> Array[Callable]:
	return [populate, _river, _trees, _understory, _shrine, _river_bend]


func populate(w: GameWorld) -> void:
	super.populate(w)
	var snowy := season == "winter"
	TownPieces.falls_trail(w, "go_falls")
	w.place(SetPieces.broken_pillar(21), Vector2(16.8, 20))
	w.place(PropBuilder.lamp_post(false), Vector2(12, 17))
	# --- 東口漸層預告（Biome Graduation）：秋色闊葉樹、覆苔雙石柱、木拱掛燈、疊石與初雪堆 ---
	w.place(SetPieces.timber_arch(3.6, snowy), FROST_EXIT, 90.0)
	w.place(SetPieces.vine_colonnade(101, 4.4, 4.0, snowy), Vector2(33.5, -7.2), -10.0)
	w.place(SetPieces.broken_pillar(102), Vector2(28.5, 2.2), 45.0)
	w.place(SetPieces.cairn(35), FROST_EXIT + Vector2(-2.2, 2.8))
	w.place(SetPieces.cairn(36), Vector2(31.5, -5.8))
	# 接近山隘才看見古道的秋葉，冬季雪線降到整座森林。
	var pass_leaves := "leaves_winter" if snowy else "leaves_autumn"
	for ab in [[FROST_EXIT + Vector2(-3.2, -3.0), 1.2], [FROST_EXIT + Vector2(1.6, 3.2), 1.0], [Vector2(34.5, 2.6), 1.15]]:
		w.place(TreeBuilder.bush(int(ab[0].x * 13.0), ab[1], Color.WHITE if snowy else Color("#ffdcb0"), pass_leaves, snowy), ab[0])
	w.tree(Vector2(36.0, -9.0), 1.25, Color.WHITE if snowy else Color("#ffe2b8"), 0.0, pass_leaves, snowy)
	w.tree(Vector2(37.5, 5.5), 1.15, Color.WHITE if snowy else Color("#ffd6b8"), 0.0, pass_leaves, snowy)
	w.place(SetPieces.snow_mound(904, 0.7), FROST_EXIT + Vector2(2.8, 2.8), 20.0)
	w.place(SetPieces.snow_mound(905, 0.55), FROST_EXIT + Vector2(3.2, -2.8), 55.0)
	w.place(PropBuilder.lamp_post(true), Vector2(30.5, -0.6), 190.0)

	# --- 西岸古林遺蹟石環（LONG GONE 敘事密度） ---
	w.place(SetPieces.vine_colonnade(103, 4.6, 4.2, snowy), WEST_GLADE + Vector2(0.0, -3.4), 12.0)
	w.place(SetPieces.broken_pillar(104), WEST_GLADE + Vector2(-3.6, 1.8), 130.0)
	w.place(SetPieces.broken_pillar(105), WEST_GLADE + Vector2(3.4, 2.4), 250.0)
	w.place(PropBuilder.campfire(), WEST_GLADE + Vector2(0.4, 0.6))
	w.place(SetPieces.tent(Color("#9eb48c")), WEST_GLADE + Vector2(-3.8, -1.2), 36.0)
	w.place(PropBuilder.crate(0.75), WEST_GLADE + Vector2(2.4, -0.8), 18.0)
	w.place(PropBuilder.lamp_post(false), Vector2(-21.5, 3.2), 35.0)
	for gm in [WEST_GLADE + Vector2(-2.2, -2.6), WEST_GLADE + Vector2(2.8, 1.2), Vector2(-34.0, 6.5), Vector2(-31.0, -10.5)]:
		w.place(SetPieces.mushrooms(int(gm.x * 9.0 + gm.y * 5.0) + 400, true), gm)


func _river(w: GameWorld) -> void:
	var snowy := season == "winter"
	# --- 河道、雙橋與瀑布（維持既有河床矩形契約） ---
	w.place(PropBuilder.lamp_post(false), Vector2(12, -5.7))
	w.add_child(SetPieces.water_fill(Rect2(-16, -48, 28, 96), -0.4, Vector2(0.15, 0.9), Color("#123038"), Color("#2a5c60"), true, true))
	w.place(SetPieces.plank_bridge(6.4, 2.5, snowy), Vector2(-2.0, 0.0))
	w.place(SetPieces.plank_bridge(6.8, 2.5, snowy), Vector2(3.2, 14.0))
	w.place(PropBuilder.lamp_post(true), Vector2(-1.6, 15.8), 160.0)
	var fall := w.place(SetPieces.waterfall(4.6, 3.4, ground["base"]), WATERFALL)
	w.add_child(AmbientLife.splash(fall.position + (fall.get_meta("splash") as Vector3) + Vector3(0, -0.3, 0), 4.6))
	for p in [Vector2(-2.6, -3.5), Vector2(-1.2, 4.0), Vector2(1.6, 11.0), Vector2(-9.4, -18.0), Vector2(-5.5, -10.5), Vector2(5.2, 18.5)]:
		w.place(PropBuilder.rock(int(p.x * 7.0 + p.y * 13.0) + 99, 1.2), p, 0.0, -0.5)


## 回村門背後沿河直達小瀑布，讓柵欄缺口對準上游的土徑。
func _river_bend(w: GameWorld) -> void:
	var snowy := season == "winter"
	w.place(SetPieces.braced_fence(3.0, snowy), Vector2(-4.96, -17.67), -55)
	w.place(SetPieces.braced_fence(4.5, snowy, ground), Vector2(0.05, -18.85), 4)
	w.place(SetPieces.braced_fence(3.15, snowy, ground), Vector2(3.94, -18.65), -16)
	w.place(SetPieces.braced_fence(1.72, snowy), Vector2(-3.61, -13.98), -62)
	w.place(PropBuilder.lamp_post(false), Vector2(-4.35, -15.88), 155)
	w.place(SetPieces.fallen_log(3.2, snowy), Vector2(-12.74, -18.5), -73)
	season_tree(w, Vector2(-11.4, -13.8), 1.15, Color("#cfe8c0"))
	w.conifer(Vector2(-2.5, -23.6), 1.06, Color("#a0c088"), snowy)
	w.conifer(Vector2(-6.74, -25.2), 0.87, Color("#a0c088"), snowy, 3.65)
	w.place(TownPieces.ivy(1.65, 2.85, 57), Vector2(-6.8, -23.23))
	w.place(SetPieces.fallen_log(1.45, snowy), Vector2(2.97, -15.31), -23)
	for point: Vector2 in [Vector2(-7.0, -22.6), Vector2(-5.56, -17.95), Vector2(0.3, -19.67),
			Vector2(5.65, -17.85), Vector2(-10.55, -15.8), Vector2(-12.9, -22.7)]:
		w.place(TreeBuilder.bush(hash(point), 0.96, TownPieces.leaf_tint, TownPieces.leaf_tex, snowy), point)
	for point: Vector2 in [Vector2(-12.64, -22.4), Vector2(-7.62, -22.8), Vector2(-6.17, -23.1)]:
		w.place(PropBuilder.rock(hash(point), 1.85), point, 0, -0.27)
	if not snowy:
		for bed: Vector2 in [Vector2(-4.05, -16.68), Vector2(-1.5, -18.1), Vector2(0.76, -17.76), Vector2(1.4, -14.99)]:
			for i in 9:
				var p := bed + Vector2.from_angle(2.4 * i) * (0.09 * i)
				if can_grow(p):
					w.flower_spots.append(w.v3(p))
	for edge: Vector2 in [Vector2(-11.74, -21), Vector2(-7.31, -20.4), Vector2(-10.76, -17.85),
			Vector2(-5.31, -16.1), Vector2(-4.32, -13.1), Vector2(-7.72, -11.5),
			Vector2(-3.72, -2.65), Vector2(-0.34, 4.75), Vector2(3.68, 11.32), Vector2(7.66, 19.4)]:
		w.place(SetPieces.reed_bed(hash(edge), grass_tints[1], snowy), edge, 0, -0.4)
	butterfly_home(w, RIVER_BEND + Vector2(-2.6, -0.8), 0.0)


func _trees(w: GameWorld) -> void:
	# --- 全區森林與植被分布（覆蓋擴大後的 88×50 範圍） ---
	var spots: Array[Vector2] = []
	var tries := 0
	var tints := [Color("#ffffff"), Color("#e0f0b0"), Color("#f0e69a"), Color("#cfe8c0")]
	while spots.size() < 38 and tries < 6000:
		tries += 1
		var p := Vector2(w.rng.randf_range(-46, 46), w.rng.randf_range(-26, 26))
		if not can_grow(p) or path_info(p).x < 4.0 or near_void(p, 2.5):
			continue
		if p.y > 2.5 and p.y < 12.0 and absf(p.x - 4.0) < 11.5:
			continue
		if p.distance_to(CAMP) < 5.5 or p.distance_to(SHRINE) < 5.0 or p.distance_to(WEST_GLADE) < 5.2 or p.distance_to(FROST_EXIT) < 5.5 or p.distance_to(NEXUS_EXIT) < 5.5 or p.distance_to(ARCH_POS) < 4.6:
			continue
		var ok := true
		for q in spots:
			if p.distance_to(q) < 4.8:
				ok = false
		if not ok:
			continue
		spots.append(p)
		# 保留抽樣間距與亂數序列，只將回村門前那棵樹移到河邊，讓開門面。
		if Rect2(2, -6, 2, 2).has_point(p):
			p = Vector2(1.1, -4.25)
		# 河邊和回村路先開花，林地深處保留嫩綠樹冠。
		var blossom := absf(p.x) < 10 or p.distance_to(SHRINE) < 11 or (p.x < 28 and spots.size() % 3 == 0)
		season_tree(w, p, w.rng.randf_range(0.95, 1.45), tints[spots.size() % tints.size()], blossom)


func _understory(w: GameWorld) -> void:
	var snowy := season == "winter"
	# 保留整片森林的抽樣結果，把遮住古石環的針葉樹移到環後。
	var by_arch: Array[Node3D] = []
	var by_river: Array[Node3D] = []
	w.scatter(22, Rect2(-47, -27, 94, 54), func(rng: RandomNumberGenerator, p: Vector2) -> Node3D:
		if absf(p.x) < 20.0 and p.y > -14.0 and p.y < 16.0:
			return null
		var pine := TreeBuilder.conifer(rng.randi(), rng.randf_range(1.1, 1.65), Color("#a0c088"), snowy)
		if p.distance_to(WEST_GLADE + Vector2(0, -3.4)) < 3.5:
			by_arch.append(pine)
		if p.distance_to(RIVER_BEND + Vector2(0, -4.5)) < 2.4:
			by_river.append(pine)
		return pine)
	for pine in by_arch:
		pine.position.z -= 4.6
	# 樹冠退到瀑布旁，留一條天光照到木柵缺口。
	for pine in by_river:
		pine.position.x -= 12.3
	w.scatter(74, Rect2(-47, -27, 94, 54), func(rng: RandomNumberGenerator, _p: Vector2) -> Node3D:
		# 各季使用相同次數的亂數，避免下一批石頭和樹幹跟著移位。
		return TreeBuilder.bush(rng.randi(), rng.randf_range(0.8, 1.4),
			TownPieces.leaf_tint.lerp(Color.WHITE, rng.randf() * 0.65), TownPieces.leaf_tex, snowy))
	w.scatter(32, Rect2(-47, -27, 94, 54), func(rng: RandomNumberGenerator, _p: Vector2) -> Node3D:
		return PropBuilder.rock(rng.randi(), rng.randf_range(0.8, 1.6)))
	w.scatter(34, Rect2(-44, -24, 88, 48), func(rng: RandomNumberGenerator, _p: Vector2) -> Node3D:
		return SetPieces.mushrooms(rng.randi(), rng.randf() < 0.38))


func _shrine(w: GameWorld) -> void:
	var snowy := season == "winter"
	for bank: Vector2 in [Vector2(-5.4, 3.2), Vector2(-6.7, -4.4), Vector2(1.1, -5.8), Vector2(7.5, 16.2), Vector2(9.6, 18.3)]:
		if snowy:
			w.place(SetPieces.snow_mound(int(bank.x * 77), 0.8), bank)
		else:
			w.place(TreeBuilder.bush(int(bank.x * 77), 0.85, TownPieces.leaf_tint, TownPieces.leaf_tex), bank)
	w.place(SetPieces.fallen_log(3.2, snowy), Vector2(6.5, -4.5), 28.0)
	w.place(SetPieces.fallen_log(2.6, snowy), Vector2(-9.5, 5.0), -40.0)
	w.place(SetPieces.fallen_log(3.6, snowy), Vector2(16.5, 4.0), 75.0)
	w.place(SetPieces.fallen_log(3.4, snowy), Vector2(-33.5, 8.5), 22.0)
	w.place(SetPieces.fallen_log(3.0, snowy), Vector2(27.0, 11.5), -32.0)
	w.place(SetPieces.ruin_arch(snowy), SHRINE + Vector2(0, -1.85), -8.0)
	w.place(SetPieces.corbel_arch(3.6, 3.8, snowy), NEXUS_EXIT + Vector2(0, -0.8))
	w.place(SetPieces.archstone(WorldRoutes.ARCH_FOREST, archstones_open.get(WorldRoutes.ARCH_FOREST, false)), ARCH_POS, 16.0)
	var row_center := ALTAR_ROW_START + Vector2((ALTAR_ORDER.size() - 1) * ALTAR_SPACING * 0.5, 0)
	w.place(SetPieces.element_altar_base(ALTAR_ORDER.size() * ALTAR_SPACING), row_center)
	for element: int in element_altars:
		w.place(SetPieces.element_altar(element), element_altars[element] - ALTAR_STAND_OFFSET)
	var gate: Vector2 = interactions["to_village"]
	var approach := gate.direction_to(element_altars[ALTAR_ORDER.front()])
	w.place(SetPieces.waygate(), gate, rad_to_deg(atan2(approach.x, approach.y)))
	TownPieces.waygate_shrubs(w, gate, approach)
	w.place(SetPieces.tent(Color("#c9b48a")), CAMP + Vector2(2.4, 1.2), -28.0)
	w.place(PropBuilder.campfire(), CAMP + Vector2(-1.0, -0.6))
	w.place(PropBuilder.crate(0.7), CAMP + Vector2(1.0, -2.4), 20.0)
	w.place(PropBuilder.barrel(), CAMP + Vector2(1.9, -2.0))
	w.place(PropBuilder.lamp_post(true), Vector2(1.9, 1.7), 200.0)
	w.place(PropBuilder.lamp_post(true), Vector2(-5.9, -1.7), 20.0)
	w.place(PropBuilder.fence(4.0), Vector2(3.4, 5.0), 78.0)
	for h in [Vector2(5.0, -3.0), Vector2(-8.0, 3.0), Vector2(12.0, 2.0), Vector2(2.0, 8.0), Vector2(-14.0, -4.0), Vector2(16.0, -7.0), Vector2(-4.5, -8.5), Vector2(20.0, 3.0), Vector2(-26.0, -2.0), Vector2(31.0, 3.0), Vector2(6.0, 15.0)]:
		butterfly_home(w, h, 0.0)
