extends SceneDef
## 地下城大廳（擴建版 62m × 36m）：宏偉地下聖堂，縱橫三條反光水渠與五座石橋、
## 雙排高聳石柱廊、西翼石棺墓室、東翼咬合銅齒輪機關迴廊、中央天光水晶祭壇與北牆正門。

const HALL := Vector2(32.0, 19.0)
const CRYPT_DOOR := Vector2(-29.2, -1.0)
const MOSS := [
	{"c": Vector2(-24.0, 12.5), "r": 3.0}, {"c": Vector2(24.5, -13.0), "r": 2.8},
	{"c": Vector2(-23.5, -13.5), "r": 2.6}, {"c": Vector2(25.5, 13.0), "r": 3.0},
	{"c": Vector2(8.0, 12.5), "r": 2.2}, {"c": Vector2(-15.5, 0.5), "r": 2.2},
	{"c": Vector2(18.5, -1.5), "r": 2.0},
]


func _init() -> void:
	id = "dungeon"
	title = "地下城大廳"
	define_shortcut(WorldRoutes.LIFT, Vector2(16, 8))
	player_start = Vector3(0.0, 0.0, 1.2)
	interactions = {"go_cavern_entry": Vector2(0.0, 16.0), "go_lava_mine": Vector2(0.0, -16.8), "go_sunken_crypt": CRYPT_DOOR}
	entry_directions["go_sunken_crypt"] = Vector2.RIGHT
	env_props = [
		{"kind": "puddle", "pos": Vector2(-17.5, -5.5), "radius": 1.45, "spawn_mesh": true},
		{"kind": "crate", "pos": Vector2(-21.0, -4.2)},
		{"kind": "brazier", "pos": Vector2(19.5, -3.5), "lit": false},
	]
	encounters = [
		{"kind": "mire_slime", "pos": Vector2(-17.2, -5.8), "level": 10, "facing": Vector2.RIGHT},
		{"kind": "stone_golem", "pos": Vector2(-20.5, -7.5), "level": 11, "facing": Vector2.DOWN},
		{"kind": "ember_sentinel", "pos": Vector2(17.8, -6.7), "level": 11, "facing": Vector2.DOWN},
	]
	play_half = Vector2(31.0, 18.0)
	paths = [
		{"pts": [Vector2(0, HALL.y), Vector2(0, -HALL.y)], "width": 3.4},
		{"pts": [Vector2(-32, -1), Vector2(32, -1)], "width": 2.4},
		{"pts": [Vector2(-26, 11.5), Vector2(26, 11.5)], "width": 2.0},
		{"pts": [Vector2(-24, -12), Vector2(24, -12)], "width": 2.0},
	]
	dirt_spots = MOSS
	bridges = [
		Rect2(-1.8, 2.5, 3.6, 3.0),
		Rect2(17.5, 2.5, 3.2, 3.0),
		Rect2(-20.5, 2.5, 3.2, 3.0),
		Rect2(-10.5, -13.2, 3.2, 2.4),
		Rect2(13.5, -2.2, 3.2, 2.4),
	]
	ground = {
		"base": "flagstone", "base_tint": Color.WHITE,
		"dirt": "flagstone", "dirt_tint": Color("#9fb08e"),
		"path": "brick", "path_tint": Color("#c8a8a0"),
		"side": "brick", "side_tint": Color("#9a8e98"),
		"path_roughness": 0.82, "base_roughness": 0.78,
	}
	grass_count = 4800
	flower_count = 90
	grass_tints = [Color("#6f9a6a"), Color("#8fb480"), Color("#a8b070")]
	outer_ground = false
	backdrop = {"kind": "walls", "wall": "brick", "wall_tint": Color("#a89ca4"), "height": 9.5, "skylight": Rect2(-3.5, -10.5, 7.0, 5.5)}
	ambient = {"dust": true, "fireflies": false, "clouds": false, "birds": 5, "bird_height": Vector2(4.8, 7.5), "bird_tint": Color("#2a2430"), "bird_orbit": 0.7, "snow": false}


func is_void(p: Vector2) -> bool:
	if super.is_void(p) or absf(p.x) > HALL.x or absf(p.y) > HALL.y:
		return true
	# 東西向主水渠
	if p.y > 3.0 and p.y < 5.0:
		return true
	# 西側與東側南北向副水渠
	if p.x > -10.0 and p.x < -8.0 and p.y < 3.0:
		return true
	if p.x > 14.0 and p.x < 16.0 and p.y < 3.0:
		return true
	return false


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
	var deep := Color("#143e4c")
	var shallow := Color("#2e7a86")
	# 主水位保持 -0.3m 共用單一平面鏡像反射
	w.add_child(SetPieces.water_fill(Rect2(-32, 3, 64, 2), -0.3, Vector2(0.5, 0.0), deep, shallow))
	w.add_child(SetPieces.water_fill(Rect2(-10, -19, 2, 22), -0.3, Vector2(0.0, 0.5), deep, shallow))
	w.add_child(SetPieces.water_fill(Rect2(14, -19, 2, 22), -0.3, Vector2(0.0, 0.5), deep, shallow))
	w.place(SetPieces.stone_bridge(2.8, 3.4), Vector2(0.0, 4.0), 90.0)
	w.place(SetPieces.stone_bridge(2.8, 3.0), Vector2(19.1, 4.0), 90.0)
	w.place(SetPieces.stone_bridge(2.8, 3.0), Vector2(-18.9, 4.0), 90.0)
	w.place(SetPieces.stone_bridge(2.8, 2.4), Vector2(-9.0, -12.0))
	w.place(SetPieces.stone_bridge(2.8, 2.4), Vector2(15.0, -1.0))

	# 後排雙列完整高石柱，前排（靠鏡頭側）斷柱框景不遮擋角色
	for x in [-24.0, -14.5, -5.0, 5.0, 11.5, 24.0]:
		w.place(SetPieces.pillar(7.4), Vector2(x, -14.2))
	for x in [-22.0, 22.0]:
		w.place(SetPieces.pillar(7.0), Vector2(x, -4.8))
	w.place(SetPieces.broken_pillar(1), Vector2(-22.5, 14.5), 20.0)
	w.place(SetPieces.broken_pillar(2), Vector2(6.5, 14.8), 200.0)
	w.place(SetPieces.broken_pillar(3), Vector2(23.0, 14.2), 110.0)
	w.place(SetPieces.broken_pillar(4), Vector2(-12.5, 8.2), 65.0)
	w.place(SetPieces.broken_pillar(5), Vector2(11.6, 8.4), 145.0)

	# 中央天光水晶祭壇與暖火盆陣列
	w.place(SetPieces.dais(4.6), Vector2(0.0, -5.2))
	w.place(SetPieces.crystals(81, Color("#9fe8ff"), 1.35), Vector2(0.0, -5.2), 0.0, 1.54)
	w.place(SetPieces.brazier(), Vector2(-3.8, -2.4))
	w.place(SetPieces.brazier(), Vector2(3.8, -2.4))
	w.place(SetPieces.brazier(), Vector2(-13.5, 1.2))
	w.place(SetPieces.brazier(), Vector2(11.5, 1.0))
	w.place(SetPieces.brazier(), Vector2(-23.0, 7.8))
	w.place(SetPieces.brazier(), Vector2(23.5, 7.8))
	for x in [-26.0, -16.5, -3.2, 3.2, 18.0, 26.5]:
		w.place(SetPieces.wall_torch(), Vector2(x, -HALL.y), 0.0, 3.2)
	w.place(SetPieces.banner(Color("#8a2a38"), 3.4), Vector2(-7.5, -HALL.y), 0.0, 7.8)
	w.place(SetPieces.banner(Color("#2a6a78"), 3.4), Vector2(7.5, -HALL.y), 0.0, 7.8)
	w.place(SetPieces.banner(Color("#8a2a38"), 3.0), Vector2(-20.5, -HALL.y), 0.0, 7.4)
	w.place(SetPieces.banner(Color("#2a6a78"), 3.0), Vector2(20.5, -HALL.y), 0.0, 7.4)

	# 北牆正門：通往深淵熔岩礦坑，兩側咬合銅齒輪與火把預告機關礦坑
	w.place(SetPieces.temple_facade(11.6, 7.0), Vector2(0.0, -HALL.y))
	w.place(SetPieces.portcullis_gate(3.4, 3.6), Vector2(0.0, -play_half.y + 0.1))
	for side: float in [-1.0, 1.0]:
		var door_gear := w.place(SetPieces.gear(1.05, 0.26, Color("#b8863c"), side * 0.4), Vector2(side * 3.8, -HALL.y + 1.0), 0.0, 5.0)
		door_gear.rotation_degrees.x = 90.0
		w.place(SetPieces.brazier(), Vector2(side * 4.2, -15.4))
	# 南口：回寒崖前庭的雙斷柱蠟燭門廊
	w.place(SetPieces.broken_pillar(41), Vector2(-3.2, 16.6), 10.0)
	w.place(SetPieces.broken_pillar(42), Vector2(3.2, 16.6), 190.0)
	w.place(SetPieces.candles(811), Vector2(-2.0, 17.0))
	w.place(SetPieces.candles(812), Vector2(2.0, 17.0))

	# 柱腳蠟燭與天花板垂鏈
	for x in [-24.0, -14.5, -5.0, 5.0, 11.5, 24.0]:
		w.place(SetPieces.candles(int(x * 10.0) + 500), Vector2(x + 0.2, -12.8), w.rng.randf() * 360.0)
	for x in [-1.6, 1.6]:
		w.place(SetPieces.candles(int(x * 10.0) + 600), Vector2(x, -3.4), 0.0, 0.5)
	for c in [Vector3(-6.0, 4.8, -7.5), Vector3(6.5, 5.5, -4.5), Vector3(-16.5, 4.2, 1.5), Vector3(17.5, 4.0, 0.8), Vector3(-2.5, 6.0, -13.5), Vector3(-24.0, 4.8, 9.5), Vector3(24.5, 5.2, 9.0)]:
		w.place(SetPieces.chain(c.y), Vector2(c.x, c.z), w.rng.randf() * 90.0, 10.2)

	# 從東橋與南廊都能看到井邊成對的燭台。
	for side: float in [-1, 1]:
		w.place(SetPieces.candles(54 + int(side)), threshold + Vector2(side * 2.2, 0.65))
	w.place(SetPieces.puddle(Vector2(2.1, 1.0)), threshold + Vector2(0.3, 1.4), -12)
	# 西翼石棺墓室（通往沉水古墓水脈的鐵柵側門與根鬚垂花預告）與東翼銅齒輪機關迴廊
	w.place(SetPieces.portcullis_gate(2.8, 3.2), Vector2(-play_half.x + 0.1, CRYPT_DOOR.y), 90.0)
	w.place(SetPieces.mushrooms(881, true), Vector2(-30.2, -3.4))
	w.place(SetPieces.mushrooms(882, true), Vector2(-30.2, 1.4))
	w.place(SetPieces.sarcophagus(0.18), Vector2(-26.5, -8.5), 90.0)
	w.place(SetPieces.sarcophagus(-0.14), Vector2(-26.5, -3.2), 90.0)
	w.place(SetPieces.sarcophagus(0.12), Vector2(-26.5, 8.2), 90.0)
	w.place(SetPieces.sarcophagus(-0.12), Vector2(27.0, 1.8), 90.0)
	var bronze := Color("#b8863c")
	w.place(SetPieces.gear(2.5, 0.3, bronze, 0.25), Vector2(21.5, -7.5), 0.0, 0.16)
	w.place(SetPieces.gear(1.4, 0.3, Color("#8a909c"), -0.46), Vector2(25.4, -5.5), 0.0, 0.2)
	Build.collider(w, Vector3(4.8, 2.0, 4.8), Vector3(21.5, 1.0, -7.5))
	var wall_gear := w.place(SetPieces.gear(2.2, 0.3, bronze, 0.3), Vector2(-19.5, -HALL.y + 0.25), 0.0, 5.4)
	wall_gear.rotation_degrees.x = 90.0
	var east_gear := w.place(SetPieces.gear(1.9, 0.3, bronze, -0.28), Vector2(24.0, -HALL.y + 0.25), 0.0, 5.2)
	east_gear.rotation_degrees.x = 90.0

	# 水窪、牆苔、水晶、補給箱與散落碎石
	var puddles := [
		[Vector2(-6.5, 8.2), Vector2(1.6, 1.0)], [Vector2(4.5, 7.8), Vector2(1.4, 0.9)],
		[Vector2(-15.5, -3.2), Vector2(1.7, 1.0)], [Vector2(21.0, 7.5), Vector2(1.5, 1.1)],
		[Vector2(7.5, -9.5), Vector2(1.3, 0.85)], [Vector2(-21.5, 13.8), Vector2(1.5, 0.95)],
	]
	for pd in puddles:
		w.place(SetPieces.puddle(pd[1]), pd[0], w.rng.randf() * 40.0)
	for m in [[Vector2(-27.0, -HALL.y), 0.0, 3.5], [Vector2(11.0, -HALL.y), 0.0, 2.8], [Vector2(27.5, -HALL.y), 0.0, 2.6], [Vector2(-HALL.x, 6.0), 90.0, 3.5], [Vector2(HALL.x, -8.0), -90.0, 3.0]]:
		w.place(SetPieces.wall_moss(int(m[0].x * 7.0 + m[0].y), m[2]), m[0], m[1])
	w.place(SetPieces.crystals(82, Color("#b48cff"), 1.15), Vector2(-28.5, -15.5))
	w.place(SetPieces.crystals(83, Color("#7fe6ff"), 1.1), Vector2(28.5, 15.0))
	w.place(SetPieces.crystals(84, Color("#7fe6ff"), 1.0), Vector2(-28.5, 15.5))
	w.place(SetPieces.crystals(85, Color("#b48cff"), 1.05), Vector2(28.0, -14.5))
	w.place(PropBuilder.crate(0.8), Vector2(27.6, 8.6), 12.0)
	w.place(PropBuilder.crate(0.6), Vector2(28.4, 9.5), 40.0)
	w.place(PropBuilder.barrel(), Vector2(26.6, 9.6))
	w.place(PropBuilder.barrel(), Vector2(-27.5, -13.5))
	w.place(PropBuilder.crate(0.7), Vector2(-28.3, -14.4), 25.0)
	var placed := 0
	var tries := 0
	while placed < 28 and tries < 1200:
		tries += 1
		var p := Vector2(w.rng.randf_range(-29.5, 29.5), w.rng.randf_range(-17.0, 17.0))
		if p.distance_to(threshold) < 4.0 or p.distance_to(CRYPT_DOOR) < 3.8 or near_void(p, 1.0) or path_at(p) > 0.1 or p.distance_to(Vector2(0, -5.2)) < 4.5 or p.distance_to(Vector2(21.5, -7.5)) < 4.0:
			continue
		w.place(PropBuilder.rock(w.rng.randi(), w.rng.randf_range(0.5, 1.05)), p, w.rng.randf() * 360.0)
		placed += 1
	for m in MOSS:
		w.place(SetPieces.mushrooms(int(m["c"].x * 3.0) + 200, true), m["c"] + Vector2(0.6, -0.4))
		w.place(SetPieces.mushrooms(int(m["c"].y * 5.0) + 300, true), m["c"] + Vector2(-0.9, 0.7))
	w.add_child(AmbientLife.drips(Vector3(0, 8.5, 0), Vector3(28.0, 0.2, 16.0)))
