extends SceneDef
## 霜林古道遺蹟（擴建版 92m × 48m，對照 ref1_frostwood_pass.jpg）：
## 三段漸層古道——西段秋色闊葉林與木樁路燈 → 中段積水破石板聖堂遺蹟、藤蔓雙柱列、營火濕地長倒影與青菇
## → 東段覆雪石階台座夾道爬升、積雪針葉林與雙火盆山隘石門。

const WEST := Vector2(-42.5, 2.2)
const EAST := Vector2(42.5, -1.6)
const BELFRY_EXIT := Vector2(15.6, -20.8)
const CAMP := Vector2(-2.8, 3.2)
const LOOKOUT := Rect2(-10, -34, 17, 22)


func _init() -> void:
	id = "frost_pass"
	title = "霜林古道遺蹟"
	world_size = 136.0
	play_half = Vector2(46.0, 24.0)
	player_start = Vector3(-1.0, 0.0, 0.6)
	interactions = {"go_forest": WEST, "go_snow": EAST, "go_frost_belfry": BELFRY_EXIT}
	entry_directions["go_frost_belfry"] = Vector2.DOWN
	env_props = [
		{"kind": "puddle", "pos": Vector2(-2.2, 0.9), "radius": 1.45},
		{"kind": "puddle", "pos": Vector2(1.4, -0.2), "radius": 1.35},
		{"kind": "puddle", "pos": Vector2(-6.4, 0.6), "radius": 1.25},
		{"kind": "puddle", "pos": Vector2(5.6, 0.5), "radius": 1.20},
		{"kind": "puddle", "pos": Vector2(10.5, -0.4), "radius": 1.15},
		{"kind": "puddle", "pos": Vector2(-12.5, 1.2), "radius": 1.20},
		{"kind": "puddle", "pos": Vector2(-2.5, -7.8), "radius": 1.15},
		{"kind": "crate", "pos": Vector2(-15.5, -5.8)},
		{"kind": "frost_crystal", "pos": Vector2(16.8, -3.6)},
	]
	encounters = [
		{"kind": "mire_slime", "pos": Vector2(-13.8, 1.0), "level": 4, "facing": Vector2.LEFT},
		{"kind": "mire_slime", "pos": Vector2(-11.8, 1.4), "level": 5, "facing": Vector2.RIGHT},
		{"kind": "stone_golem", "pos": Vector2(11.2, -7.2), "level": 5, "facing": Vector2.DOWN},
		{"kind": "frost_sentinel", "pos": Vector2(24.5, -2.4), "level": 5, "facing": Vector2.LEFT},
	]
	paths = [
		{"pts": [Vector2(-58, 3.0), WEST, Vector2(-28, 1.8), Vector2(-14, 0.8), Vector2(-1, -0.4), Vector2(14, 0.2), Vector2(29, -1.2), EAST, Vector2(58, -1.6)], "width": 2.9},
		{"pts": [Vector2(-18, 1.0), Vector2(-10, -8.5), Vector2(5, -9.0), Vector2(16, -0.2)], "width": 1.9},
		{"pts": [Vector2(-12, 1.2), Vector2(-4, 10.5), Vector2(12, 11.0), Vector2(24, -0.8)], "width": 1.8},
		{"pts": [Vector2(13.0, -0.2), Vector2(15.6, -7.5), BELFRY_EXIT, Vector2(15.6, -28.0)], "width": 2.3},
	]
	# 地面第二層為初雪：由西到東跨 36 公尺平滑漸增並以雜訊打散成自然殘雪斑塊。
	ground = {
		"base": "grass_ground", "base_tint": Color("#e4e0a8"),
		"dirt": "snow", "dirt_tint": Color("#e4ecf6"),
		"path": "flagstone", "path_tint": Color("#d8d4de"),
		"side": "stone_wall", "side_tint": Color("#8e8e9c"),
		"path_roughness": 0.62,
	}
	grass_count = 54000
	flower_count = 2600
	flower_atlas = "flowers_autumn"
	grass_tints = [Color("#9ebc72"), Color("#d8de94"), Color("#ecd07e")]
	backdrop = {"kind": "terraces", "cliff_tint": Color("#a2aabe"), "top": "snow", "tree_tint_a": Color("#8fb09a"), "tree_tint_b": Color("#6a8f86"), "snow": true}
	ambient = {
		"dust": true, "fireflies": true, "clouds": true, "birds": 5, "snow": false,
		"leaf_ramp": [Color("#d9442a"), Color("#f0882e"), Color("#f6c648")], "leaf_amount": 18,
	}


func snow_at(p: Vector2) -> float:
	var t := (p.x + 10.0) / 34.0
	return smoothstep(0.32, 0.68, t + (FoliageField.patch(p, 0.10, 2.7) - 0.5) * 0.68)


func dirt_at(p: Vector2) -> float:
	return snow_at(p)


func is_void(p: Vector2) -> bool:
	return LOOKOUT.has_point(p)


func can_grow(p: Vector2) -> bool:
	if near_void(p, 0.35) or path_at(p) > 0.12 or p.distance_to(CAMP) < 2.0:
		return false
	return snow_at(p) < 0.54


func grow_density(p: Vector2) -> float:
	return clampf(1.0 - snow_at(p) * 1.55, 0.0, 1.0)


func populate(w: GameWorld) -> void:
	# --- 西段（x = -46 .. -14）：秋色闊葉林、木樁路燈、覆苔倒木與前景焦外楓樹框景（ref1 左翼） ---
	w.place(SetPieces.timber_arch(3.8, false, false, true), WEST, 90.0)
	w.place(PropBuilder.lamp_post(true), Vector2(-31.5, 3.6), 195.0)
	w.place(PropBuilder.lamp_post(true), Vector2(-17.5, -1.6), 25.0)
	var autumn := [Color("#ffdad0"), Color("#ffe6b8"), Color("#fff0aa"), Color("#f2be92")]
	var leafy := [
		Vector2(-45, -5.5), Vector2(-38, 7.8), Vector2(-34, -7.2), Vector2(-27, 9.2),
		Vector2(-24, -6.5), Vector2(-18, 8.2), Vector2(-13, -13.5), Vector2(-32, -14.5),
		Vector2(-40, -13.0), Vector2(-22, -16.0), Vector2(-36, 15.5), Vector2(-16, 16.5),
		# 前景焦外遮擋楓樹（靠鏡頭 +Z 側，避開步道）
		Vector2(-11.5, 11.8), Vector2(-25.0, 14.0),
	]
	for i in leafy.size():
		w.tree(leafy[i], 1.05 + 0.12 * (i % 4), autumn[i % autumn.size()], 0.0, "leaves_autumn")
	w.scatter(48, Rect2(-48, -24, 38, 48), func(rng: RandomNumberGenerator, _p: Vector2) -> Node3D:
		if rng.randf() < 0.62:
			return TreeBuilder.bush(rng.randi(), rng.randf_range(0.85, 1.35), Color("#ffe0b8").lerp(Color("#ffcba4"), rng.randf()), "leaves_autumn")
		return PropBuilder.rock(rng.randi(), rng.randf_range(0.7, 1.35)))
	w.place(SetPieces.fallen_log(3.4), Vector2(-35.0, -1.4), 22.0)
	w.place(SetPieces.fallen_log(3.0), Vector2(-21.5, 5.4), -34.0)
	w.place(SetPieces.cairn(32), Vector2(-36.5, 4.4))

	# --- 中段（x = -14 .. +14）：覆苔藤蔓雙石柱列、破石板水窪營火長倒影、發光青菇與補給營地（ref1 中景核心） ---
	w.place(SetPieces.vine_colonnade(201, 4.4, 4.5), Vector2(-4.2, -4.8), 6.0)
	w.place(SetPieces.vine_colonnade(202, 4.2, 4.2), Vector2(5.2, -5.2), -8.0)
	w.place(SetPieces.ruin_arch(), Vector2(-10.5, -10.8), 10.0)
	w.place(SetPieces.broken_pillar(11), Vector2(-11.0, -3.2), 30.0)
	w.place(SetPieces.broken_pillar(12), Vector2(-7.6, 5.2), 140.0)
	w.place(SetPieces.broken_pillar(13), Vector2(8.6, 3.8), 250.0)
	w.place(SetPieces.broken_pillar(14), Vector2(12.8, -3.8), 70.0)
	# 靠鏡頭前景右側斷柱框景（對應 ref1 右下散景石柱）
	w.place(SetPieces.broken_pillar(15), Vector2(4.6, 7.6), 15.0)
	w.place(SetPieces.fallen_log(3.2), Vector2(1.8, 5.6), 16.0)
	w.place(PropBuilder.campfire(), CAMP)
	w.place(SetPieces.tent(Color("#b8683c")), Vector2(-7.2, 7.4), 150.0)
	w.place(PropBuilder.crate(0.8), Vector2(-4.8, 5.4), 10.0)
	w.place(PropBuilder.crate(0.65), Vector2(-4.0, 6.1), 38.0)
	w.place(PropBuilder.crate(0.55), Vector2(-4.4, 5.7), 6.0, 0.72)
	w.place(PropBuilder.barrel(), Vector2(-0.8, 5.8))
	w.place(PropBuilder.barrel(), Vector2(-14.5, -7.4))
	w.place(PropBuilder.crate(0.75), Vector2(6.4, -7.8), 24.0)
	# 水窪對準營火與路燈的視線反射角（The Last Night 濕石板拉長暖光倒影）
	var puddles := [
		[Vector2(-2.2, 0.9), Vector2(2.4, 1.3)],
		[Vector2(1.4, -0.2), Vector2(2.1, 1.2)],
		[Vector2(-6.4, 0.6), Vector2(1.8, 1.0)],
		[Vector2(5.6, 0.5), Vector2(1.7, 1.0)],
		[Vector2(10.5, -0.4), Vector2(1.5, 0.9)],
		[Vector2(-12.5, 1.2), Vector2(1.6, 0.95)],
		[Vector2(-2.5, -7.8), Vector2(1.5, 0.9)],
	]
	for pd in puddles:
		w.place(SetPieces.puddle(pd[1]), pd[0], w.rng.randf() * 32.0)
	var shrooms := [
		Vector2(-6.2, -3.8), Vector2(-2.0, -4.2), Vector2(2.8, 6.2), Vector2(6.8, -4.2),
		Vector2(11.8, 3.6), Vector2(-14.2, 3.4), Vector2(-8.5, -9.2), Vector2(3.5, 11.8),
	]
	for i in shrooms.size():
		w.place(SetPieces.mushrooms(700 + i, true), shrooms[i])
	w.place(PropBuilder.lamp_post(false), Vector2(11.5, 2.5), 160.0)

	# --- 東段（x = +14 .. +46）：覆雪裝飾石階夾道、積雪針葉林、冰晶與雙火盆山隘石門（ref1 右翼） ---
	w.place(SetPieces.pass_arch(true, true), EAST)
	w.place(SetPieces.brazier(), EAST + Vector2(-3.4, -2.6))
	w.place(SetPieces.brazier(), EAST + Vector2(-3.4, 2.8))
	# 路兩側裝飾性覆雪石階與雪崖台座，做出高山隘口的階梯層次感（不擋中央 2.9m 道路）
	w.place(SetPieces.decorative_stairs(4.6, 6, true), Vector2(27.5, -5.2), -8.0)
	w.place(SetPieces.decorative_stairs(4.2, 5, true), Vector2(33.5, 4.8), 172.0)
	w.place(SetPieces.rock_cliff(22.0, 6.5, 1, Color("#8e96aa"), true), Vector2(39.0, -7.8))
	w.place(SetPieces.rock_cliff(14.0, 8.5, 2, Color("#858da2"), true), Vector2(46.0, -12.5))
	w.place(SetPieces.rock_cliff(16.0, 4.5, 3, Color("#8e96aa"), true), Vector2(42.5, 9.8))
	w.place(PropBuilder.lamp_post(true), Vector2(25.5, 2.2), 175.0)
	w.place(SetPieces.cairn(31), Vector2(18.5, 2.0))
	w.place(SetPieces.cairn(37), Vector2(35.0, -4.0))
	var pines := [
		Vector2(13.5, -9.5), Vector2(18.5, -8.0), Vector2(23.5, -11.5), Vector2(15.5, 8.2),
		Vector2(21.0, 9.8), Vector2(27.5, 7.6), Vector2(31.5, 12.5), Vector2(33.0, -5.2),
		Vector2(10.0, 13.5), Vector2(37.5, 14.5), Vector2(8.0, -14.5), Vector2(41.65, 5.9),
		Vector2(20.5, -16.5), Vector2(29.0, -15.5), Vector2(16.5, 16.0), Vector2(39.5, -15.0),
		# 右下前景積雪松樹框景
		Vector2(13.5, 8.8), Vector2(22.5, 13.8),
	]
	for i in pines.size():
		var snowy: bool = snow_at(pines[i]) > 0.45
		w.conifer(pines[i], 1.1 + 0.15 * (i % 4), Color("#9fc0a4").lerp(Color("#7aa090"), (i % 3) * 0.4), snowy)
	for i in 24:
		var p := Vector2(w.rng.randf_range(12.0, 45.0), w.rng.randf_range(-21.0, 21.0))
		if path_at(p) > 0.05 or snow_at(p) < 0.55 or p.distance_to(EAST) < 4.5 or p.distance_to(BELFRY_EXIT) < 4.8:
			continue
		w.place(SetPieces.snow_mound(800 + i, w.rng.randf_range(0.75, 1.35)), p, w.rng.randf() * 90.0)
	w.place(SetPieces.ice_spikes(41, 0.95), Vector2(30.5, 4.4))
	w.place(SetPieces.ice_spikes(42, 0.85), Vector2(24.5, -6.8))
	w.place(SetPieces.ice_spikes(43, 1.0), Vector2(38.0, 5.2))
	w.place(SetPieces.crystals(74, Color("#8fe8ff"), 0.95), Vector2(35.5, -5.4))
	w.place(SetPieces.crystals(75, Color("#b4a4ff"), 0.85), Vector2(21.5, -9.8))
	# 北側支路看見河岸鐘樓並登上霜鐘斷崖棧道，往雪原的引水槽保留相同銅扣。
	w.place(SetPieces.corbel_arch(3.6, 3.8, true), BELFRY_EXIT + Vector2(0, -0.8))
	w.place(TownPieces.clock_valley(), Vector2(LOOKOUT.get_center().x, LOOKOUT.end.y - 6.5), 0, -7.4)
	w.place(SetPieces.aqueduct(6, true), Vector2(21.8, -5.25))
