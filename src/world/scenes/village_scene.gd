extends SceneDef
## 村莊：石板路、木屋、花草地、池塘、井、營火。第一個做出來的場景，其他場景的風格以它為準。

## 西出口的路面節點、門柱與互動共用中心。西側碰撞邊界在 x = -38。
const WEST_GATE := Vector2(-36.0, 2.2)

var lamps := [
	Vector2(-6.5, -0.4), Vector2(4.3, -0.6), Vector2(11.6, -0.8),
	Vector2(-16.0, 1.2), Vector2(3.9, 6.6), Vector2(21.0, 1.0),
	Vector2(-26.5, 2.8), Vector2(29.5, -0.6), Vector2(3.4, 16.5),
]
## 木骨架房屋：houses 的索引 → [灰泥牆色, 屋頂色]。其餘維持原木屋。
const ROOF_ORANGE := Color("#b8683c")
const ROOF_TEAL := Color("#3f7f86")
const TIMBER_HOUSES := {
	1: [Color("#f4ead2"), ROOF_ORANGE],
	3: [Color("#eec4b0"), SceneDef.ROOF_SLATE],
	4: [Color("#d8e6b8"), SceneDef.ROOF_BROWN],
	5: [Color("#f2e0a8"), ROOF_TEAL],
	7: [Color("#f4ead2"), ROOF_TEAL],
	9: [Color("#f0d0bc"), ROOF_ORANGE],
	11: [Color("#f2e0a8"), ROOF_ORANGE],
	12: [Color("#f4ead2"), ROOF_TEAL],
}
## 鋪面與城牆的佔地：不長草。城鎮裝飾在 populate 最後才登記，所以不影響前面灌木的亂數位置。
var _paved: Array[Rect2] = []

var trees := [
	{"p": Vector2(-20.0, -4.5), "s": 1.35, "tint": Color("#ffffff")},
	{"p": Vector2(21.5, -5.5), "s": 1.25, "tint": Color("#e8f0b0")},
	{"p": Vector2(-11.5, 6.5), "s": 1.15, "tint": Color("#f4e89a")},
	{"p": Vector2(-24.0, 11.0), "s": 1.2, "tint": Color("#ffffff")},
	{"p": Vector2(10.5, 6.5), "s": 1.0, "tint": Color("#e2f0a8")},
	{"p": Vector2(18.0, 11.5), "s": 1.2, "tint": Color("#ffffff")},
	{"p": Vector2(-14.5, -14.0), "s": 1.1, "tint": Color("#dfeeb0")},
	{"p": Vector2(-2.0, -15.5), "s": 1.0, "tint": Color("#ffffff")},
	{"p": Vector2(9.0, -14.5), "s": 1.15, "tint": Color("#f0e090")},
	{"p": Vector2(20.5, -13.0), "s": 1.0, "tint": Color("#ffffff")},
	{"p": Vector2(23.4, 5.6), "s": 1.3, "tint": Color("#e8f0b0")},
	{"p": Vector2(-41.8, -2.2), "s": 1.3, "tint": Color("#ffffff")},
	{"p": Vector2(-12.0, 13.5), "s": 0.9, "tint": Color("#ffd98a")},
	{"p": Vector2(12.5, 16.0), "s": 1.0, "tint": Color("#ffffff")},
	{"p": Vector2(-31.0, 14.5), "s": 1.25, "tint": Color("#e8f0b0")},
	{"p": Vector2(-23.0, -15.5), "s": 1.15, "tint": Color("#ffffff")},
	{"p": Vector2(31.5, -14.5), "s": 1.2, "tint": Color("#f0e090")},
	{"p": Vector2(36.0, 7.8), "s": 1.3, "tint": Color("#ffffff")},
	{"p": Vector2(-4.5, 20.5), "s": 1.15, "tint": Color("#e2f0a8")},
	{"p": Vector2(22.5, 19.5), "s": 1.2, "tint": Color("#ffd98a")},
]


func _init() -> void:
	id = "village"
	title = "村莊"
	supports_seasons = true
	world_size = 120.0
	play_half = Vector2(38.0, 28.0)
	player_start = Vector3(0.6, 0.0, -1.2)
	interactions = {"to_altar": WEST_GATE, "go_market": Vector2(36.6, 1)}
	river_side = 1
	river_crossing("go_plaza", 4.0)
	# 開場 60 秒無字環境引導：沿西行石板路旁設熄滅引路火盆、積水窪與村口蔓延的魔晶霜蝕（完全避開道路中心與四季靜態碰撞）。
	env_props = [
		{"kind": "brazier", "pos": Vector2(2.4, 0.2), "lit": false},
		{"kind": "puddle", "pos": Vector2(4.2, -1.2), "radius": 1.25, "spawn_mesh": true},
		{"kind": "brazier", "pos": Vector2(-8.4, -0.4), "lit": false},
		{"kind": "frost_crystal", "pos": Vector2(-28.8, 4.4)},
		{"kind": "frost_crystal", "pos": Vector2(-33.4, 4.8)},
	]
	paths = [
		{"pts": [Vector2(-52, 3.2), WEST_GATE, Vector2(-24, 1.6), Vector2(-13, -1.6), Vector2(-2, -3.0), Vector2(7, -2.5), Vector2(15, -3.0), Vector2(24, 0.0), Vector2(34, 0.8), Vector2(52, 2.0)], "width": 2.8},
		{"pts": [Vector2(1.0, -2.8), Vector2(3.0, 2.0), Vector2(1.6, 8.0), Vector2(5.0, 14.0), Vector2(4.2, 21.0), Vector2(4.0, 32.0)], "width": 2.0},
		{"pts": [Vector2(-16.0, 15.5), Vector2(4.6, 16.5), Vector2(25.0, 14.5), Vector2(33.0, 1.0)], "width": 1.8},
	]
	dirt_spots = [
		{"c": Vector2(6.2, 1.3), "r": 2.0},
		{"c": Vector2(-8.0, 3.2), "r": 1.6},
		{"c": Vector2(10.8, 3.4), "r": 1.5},
		{"c": Vector2(28.5, 6.2), "r": 2.2},
		{"c": Vector2(-27.5, 8.4), "r": 1.8},
	]
	houses = [
		# Q 版建築每層約 1.6 公尺，門高 1.5 公尺。
		{"pos": Vector2(-10.5, -7.2), "rot": 6.0, "w": 4.6, "d": 3.8, "base_h": 1.7, "wall_h": 1.6, "roof_h": 1.9, "gable_front": false, "cols": 2, "floors": 1, "roof_tint": ROOF_BROWN, "seed": 1},
		{"pos": Vector2(-3.0, -7.8), "rot": 0.0, "w": 5.4, "d": 4.6, "base_h": 1.8, "wall_h": 3.2, "roof_h": 2.6, "gable_front": true, "cols": 3, "floors": 2, "roof_tint": ROOF_DARK, "seed": 2},
		{"pos": Vector2(4.6, -7.4), "rot": -4.0, "w": 4.8, "d": 4.0, "base_h": 1.8, "wall_h": 1.7, "roof_h": 2.3, "gable_front": true, "cols": 2, "floors": 1, "roof_tint": ROOF_SLATE, "seed": 3},
		{"pos": Vector2(11.8, -8.0), "rot": -9.0, "w": 4.4, "d": 3.8, "base_h": 1.7, "wall_h": 1.6, "roof_h": 1.9, "gable_front": false, "cols": 2, "floors": 1, "roof_tint": ROOF_RED, "seed": 4},
		{"pos": Vector2(19.0, -7.0), "rot": -16.0, "w": 4.6, "d": 3.8, "base_h": 1.7, "wall_h": 3.2, "roof_h": 2.2, "gable_front": true, "cols": 2, "floors": 2, "roof_tint": ROOF_BROWN, "seed": 12},
		{"pos": Vector2(-18.5, -6.0), "rot": 12.0, "w": 4.4, "d": 3.8, "base_h": 1.7, "wall_h": 1.6, "roof_h": 2.1, "gable_front": true, "cols": 2, "floors": 1, "roof_tint": ROOF_SLATE, "seed": 13},
		# 後排，主要是填景深
		{"pos": Vector2(-15.5, -14.5), "rot": 8.0, "w": 4.6, "d": 3.8, "base_h": 1.7, "wall_h": 1.7, "roof_h": 2.1, "gable_front": true, "cols": 2, "floors": 1, "roof_tint": ROOF_RED, "seed": 5},
		{"pos": Vector2(-7.5, -15.5), "rot": 0.0, "w": 5.2, "d": 4.2, "base_h": 1.8, "wall_h": 3.2, "roof_h": 2.4, "gable_front": false, "cols": 3, "floors": 2, "roof_tint": ROOF_BROWN, "seed": 6},
		{"pos": Vector2(1.0, -15.0), "rot": -3.0, "w": 4.6, "d": 3.8, "base_h": 1.7, "wall_h": 1.7, "roof_h": 2.1, "gable_front": true, "cols": 2, "floors": 1, "roof_tint": ROOF_RED, "seed": 7},
		{"pos": Vector2(8.5, -15.5), "rot": -6.0, "w": 5.0, "d": 4.2, "base_h": 1.8, "wall_h": 3.2, "roof_h": 2.4, "gable_front": true, "cols": 2, "floors": 2, "roof_tint": ROOF_DARK, "seed": 8},
		{"pos": Vector2(16.5, -15.0), "rot": -12.0, "w": 4.4, "d": 3.8, "base_h": 1.7, "wall_h": 1.6, "roof_h": 1.9, "gable_front": false, "cols": 2, "floors": 1, "roof_tint": ROOF_SLATE, "seed": 9},
		# 擴建東翼工匠街與西翼外廓農舍（嚴守 A11 樓高比例）
		{"pos": Vector2(27.2, -5.8), "rot": -8.0, "w": 4.8, "d": 4.0, "base_h": 1.8, "wall_h": 3.2, "roof_h": 2.4, "gable_front": true, "cols": 2, "floors": 2, "roof_tint": ROOF_BROWN, "seed": 14},
		{"pos": Vector2(34.2, -5.2), "rot": -14.0, "w": 4.4, "d": 3.8, "base_h": 1.7, "wall_h": 1.6, "roof_h": 2.0, "gable_front": false, "cols": 2, "floors": 1, "roof_tint": ROOF_SLATE, "seed": 15},
		{"pos": Vector2(25.5, -14.8), "rot": -6.0, "w": 4.8, "d": 4.0, "base_h": 1.8, "wall_h": 1.7, "roof_h": 2.1, "gable_front": true, "cols": 2, "floors": 1, "roof_tint": ROOF_RED, "seed": 16},
		{"pos": Vector2(-28.0, 8.2), "rot": 14.0, "w": 4.4, "d": 3.8, "base_h": 1.7, "wall_h": 1.6, "roof_h": 2.0, "gable_front": true, "cols": 2, "floors": 1, "roof_tint": ROOF_BROWN, "seed": 17},
		# 小棚子
		{"pos": Vector2(8.6, 5.2), "rot": 12.0, "w": 2.2, "d": 1.8, "base_h": 0.25, "wall_h": 1.35, "roof_h": 0.8, "gable_front": false, "cols": 0, "floors": 0, "roof_tint": ROOF_BROWN, "shed": true, "seed": 10},
		{"pos": Vector2(-18.5, 4.0), "rot": -10.0, "w": 2.4, "d": 1.8, "base_h": 0.25, "wall_h": 1.35, "roof_h": 0.8, "gable_front": true, "cols": 0, "floors": 0, "roof_tint": ROOF_DARK, "shed": true, "seed": 11},
		{"pos": Vector2(32.5, 7.8), "rot": 18.0, "w": 2.4, "d": 1.8, "base_h": 0.25, "wall_h": 1.35, "roof_h": 0.8, "gable_front": true, "cols": 0, "floors": 0, "roof_tint": ROOF_BROWN, "shed": true, "seed": 18},
	]
	grass_count = 68000
	flower_count = 11000
	ponds = [
		Rect2(-8.5, 6.0, 5.5, 3.5),
		Rect2(-7.5, 5.25, 3.5, 5.0),
		Rect2(-9.25, 7.0, 1.5, 1.75),
	]
	for i: int in TIMBER_HOUSES:
		houses[i]["plaster"] = TIMBER_HOUSES[i][0]
		houses[i]["roof_tint"] = TIMBER_HOUSES[i][1]


func apply_season(season_name: String) -> void:
	super.apply_season(season_name)
	match season:
		"spring":
			ground = {
				"base": "grass_ground_spring", "base_tint": Color("#e4f5c8"),
				"dirt": "dirt", "dirt_tint": Color("#f4e8d8"),
				"path": "cobble", "path_tint": Color("#f6f2eb"),
				"side": "stone_wall", "side_tint": Color("#aca89a"),
			}
			grass_atlas = "grass_tuft"
			grass_count = 72000
			grass_tints = [Color("#8ed870"), Color("#caf29a"), Color("#f0f2a8")]
			flower_atlas = "flowers_spring"
			flower_count = 17500
			backdrop = {
				"kind": "terraces", "cliff_tint": Color("#aca89a"),
				"top": "grass_ground_spring", "tree_tint_a": Color("#b2da96"),
				"tree_tint_b": Color("#80b27c"), "snow": false,
			}
			ambient = {
				"dust": true, "fireflies": true, "clouds": true, "birds": 6, "snow": false,
				"petals": true,
				"leaf_ramp": [Color("#ffd4e4"), Color("#fff0f6"), Color("#f29cb8")],
				"leaf_amount": 20,
			}
		"autumn":
			ground = {
				"base": "grass_ground_autumn", "base_tint": Color("#f4e6c6"),
				"dirt": "dirt", "dirt_tint": Color("#d8b694"),
				"path": "cobble", "path_tint": Color("#eae0cc"),
				"side": "stone_wall", "side_tint": Color("#9c8f7e"),
			}
			grass_atlas = "grass_tuft_autumn"
			grass_count = 56000
			grass_tints = [Color("#f0d8a0"), Color("#e8be76"), Color("#d69254")]
			flower_atlas = "flowers_autumn"
			flower_count = 3800
			backdrop = {
				"kind": "terraces", "cliff_tint": Color("#a09280"),
				"top": "grass_ground_autumn", "tree_tint_a": Color("#b4a460"),
				"tree_tint_b": Color("#807c4a"), "snow": false,
			}
			ambient = {
				"dust": true, "fireflies": false, "clouds": true, "birds": 5, "snow": false,
				"leaf_ramp": [Color("#d9442a"), Color("#f0882e"), Color("#f6c648")],
				"leaf_amount": 22,
			}
		"winter":
			ground = {
				"base": "snow", "base_tint": Color.WHITE,
				"dirt": "snow", "dirt_tint": Color("#c4d2e8"),
				"path": "cobble", "path_tint": Color("#cad5e8"),
				"side": "stone_wall", "side_tint": Color("#8e9ab4"),
				"base_roughness": 0.8,
			}
			grass_atlas = "grass_tuft_frost"
			grass_count = 16000
			grass_tints = [Color("#f2efe6"), Color("#ffffff"), Color("#f6eed8")]
			flower_count = 0
			var snowy_houses: Array = []
			for h: Dictionary in houses:
				var copy := h.duplicate()
				copy["roof_tint"] = ROOF_SNOW
				copy["snow"] = true
				snowy_houses.append(copy)
			houses = snowy_houses
			backdrop = {
				"kind": "terraces", "cliff_tint": Color("#aeb8cc"),
				"top": "snow", "tree_tint_a": Color("#8fb09a"),
				"tree_tint_b": Color("#6a8f86"), "snow": true,
			}
			ambient = {"dust": false, "fireflies": false, "clouds": true, "birds": 3, "snow": true}


func populate(w: GameWorld) -> void:
	TownPieces.street_gate(w, "go_market", 90.0)
	w.place(SetPieces.waygate(), interactions["to_altar"], 62.0)
	var autumn_tints := [Color("#ffdad0"), Color("#ffe8c0"), Color("#fff0b0"), Color("#f0c098")]
	var spring_blossom_tints := [Color("#ffffff"), Color("#ffeef4"), Color("#ffdce8")]
	for i in trees.size():
		var t: Dictionary = trees[i]
		match season:
			"spring":
				if i % 2 == 0 or i == 5 or i == 12:
					w.tree(t["p"], t["s"], spring_blossom_tints[i % spring_blossom_tints.size()], 0.0, "leaves_blossom")
				else:
					w.tree(t["p"], t["s"], Color("#dcf4a8").lerp(Color.WHITE, 0.35), 0.0, "leaves")
			"autumn":
				w.tree(t["p"], t["s"], autumn_tints[i % autumn_tints.size()], 0.0, "leaves_autumn")
			"winter":
				w.tree(t["p"], t["s"], Color("#dce8f2"), 0.0, "leaves_winter", true)
			_:
				w.tree(t["p"], t["s"], t["tint"])
	# 季節只換既有樹木外觀，不能在玩家站位突然新增樹幹碰撞。
	w.scatter(46, Rect2(-34, -21, 68, 43), _small_thing)
	if season == "winter":
		var shared_rng_state := w.rng.state
		w.scatter(14, Rect2(-30, -18, 60, 38), func(rng: RandomNumberGenerator, _p: Vector2) -> Node3D:
			return SetPieces.snow_mound(rng.randi(), rng.randf_range(0.65, 1.15)))
		w.rng.state = shared_rng_state
	for i in lamps.size():
		w.place(PropBuilder.lamp_post(i < 3), lamps[i], w.rng.randf() * 360.0)
	w.add_child(PropBuilder.pond(ponds))
	w.place(PropBuilder.well(), Vector2(-8.0, 3.2), 12.0)
	w.place(PropBuilder.log_pile(), Vector2(10.8, 3.4), 70.0)
	w.place(PropBuilder.campfire(), Vector2(6.2, 1.3))
	w.place(PropBuilder.crate(0.8), Vector2(10.6, -5.2), 8.0)
	w.place(PropBuilder.crate(0.6), Vector2(11.3, -4.7), 30.0)
	w.place(PropBuilder.barrel(), Vector2(3.0, -5.6))
	w.place(PropBuilder.barrel(), Vector2(-7.4, -4.9), 20.0)
	w.place(PropBuilder.crate(0.7), Vector2(-15.2, -5.0), 15.0)
	w.place(PropBuilder.fence(6.0), Vector2(-15.5, 8.6), 82.0)
	w.place(PropBuilder.fence(7.5), Vector2(13.5, 7.6), 8.0)
	w.place(PropBuilder.fence(6.0), Vector2(22.5, -2.8), -22.0)
	w.place(PropBuilder.fence(4.5), Vector2(-5.5, 12.6), -6.0)
	if season != "winter":
		var butterfly_pts := [Vector2(-3.5, 2.5), Vector2(6.0, 1.5), Vector2(-9.5, -0.5), Vector2(8.5, 9.0), Vector2(-1.0, 11.0), Vector2(14.0, 1.5), Vector2(-15.0, 11.5), Vector2(0.5, 5.5), Vector2(17.0, -1.5), Vector2(-20.0, 1.0)]
		var count := 4 if season == "autumn" else butterfly_pts.size()
		for i in count:
			w.butterfly_homes.append(w.v3(butterfly_pts[i]))
	_town_dressing(w)


## 灌木、石頭、零星的針葉樹。
func _small_thing(rng: RandomNumberGenerator, p: Vector2) -> Node3D:
	var roll := rng.randf()
	if roll < 0.55:
		var scale_val := rng.randf_range(0.8, 1.3)
		var shade := rng.randf()
		match season:
			"spring":
				var blossom := shade < 0.55
				return TreeBuilder.bush(rng.randi(), scale_val,
					Color("#ffeef4") if blossom else Color("#d2f0a4").lerp(Color.WHITE, shade),
					"leaves_blossom" if blossom else "leaves")
			"autumn":
				return TreeBuilder.bush(rng.randi(), scale_val,
					Color("#ffe0b8").lerp(Color("#ffd0b0"), shade), "leaves_autumn")
			"winter":
				return TreeBuilder.bush(rng.randi(), clampf(scale_val, 0.8, 1.2),
					Color("#d0e0ec"), "leaves_winter", true)
			_:
				return TreeBuilder.bush(rng.randi(), scale_val, Color("#e6f0c0").lerp(Color("#ffffff"), shade))
	if roll < 0.8:
		return PropBuilder.rock(rng.randi(), rng.randf_range(0.7, 1.3))
	# 針葉樹只放在外圍，不擋住村子中央
	if absf(p.x) < 16.0 and p.y > -12.0 and p.y < 14.0:
		return null
	if season == "winter":
		return TreeBuilder.conifer(rng.randi(), rng.randf_range(1.0, 1.5), Color("#90b29e"), true)
	if season == "autumn":
		return TreeBuilder.conifer(rng.randi(), rng.randf_range(1.0, 1.5), Color("#9ca46c"))
	return TreeBuilder.conifer(rng.randi(), rng.randf_range(1.0, 1.5), Color("#a9c890"))


func can_grow(p: Vector2) -> bool:
	for rect in _paved:
		if rect.has_point(p):
			return false
	return super.can_grow(p)


## 放一個零件；花槽的花位交給 FoliageField 種花（冬天不開花）。
func _put(w: GameWorld, node: Node3D, p: Vector2, yaw_deg: float = 0.0, y: float = 0.0) -> Node3D:
	w.place(node, p, yaw_deg, y)
	if season != "winter" and node.has_meta("flower_spots"):
		for spot in node.get_meta("flower_spots"):
			w.flower_spots.append(node.transform * (spot as Vector3))
	return node


## 房屋正面牆外 out 公尺、沿牆 lx 公尺處的世界座標。
func _front(h: Dictionary, lx: float, out: float) -> Vector2:
	var r := deg_to_rad(h["rot"])
	var lz: float = h["d"] * 0.5 + out
	return (h["pos"] as Vector2) + Vector2(lx * cos(r) + lz * sin(r), -lx * sin(r) + lz * cos(r))


## 房屋右側牆（+X）外 out 公尺、沿牆 lz 公尺處的世界座標。
func _side(h: Dictionary, lz: float, out: float) -> Vector2:
	var r := deg_to_rad(h["rot"])
	var lx: float = h["w"] * 0.5 + out
	return (h["pos"] as Vector2) + Vector2(lx * cos(r) + lz * sin(r), -lx * sin(r) + lz * cos(r))


## 在兩點之間拉一串三角旗。
func _span(w: GameWorld, a: Vector2, b: Vector2, y: float, seed_value: int) -> void:
	var d := b - a
	_put(w, TownPieces.bunting(d.length(), seed_value), a, rad_to_deg(atan2(-d.y, d.x)), y)


## 城鎮裝飾：噴泉廣場、街道、露天酒館、市集與西北角的城門。全部放在既有擺設之後。
func _town_dressing(w: GameWorld) -> void:
	match season:
		"spring":
			TownPieces.set_greenery("leaves", Color("#d2f0a4"))
		"autumn":
			TownPieces.set_greenery("leaves_autumn", Color("#ffe0b8"))
		"winter":
			TownPieces.set_greenery("leaves_winter", Color("#d0e0ec"), true)
		_:
			TownPieces.set_greenery("leaves", Color("#e6f0c0"))
	_fountain_plaza(w)
	_street(w)
	_tavern_yard(w)
	_castle_gate(w)


func _fountain_plaza(w: GameWorld) -> void:
	var c := Vector2(-3.2, 1.9)
	_paved.append(Rect2(-6.5, -0.8, 6.6, 5.4))
	_put(w, TownPieces.paving(Vector2(6.4, 5.2), 1), c)
	_put(w, TownPieces.fountain(), c)
	for i in 6:
		var a := deg_to_rad(30.0 + i * 60.0)
		_put(w, TownPieces.bollard(), c + Vector2(cos(a) * 2.75, sin(a) * 2.25))
	_put(w, TownPieces.bench(), Vector2(-5.1, -0.35))
	_put(w, TownPieces.bench(), Vector2(-1.3, -0.35))
	_put(w, TownPieces.pot(1, 1.15), Vector2(-6.0, 4.1))
	_put(w, TownPieces.pot(2, 1.15), Vector2(-0.4, 4.1))
	_put(w, TownPieces.planter(1.4, 3, true), Vector2(-6.15, 1.9), 90.0)
	_put(w, TownPieces.notice_board(), Vector2(-9.6, 0.4), 10.0)


func _street(w: GameWorld) -> void:
	# 節慶柱與三角旗：沿主街北側一線、噴泉廣場北緣一線，再拉兩條跨街的
	var poles := [Vector2(-6.6, -4.6), Vector2(0.9, -4.9), Vector2(8.2, -4.8), Vector2(-6.1, -1.0), Vector2(-0.9, -0.6)]
	for i in poles.size():
		_put(w, TownPieces.festival_pole(3.3, i), poles[i])
	var lines := [[0, 1], [1, 2], [3, 4], [3, 0], [4, 1]]
	for i in lines.size():
		_span(w, poles[lines[i][0]], poles[lines[i][1]], 3.2, i * 3)
	# 前排房屋：店招、遮陽棚、盆栽、花槽、樹籬
	var signs := {0: "bakery", 2: "potion", 3: "smith", 4: "inn", 5: "item"}
	for i in 6:
		var h: Dictionary = houses[i]
		var rot: float = h["rot"]
		var base_h: float = h["base_h"]
		var hw: float = h["w"]
		if signs.has(i):
			_put(w, TownPieces.shop_sign(signs[i]), _front(h, 0.0, 0.1), rot, base_h + 0.78)
		else:
			_put(w, TownPieces.awning(1.7, Color("#c8473a"), TownPieces.CREAM), _front(h, 0.0, 0.24), rot, 1.92)
		_put(w, TownPieces.planter(0.9, 10 + i), _front(h, hw * 0.3, 0.32), rot)
		if i % 3 == 0 or i == 5:
			_put(w, TownPieces.hedge(1.4, 20 + i), _front(h, -(hw * 0.5 - 0.9), 0.5), rot)
		else:
			_put(w, TownPieces.pot(30 + i), _front(h, -1.0, 0.4), rot)
			_put(w, TownPieces.pot(40 + i, 0.8), _front(h, -1.4, 0.62), rot)
	_put(w, TownPieces.ivy(0.9, 2.9, 1), _front(houses[0], -1.8, 0.12), houses[0]["rot"])
	_put(w, TownPieces.ivy(1.0, 3.0, 2), _side(houses[2], -1.2, 0.12), houses[2]["rot"] + 90.0)
	# 市集攤位擺在房屋之間的空隙前
	_paved.append(Rect2(13.3, -5.9, 3.5, 1.6))
	_put(w, TownPieces.market_stall(Color("#f0a030"), TownPieces.CREAM, 1), Vector2(15.0, -5.05), -12.0)
	_paved.append(Rect2(-15.7, -5.2, 3.6, 1.6))
	_put(w, TownPieces.market_stall(Color("#3f9a8f"), TownPieces.CREAM, 2), Vector2(-13.9, -4.4), 8.0)
	_put(w, TownPieces.cart(0), Vector2(9.4, 0.9), 200.0)


func _tavern_yard(w: GameWorld) -> void:
	_paved.append(Rect2(13.1, 0.9, 7.8, 6.1))
	_put(w, TownPieces.paving(Vector2(7.6, 5.4), 2, Color("#e8ccb0")), Vector2(17.0, 4.2))
	_put(w, TownPieces.bar_counter(), Vector2(17.0, 2.4))
	_put(w, TownPieces.barrel_stack(), Vector2(19.4, 2.2), -10.0)
	_put(w, PropBuilder.barrel(), Vector2(14.3, 2.2), 15.0)
	_put(w, PropBuilder.crate(0.6), Vector2(13.8, 2.9), 24.0)
	_put(w, TownPieces.banner_post(Color("#4a6fc0")), Vector2(14.9, 1.4))
	_put(w, TownPieces.banner_post(Color("#b8473a")), Vector2(19.1, 1.3))
	_put(w, TownPieces.long_table(2.6, 1), Vector2(15.3, 4.3), 4.0)
	_put(w, TownPieces.long_table(2.6, 2), Vector2(18.7, 4.3), -4.0)
	_put(w, TownPieces.cafe_table(Color("#3f9a8f"), TownPieces.CREAM), Vector2(20.0, 6.0), -8.0)
	_put(w, TownPieces.bench(), Vector2(15.2, 6.3), 180.0)
	var posts := [Vector2(13.45, 6.4), Vector2(20.55, 6.4)]
	for p: Vector2 in posts:
		_put(w, TownPieces.lantern_post(2.9), p)
	_span(w, posts[0], posts[1], 2.8, 7)
	_put(w, TownPieces.pot(50, 1.1), Vector2(13.5, 4.6))
	_put(w, TownPieces.pot(51, 1.1), Vector2(20.5, 4.4))


func _castle_gate(w: GameWorld) -> void:
	var gate := Vector2(-36.3, -6.4)
	_paved.append(Rect2(-58.0, -8.4, 28.4, 4.5))
	_paved.append(Rect2(-33.2, -29.0, 1.8, 21.5))
	_paved.append(Rect2(-37.7, -5.5, 2.8, 5.9))
	_put(w, TownPieces.paving(Vector2(2.6, 5.7), 3, Color("#dcc8a8")), Vector2(gate.x, -2.55))
	_put(w, TownPieces.castle_gate(), gate)
	_put(w, TownPieces.castle_wall(17.0), Vector2(gate.x - 14.0, gate.y))
	_put(w, TownPieces.castle_wall(19.0), Vector2(-32.3, -17.2), 90.0)
	_put(w, TownPieces.ivy(1.6, 4.2, 3), Vector2(-32.9, -4.2))
	_put(w, TownPieces.ivy(3.0, 3.0, 4), Vector2(-46.0, -5.66))
	_put(w, TownPieces.banner_post(Color("#b8473a")), Vector2(-37.9, -0.3))
	_put(w, TownPieces.banner_post(Color("#b8473a")), Vector2(-34.75, -0.2))
	_outskirts_dressing(w)


## 擴建後的外圍東翼工匠市集與南側草甸步道，維持與中央同級細節密度（S11），四季碰撞一致。
func _outskirts_dressing(w: GameWorld) -> void:
	# 東翼工匠小廣場
	_paved.append(Rect2(25.2, 1.8, 6.2, 4.2))
	_put(w, TownPieces.paving(Vector2(6.0, 4.0), 4, Color("#e4d0b8")), Vector2(28.3, 3.9))
	_put(w, TownPieces.market_stall(Color("#d86048"), TownPieces.CREAM, 3), Vector2(26.8, -2.6), -8.0)
	_put(w, TownPieces.cart(1), Vector2(31.2, 3.6), 155.0)
	_put(w, TownPieces.bench(), Vector2(28.2, 5.6), 180.0)
	_put(w, TownPieces.lantern_post(2.9), Vector2(25.6, 2.2))
	_put(w, TownPieces.planter(1.2, 61, true), Vector2(30.8, 2.2), 90.0)
	_put(w, PropBuilder.crate(0.75), Vector2(33.6, -2.8), 18.0)
	_put(w, PropBuilder.barrel(), Vector2(34.5, -2.4))
	_put(w, PropBuilder.fence(6.5), Vector2(34.0, 11.5), -26.0)
	# 南側花草步道與休憩長椅
	_put(w, TownPieces.bench(), Vector2(-1.6, 14.8), 8.0)
	_put(w, TownPieces.bench(), Vector2(12.8, 14.6), -10.0)
	_put(w, TownPieces.lantern_post(2.8), Vector2(10.2, 14.8))
	_put(w, TownPieces.notice_board(), Vector2(1.8, 17.6), -6.0)
	_put(w, PropBuilder.fence(7.0), Vector2(-11.0, 18.2), 6.0)
	_put(w, PropBuilder.fence(7.0), Vector2(19.5, 17.8), -12.0)
	# 西翼農舍庭院細節與引導玩家走向西村口傳送門的紫晶路標石堆（不新增碰撞，保持四季一致）
	_put(w, PropBuilder.log_pile(), Vector2(-31.6, 7.6), 40.0)
	_put(w, PropBuilder.barrel(), Vector2(-25.4, 9.6))
	_put(w, PropBuilder.crate(0.65), Vector2(-24.6, 9.9), 22.0)
	_put(w, PropBuilder.fence(6.0), Vector2(-28.5, 13.4), 10.0)
	var waystones := [Vector2(-7.8, -3.9), Vector2(-18.4, 0.2), Vector2(-27.6, 0.2)]
	for idx in waystones.size():
		_put(w, SetPieces.cairn(80 + idx), waystones[idx])
		_put(w, SetPieces.crystals(180 + idx, Color("#b884ff"), 0.45), waystones[idx] + Vector2(0.0, 0.22))
