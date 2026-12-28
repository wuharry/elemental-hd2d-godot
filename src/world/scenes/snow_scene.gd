extends SceneDef
## 雪原吊橋（擴建版 90m × 50m）：南北裂谷切開的高山雪原，中央繩索吊橋與北側木板古橋形成雙橋迴路；
## 西段為山隘前哨與結冰湖聚落，東岸為高聳雪崖與通往寒崖地底前庭的鑿石火把門廊。

const WEST_PASS := Vector2(-41.5, 1.2)
const CAVERN_DOOR := Vector2(40.5, -5.2)
const BELFRY_DOOR := Vector2(-18.5, -21.2)
const CHASM_FLOOR := -5.5


func _init() -> void:
	id = "snow"
	title = "雪原吊橋"
	world_size = 136.0
	play_half = Vector2(45.0, 25.0)
	player_start = Vector3(-1.0, 0.0, 1.0)
	interactions = {"go_frost_pass": WEST_PASS, "go_cavern_entry": CAVERN_DOOR, "go_frost_belfry": BELFRY_DOOR}
	# 東岸古道在崖壁前轉向北，走進石門才換區。
	walk_thresholds["go_cavern_entry"] = Vector2(CAVERN_DOOR.x, -6.3)
	entry_directions["go_cavern_entry"] = Vector2.DOWN
	entry_directions["go_frost_belfry"] = Vector2.DOWN
	env_props = [
		{"kind": "frost_crystal", "pos": Vector2(-21.5, -3.2)},
		{"kind": "brazier", "pos": Vector2(2.8, 2.4), "lit": false},
		{"kind": "frost_crystal", "pos": Vector2(24.5, -4.2)},
	]
	encounters = [
		{"kind": "frost_sentinel", "pos": Vector2(15.2, -0.4), "level": 6, "facing": Vector2.LEFT},
		{"kind": "stone_golem", "pos": Vector2(-23.5, 4.5), "level": 6, "facing": Vector2.UP},
		{"kind": "frost_sentinel", "pos": Vector2(14.8, -12.8), "level": 7, "facing": Vector2.LEFT},
	]
	paths = [
		{"pts": [Vector2(-56, 1.8), WEST_PASS, Vector2(-26, 0.8), Vector2(-8, 0), Vector2(4, 0)], "width": 2.5},
		{"pts": [Vector2(14, 0), Vector2(27, -1.5), Vector2(36, -2.2), Vector2(56, -1.5)], "width": 2.5},
		{"pts": [Vector2(-8, 0), Vector2(-11.0, -6.0), Vector2(-2.0, -13.0), Vector2(3.6, -13.0)], "width": 1.9},
		{"pts": [Vector2(13.2, -13.0), Vector2(24.0, -11.5), Vector2(34.0, -5.0)], "width": 1.9},
		{"pts": [Vector2(33, -2.0), CAVERN_DOOR, Vector2(40.5, -7.2)], "width": 2.2},
		{"pts": [Vector2(-22, 0.8), Vector2(-18, 12.5), Vector2(-4, 14.5), Vector2(1.5, 4.0)], "width": 1.8},
		{"pts": [Vector2(-11.0, -6.0), Vector2(-16.5, -14.0), BELFRY_DOOR, Vector2(-18.5, -28.0)], "width": 2.3},
	]
	dirt_spots = [
		{"c": Vector2(-2.5, 4.2), "r": 2.4},
		{"c": Vector2(-33.5, -3.6), "r": 2.2},
		{"c": Vector2(28.5, 5.5), "r": 2.2},
	]
	bridges = [Rect2(4.0, -1.25, 10.0, 2.5), Rect2(3.4, -14.25, 10.0, 2.5)]
	houses = [
		{"pos": Vector2(-9.5, -8.0), "rot": 5.0, "w": 4.8, "d": 4.0, "base_h": 1.8, "wall_h": 1.7, "roof_h": 2.3, "gable_front": true, "cols": 2, "floors": 1, "roof_tint": ROOF_SNOW, "snow": true, "seed": 21},
		{"pos": Vector2(21.5, -7.5), "rot": -8.0, "w": 4.4, "d": 3.8, "base_h": 1.7, "wall_h": 1.6, "roof_h": 1.9, "gable_front": false, "cols": 2, "floors": 1, "roof_tint": ROOF_SNOW, "snow": true, "seed": 22},
		{"pos": Vector2(-32.5, -8.2), "rot": 10.0, "w": 4.6, "d": 3.8, "base_h": 1.7, "wall_h": 1.6, "roof_h": 2.1, "gable_front": true, "cols": 2, "floors": 1, "roof_tint": ROOF_SNOW, "snow": true, "seed": 24},
		{"pos": Vector2(29.5, 10.5), "rot": 168.0, "w": 4.6, "d": 3.8, "base_h": 1.7, "wall_h": 1.65, "roof_h": 2.0, "gable_front": true, "cols": 2, "floors": 1, "roof_tint": ROOF_SNOW, "snow": true, "seed": 25},
		{"pos": Vector2(-18.0, 2.5), "rot": -10.0, "w": 2.4, "d": 1.8, "base_h": 0.25, "wall_h": 1.35, "roof_h": 0.8, "gable_front": true, "cols": 0, "floors": 0, "roof_tint": ROOF_SNOW, "shed": true, "snow": true, "seed": 23},
	]
	ponds = [Rect2(-19.5, 6.0, 10.5, 5.5), Rect2(-17.5, 4.8, 7.0, 7.8)]
	ground = {
		"base": "snow", "base_tint": Color("#a9bfdf"),
		"dirt": "snow", "dirt_tint": Color("#94acd0"),
		"path": "cobble", "path_tint": Color("#c9d3e4"),
		"side": "ice", "side_tint": Color("#7ea2d0"),
		"base_roughness": 0.8,
	}
	grass_count = 16500
	flower_count = 0
	grass_atlas = "grass_tuft_frost"
	grass_tints = [Color("#c3d1eb"), Color("#d7e8fc"), Color("#b4c5e2")]
	backdrop = {"kind": "terraces", "cliff_tint": Color("#aeb8cc"), "top": "snow", "tree_tint_a": Color("#8a93c6"), "tree_tint_b": Color("#697cae"), "snow": true}
	ambient = {"dust": false, "fireflies": false, "clouds": true, "birds": 4, "snow": true}


func _chasm_x(z: float) -> float:
	return 9.0 + 2.0 * sin(z * 0.16) + 1.2 * sin(z * 0.41 + 1.0) - 1.2 * sin(1.0)


func is_void(p: Vector2) -> bool:
	return absf(p.x - _chasm_x(p.y)) < 3.6


func grow_density(p: Vector2) -> float:
	return smoothstep(0.52, 0.68, FoliageField.patch(p, 0.14, 4.1))


## 橋頭受風積雪，石板在背風處斷續露出。保留兩端山隘的石路與草叢退距。
func path_at(p: Vector2) -> float:
	var road := super.path_at(p)
	if road == 0.0:
		return 0.0
	var cover := 1.0 - smoothstep(12.0, 24.0, absf(p.x - 7.0))
	return road * (1.0 - cover * (0.19 + 0.58 * FoliageField.patch(p, 0.33, 2.9)))


func populate(w: GameWorld) -> void:
	_chasm(w)
	# 中央主吊橋與北側古木橋
	w.place(SetPieces.rope_bridge(9.6, 2.5, true, true), Vector2(9.0, 0.0))
	w.place(SetPieces.plank_bridge(9.8, 2.5, true), Vector2(8.4, -13.0))
	w.place(PropBuilder.lamp_post(true), Vector2(2.6, -11.2), 30.0)
	# 北橋上方的高峰位在可走邊界外，讓冰層跨越谷口、接上後方台地。
	for peak: Vector3 in [Vector3(-7.0, 5.2, -29), Vector3(-1.5, 6.5, -31), Vector3(3.5, 4.6, -28.8), Vector3(9.5, 5.15, -30)]:
		w.place(PropBuilder.snow_peak(peak.y, 7.5), Vector2(peak.x, peak.z))

	# --- 西口：山隘前哨與雙火盆 ---
	w.place(SetPieces.pass_arch(true, false, 0.20), WEST_PASS)
	w.place(SetPieces.corbel_arch(3.6, 3.8, true), BELFRY_DOOR + Vector2(0, -0.8))
	w.place(SetPieces.aqueduct(5, true), BELFRY_DOOR + Vector2(5.2, 1.6))
	w.place(SetPieces.brazier(), WEST_PASS + Vector2(3.4, 2.6))
	w.place(SetPieces.brazier(), WEST_PASS + Vector2(3.4, -2.6))
	w.place(PropBuilder.campfire(), Vector2(-33.5, -3.6))
	w.place(PropBuilder.crate(0.75), Vector2(-35.6, -5.2), 18.0)
	w.place(PropBuilder.barrel(), Vector2(-34.8, -5.6))

	# --- 東岸：鑿石洞窟門廊與地底暖火預告 ---
	w.place(SetPieces.rock_cliff(20.0, 7.2, 21, Color("#8890a6"), true), Vector2(40.5, -8.2))
	w.place(SetPieces.decorative_stairs(4.4, 5, true), Vector2(33.5, -6.2), 8.0)
	w.place(SetPieces.aqueduct(6, true), Vector2(32.95, -4.8), 3.5)
	# 拱門與火盆完整落在雪原這端，背面也能看到寒崖雪谷。
	w.place(SetPieces.corbel_arch(3.6, 3.55, true), CAVERN_DOOR + Vector2(0, -0.43))
	for side: float in [-1, 1]:
		w.place(SetPieces.brazier(), CAVERN_DOOR + Vector2(side * 3.62, -0.51))
	w.place(PropBuilder.campfire(), Vector2(28.5, 5.5))
	w.place(SetPieces.tent(Color("#7e8ca4")), Vector2(31.8, 4.2), 210.0)

	# --- 結冰湖面 ---
	var ice := Mats.tri("ice", Color.WHITE, 0.08, 0.5)
	for r in ponds:
		var rect: Rect2 = r
		var c := rect.get_center()
		Build.box(w, Vector3(rect.size.x, 0.08, rect.size.y), Vector3(c.x, 0.03, c.y), ice)
	for p in [Vector2(-20.2, 7.5), Vector2(-12.0, 4.6), Vector2(-8.6, 9.5), Vector2(-14.5, 13.0), Vector2(-18.5, 12.0)]:
		w.place(SetPieces.snow_mound(int(p.x * 3.0 + p.y * 11.0) + 50), p, w.rng.randf() * 90.0)

	# --- 積雪針葉林與環境碎石／雪丘（覆蓋 90×50 全圖） ---
	var spots: Array[Vector2] = []
	var tries := 0
	while spots.size() < 42 and tries < 6000:
		tries += 1
		var p := Vector2(w.rng.randf_range(-46, 46), w.rng.randf_range(-26, 26))
		if not can_grow(p) or path_info(p).x < 3.6 or near_void(p, 2.2):
			continue
		if p.y > 2.5 and p.y < 12.0 and absf(p.x + 1.0) < 9.0:
			continue
		if p.distance_to(WEST_PASS) < 5.0 or p.distance_to(CAVERN_DOOR) < 5.5 or p.distance_to(BELFRY_DOOR) < 5.2:
			continue
		var ok := true
		for q in spots:
			if p.distance_to(q) < 4.2:
				ok = false
		if not ok:
			continue
		spots.append(p)
		w.conifer(p, w.rng.randf_range(1.05, 1.75), Color("#8d9dd1").lerp(Color("#6e82b1"), w.rng.randf()), true)
	w.scatter(30, Rect2(-46, -26, 92, 52), func(rng: RandomNumberGenerator, _p: Vector2) -> Node3D:
		return SetPieces.snow_mound(rng.randi(), rng.randf_range(0.7, 1.35)))
	w.scatter(22, Rect2(-46, -26, 92, 52), func(rng: RandomNumberGenerator, _p: Vector2) -> Node3D:
		return PropBuilder.rock(rng.randi(), rng.randf_range(0.8, 1.55)))
	w.scatter(10, Rect2(-42, -23, 84, 46), func(rng: RandomNumberGenerator, _p: Vector2) -> Node3D:
		return SetPieces.cairn(rng.randi()))

	# --- 裂谷邊冰錐與發光冰晶 ---
	for p in [Vector2(3.6, -6.0), Vector2(15.4, 7.0), Vector2(3.0, 9.0), Vector2(15.8, -9.5), Vector2(-9.5, 5.2), Vector2(-19.8, 9.8), Vector2(4.2, -18.5), Vector2(14.8, 16.5), Vector2(37.2, 2.8)]:
		w.place(SetPieces.ice_spikes(int(p.x * 5.0 + p.y * 9.0) + 30, 1.1), p)
	w.place(SetPieces.crystals(71, Color("#8fe8ff"), 1.15), Vector2(3.8, 5.6))
	w.place(SetPieces.crystals(72, Color("#8fe8ff"), 0.95), Vector2(15.0, -5.0))
	w.place(SetPieces.crystals(73, Color("#b8a8ff"), 1.05), Vector2(-22.5, -3.5))
	w.place(SetPieces.crystals(76, Color("#8fe8ff"), 1.0), Vector2(35.0, 7.5))
	w.place(SetPieces.crystals(77, Color("#b8a8ff"), 0.95), Vector2(-36.5, 7.0))

	w.place(PropBuilder.campfire(), Vector2(-2.5, 4.2))
	w.place(PropBuilder.lamp_post(true), Vector2(-5.0, 1.7), 150.0)
	w.place(PropBuilder.lamp_post(false), Vector2(18.0, 1.5), 40.0)
	w.place(PropBuilder.lamp_post(false), Vector2(-22.0, -1.0), 0.0)
	w.place(PropBuilder.lamp_post(true), Vector2(32.5, -0.4), 195.0)
	w.place(PropBuilder.crate(0.7), Vector2(-6.6, -5.0), 12.0)
	w.place(PropBuilder.barrel(), Vector2(-12.4, -5.4))
	w.place(PropBuilder.log_pile(), Vector2(-13.8, -8.0), 86.0)
	w.place(PropBuilder.log_pile(), Vector2(24.5, -5.2), 70.0)
	w.place(PropBuilder.alpine_rail(5.0), Vector2(3.4, 5.0), 88.0)
	w.place(PropBuilder.alpine_rail(4.5), Vector2(3.6, -5.5), 84.0)
	w.place(PropBuilder.alpine_rail(5.0), Vector2(15.2, 4.5), 95.0)
	w.place(PropBuilder.fence(6.0), Vector2(-26.5, 13.5), 8.0)


func _chasm(w: GameWorld) -> void:
	var rock := Mats.tri("stone_wall", Color("#9aa6be"), 0.95, 1.5)
	var rock_dark := Mats.tri("stone_wall", Color("#6e7a94"), 0.95, 1.5)
	var snow := Mats.tri("snow")
	var ice := Mats.tri("ice", Color("#7299bc"), 0.19, 1.1)
	var deep_ice := Mats.tri("ice", Color("#304c79"), 0.44, 1.4)
	Build.box(w, Vector3(16.0, 0.3, 136.0), Vector3(9.0, CHASM_FLOOR - 0.15, 0.0), deep_ice)
	# 北側崖緣轉折處的冰錐與繩樁固定在突出谷壁的冰架。
	w.place(PropBuilder.ice_shelf(Vector3(4.65, 5.5, 3.6), 1), Vector2(2.65, -5.55), 90, -0.16)
	# 高冰脊只立在裂谷內，往北橋逐級降低，避免近側遮住橋上角色。
	w.place(PropBuilder.ice_shelf(Vector3(2.9, 7.1, 2.35), 2), Vector2(3.78, -8.42), 7, 1.68)
	w.place(PropBuilder.ice_shelf(Vector3(1.85, 6.5, 2.45), 3), Vector2(5.46, -8.1), 22, 1.13)
	w.place(PropBuilder.ice_shelf(Vector3(1.16, 6.0, 1.45), 4), Vector2(4.93, -6.76), -9, 0.65)
	w.place(SetPieces.snow_mound(319, 0.76), Vector2(3.68, -8.31), 10.0, 1.68)
	w.place(SetPieces.snow_mound(171, 0.65), Vector2(5.6, -8.0), -19.0, 1.13)
	w.place(PropBuilder.ice_shelf(Vector3(9.65, 5.8, 5.0), 5), Vector2(8.0, -28.0), 0, 0.36)
	w.place(PropBuilder.ice_shelf(Vector3(3.8, 6.5, 2.8), 6), Vector2(6.9, -26.5), -15, 1.03)
	for zi in range(-68, 68):
		var z := zi + 0.5
		Build.box(w, Vector3(1.8, 0.06, 1.02), Vector3(_chasm_x(z), CHASM_FLOOR + 0.03, z), ice)
	for zi in range(-42, 42):
		var min_x := 99
		var max_x := -99
		for xi in range(0, 20):
			if is_void(Vector2(xi + 0.5, zi + 0.5)):
				min_x = mini(min_x, xi)
				max_x = maxi(max_x, xi)
		if min_x > max_x:
			continue
		for side: int in [-1, 1]:
			var face: float = float(min_x) if side < 0 else float(max_x + 1)
			# 留出裸岩缺口，不在整面崖壁上重複鋪冰。
			if zi >= -26 and zi < 24 and (zi + side * 2) % 5 != 0 and (side > 0 or zi < -10 or zi > -4):
				w.place(PropBuilder.ice_shelf(Vector3(0.94, 2.6, 0.35), zi * 3 + side),
					Vector2(face, zi + 0.5), -side * 90, -0.04)
			var depth := w.rng.randf_range(0.7, 1.5)
			for tier in 2:
				if w.rng.randf() < 0.3:
					depth += w.rng.randf_range(1.4, 2.2)
					continue
				var out := snappedf(w.rng.randf_range(0.375, 0.875), 0.125)
				var cx: float = face - side * out * 0.5
				Build.box(w, Vector3(out, 0.5, 1.0), Vector3(cx, -depth - 0.25, zi + 0.5), rock if tier == 0 else rock_dark)
				if tier == 0:
					Build.box(w, Vector3(out, 0.08, 1.0), Vector3(cx, -depth + 0.04, zi + 0.5), snow)
				depth += w.rng.randf_range(1.4, 2.2)
	for i in 32:
		var z := w.rng.randf_range(-38.0, 38.0)
		var x := _chasm_x(z) + w.rng.randf_range(-2.6, 2.6)
		if absf(x - _chasm_x(z)) < 1.2:
			continue
		if i % 2 == 0:
			w.place(SetPieces.snow_mound(300 + i, w.rng.randf_range(0.5, 0.9)), Vector2(x, z), w.rng.randf() * 90.0, CHASM_FLOOR)
		else:
			w.place(PropBuilder.rock(400 + i, w.rng.randf_range(0.7, 1.3)), Vector2(x, z), w.rng.randf() * 360.0, CHASM_FLOOR)
