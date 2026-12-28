extends SceneDef
## 霜鐘斷崖棧道（76m × 44m，對照 loop2 概念圖）：
## 《黑魂 3》立體高差跨線樞紐——西崖俯瞰「銅羽風峽」上升的藍帆風輪並設直降峽谷的絞盤吊籠（GORGE_WINCH）；
## 中段為殘雪破石板與結冰水窪圍繞的覆雪古鐘樓、營火與手輪鐵柵；東側沿銅扣引水槽跨越雙橋扣回雪原並立有第二領域霜藍界碑。

const PASS_GATE := Vector2(-34.2, 4.2)
const SNOW_GATE := Vector2(34.2, -1.2)
const CAMP := Vector2(0.8, 2.6)
const CHASM_HALF := 3.2
const CHASM_FLOOR := -5.5


func _init() -> void:
	id = "frost_belfry"
	title = "霜鐘斷崖棧道"
	world_size = 124.0
	play_half = Vector2(38.0, 22.0)
	player_start = Vector3(-2.4, 0.0, 2.2)

	define_shortcut(WorldRoutes.GORGE_WINCH, Vector2(-22.5, -9.5), Vector2.DOWN)
	define_archstone(WorldRoutes.ARCH_BELFRY, Vector2(25.5, -10.8))

	interactions = {
		"go_frost_pass": PASS_GATE,
		"go_snow": SNOW_GATE,
	}
	entry_directions["go_frost_pass"] = Vector2.RIGHT
	entry_directions["go_snow"] = Vector2.LEFT

	env_props = [
		{"kind": "puddle", "pos": Vector2(-3.2, 1.8), "radius": 1.45},
		{"kind": "puddle", "pos": Vector2(4.2, 1.2), "radius": 1.35},
		{"kind": "brazier", "pos": Vector2(8.8, -2.6), "lit": false},
		{"kind": "frost_crystal", "pos": Vector2(21.4, 3.6)},
		{"kind": "crate", "pos": Vector2(-9.6, -2.2)},
	]
	encounters = [
		{"kind": "mire_slime", "pos": Vector2(-13.6, 3.0), "level": 6, "facing": Vector2.RIGHT},
		{"kind": "stone_golem", "pos": Vector2(-7.8, -2.4), "level": 7, "facing": Vector2.DOWN},
		{"kind": "frost_sentinel", "pos": Vector2(19.8, -0.8), "level": 7, "facing": Vector2.LEFT},
	]

	bridges = [Rect2(10.8, -2.1, 7.6, 2.6), Rect2(10.8, -12.2, 7.6, 2.4)]
	paths = [
		{"pts": [Vector2(-46.0, 4.2), PASS_GATE, Vector2(-20.0, 3.2), Vector2(-4.0, 1.8), Vector2(10.8, -0.8), Vector2(18.4, -0.8), SNOW_GATE, Vector2(46.0, -1.2)], "width": 2.7},
		{"pts": [Vector2(-22.5, 3.2), Vector2(-22.5, -8.6)], "width": 2.3},
		{"pts": [Vector2(-6.5, 1.8), Vector2(6.5, -11.0), Vector2(18.4, -11.0), Vector2(25.5, -9.2), Vector2(29.0, -1.2)], "width": 2.2},
		{"pts": [Vector2(-15.0, 3.0), Vector2(-8.0, 11.5), Vector2(6.5, 11.0), Vector2(9.2, -0.8)], "width": 1.9},
	]
	ground = {
		"base": "flagstone", "base_tint": Color("#b8bccb"),
		"dirt": "snow", "dirt_tint": Color("#eaf0fa"),
		"path": "cobble", "path_tint": Color("#c8cedc"),
		"side": "stone_wall", "side_tint": Color("#8690a8"),
		"path_roughness": 0.62, "base_roughness": 0.78,
	}
	grass_count = 14500
	flower_count = 450
	grass_atlas = "grass_tuft_frost"
	flower_atlas = "flowers_autumn"
	grass_tints = [Color("#e6e2cf"), Color("#f5f7fc"), Color("#ebd6a8")]
	backdrop = {
		"kind": "terraces", "cliff_tint": Color("#9ca6bc"), "top": "snow",
		"tree_tint_a": Color("#8db09c"), "tree_tint_b": Color("#668b84"), "snow": true,
	}
	ambient = {
		"dust": true, "fireflies": false, "clouds": true, "birds": 4, "snow": true,
		"leaf_ramp": [Color("#d9522e"), Color("#f09436"), Color("#f4ca54")], "leaf_amount": 14,
	}


func _chasm_x(z: float) -> float:
	return 14.6 + 0.9 * sin(z * 0.18)


func snow_at(p: Vector2) -> float:
	var t := (p.x + 12.0) / 30.0
	return smoothstep(0.24, 0.74, t + (FoliageField.patch(p, 0.11, 3.4) - 0.5) * 0.55)


func dirt_at(p: Vector2) -> float:
	return snow_at(p)


func is_void(p: Vector2) -> bool:
	return super.is_void(p) or absf(p.x - _chasm_x(p.y)) < CHASM_HALF


func can_grow(p: Vector2) -> bool:
	if absf(p.x + 1.5) < 8.5 and absf(p.y + 2.0) < 7.5:
		return false
	return super.can_grow(p) and path_at(p) < 0.12


func populate(w: GameWorld) -> void:
	_chasm(w)
	# 跨裂谷雙橋：南側主繩索吊橋 ＋ 北側沿銅扣引水槽的木板古橋（對照 loop2 右上構圖）
	w.place(SetPieces.rope_bridge(7.6, 2.6, true), Vector2(14.6, -0.8))
	w.place(SetPieces.plank_bridge(7.6, 2.4, true), Vector2(14.6, -11.0))

	# --- 西崖（x = -38 .. -12）：承接霜林秋葉、俯瞰銅羽風峽的旋轉藍帆風輪與直降絞盤吊籠（GORGE_WINCH） ---
	w.place(SetPieces.corbel_arch(3.6, 3.8, true, Color("#989eb0"), true), PASS_GATE + Vector2(-0.6, 0.0), 90.0)
	var spire_pos := Vector2(-29.5, -14.8)
	w.place(SetPieces.basalt_needle(31, 6.4, 4.4, true), spire_pos, 0.0, -1.8)
	w.place(SetPieces.wind_tower(2.45), spire_pos, 14.0, 4.6)
	w.place(SetPieces.timber_support(3.6, 3.5, true), Vector2(-22.5, -5.2))
	w.place(PropBuilder.crate(0.8), Vector2(-26.4, -7.2), 14.0)
	w.place(PropBuilder.crate(0.65), Vector2(-25.6, -6.5), 38.0)
	w.place(PropBuilder.barrel(), Vector2(-26.8, -5.8))
	var autumn_tints := [Color("#ffd8b8"), Color("#ffe6b0"), Color("#f4be90")]
	for i in 6:
		var tp: Vector2 = [Vector2(-35.5, -4.5), Vector2(-31.0, 11.2), Vector2(-25.5, 13.8), Vector2(-18.5, -14.2), Vector2(-34.0, 13.5), Vector2(-15.5, 15.2)][i]
		w.tree(tp, 1.05 + 0.12 * (i % 3), autumn_tints[i % 3], 0.0, "leaves_autumn")

	# --- 中段（x = -12 .. +11）：覆雪古鐘樓、營火融雪水窪長倒影與垛口女牆（對照 loop2 核心地標） ---
	w.place(SetPieces.belfry_tower(true), Vector2(-1.5, -6.2))
	w.place(SetPieces.decorative_stairs(3.8, 5, true), Vector2(3.6, -6.2), 0.0)
	w.place(SetPieces.decorative_stairs(3.6, 5, true), Vector2(-6.6, -6.2), 0.0)
	w.place(PropBuilder.campfire(), CAMP)
	for pd in [[Vector2(-3.2, 1.8), Vector2(2.2, 1.25)], [Vector2(4.2, 1.2), Vector2(2.0, 1.15)], [Vector2(-0.8, 5.2), Vector2(1.7, 0.95)]]:
		w.place(SetPieces.puddle(pd[1]), pd[0], w.rng.randf() * 28.0)
	w.place(SetPieces.broken_pillar(501), Vector2(-9.2, 6.8), 40.0)
	w.place(SetPieces.broken_pillar(502), Vector2(6.8, 6.4), 165.0)
	w.place(PropBuilder.lamp_post(true), Vector2(-13.2, -0.6), 25.0)
	w.place(PropBuilder.lamp_post(true), Vector2(8.4, 2.2), 185.0)
	# 前景焦外殘破垛口矮牆與楓樹框景（不擋中央道路）
	w.place(SetPieces.broken_pillar(503), Vector2(-5.5, 15.8), 12.0)
	w.place(SetPieces.broken_pillar(504), Vector2(7.5, 16.2), 210.0)

	# --- 東岸（x = +18 .. +38）：銅扣引水槽、第二領域「霜藍拱心界碑」與通往雪原的山隘石門 ---
	w.place(SetPieces.aqueduct(8, true), Vector2(5.4, -7.8))
	w.place(SetPieces.aqueduct(6, true), Vector2(21.6, -13.4))
	w.place(SetPieces.archstone(WorldRoutes.ARCH_BELFRY, archstones_open.get(WorldRoutes.ARCH_BELFRY, false)), archstones[WorldRoutes.ARCH_BELFRY], -8.0)
	w.place(SetPieces.pass_arch(true, true), SNOW_GATE)
	w.place(SetPieces.brazier(), SNOW_GATE + Vector2(-3.2, -2.6))
	w.place(SetPieces.brazier(), SNOW_GATE + Vector2(-3.2, 2.6))
	w.place(SetPieces.rock_cliff(18.0, 6.8, 71, Color("#8c96ae"), true), Vector2(31.5, -16.2))
	w.place(SetPieces.ice_spikes(81, 1.05), Vector2(20.2, 5.4))
	w.place(SetPieces.ice_spikes(82, 0.95), Vector2(29.8, 6.2))
	w.place(SetPieces.crystals(83, Color("#86e4ff"), 1.05), Vector2(21.8, -13.6))

	var pines := [
		Vector2(21.0, -15.5), Vector2(29.5, -12.4), Vector2(33.5, -8.2), Vector2(23.5, 9.8),
		Vector2(30.5, 11.5), Vector2(35.5, 7.6), Vector2(7.2, -15.2), Vector2(-11.5, -14.8),
		Vector2(20.5, 15.4), Vector2(28.5, 16.2),
	]
	for i in pines.size():
		w.conifer(pines[i], 1.1 + 0.14 * (i % 4), Color("#98bca4").lerp(Color("#72988e"), (i % 3) * 0.35), true)
	w.scatter(28, Rect2(-36, -20, 72, 40), func(rng: RandomNumberGenerator, p: Vector2) -> Node3D:
		if p.distance_to(PASS_GATE) < 4.5 or p.distance_to(SNOW_GATE) < 4.8 or p.distance_to(threshold) < 4.8 or p.distance_to(archstones[WorldRoutes.ARCH_BELFRY]) < 4.2:
			return null
		if snow_at(p) > 0.48:
			return SetPieces.snow_mound(rng.randi(), rng.randf_range(0.7, 1.25))
		return PropBuilder.rock(rng.randi(), rng.randf_range(0.65, 1.3)))


func _chasm(w: GameWorld) -> void:
	var rock := Mats.tri("stone_wall", Color("#94a0b8"), 0.95, 1.5)
	var rock_dark := Mats.tri("stone_wall", Color("#6a7690"), 0.95, 1.5)
	var snow := Mats.tri("snow")
	var ice := Mats.tri("ice", Color.WHITE, 0.08, 0.5)
	Build.box(w, Vector3(14.0, 0.3, 120.0), Vector3(14.6, CHASM_FLOOR - 0.15, 0.0), snow)
	for zi in range(-56, 56):
		var z := zi + 0.5
		Build.box(w, Vector3(1.6, 0.06, 1.02), Vector3(_chasm_x(z), CHASM_FLOOR + 0.03, z), ice)
	for zi in range(-24, 24):
		var z := zi + 0.5
		var cx := _chasm_x(z)
		for side: int in [-1, 1]:
			var face := cx + side * CHASM_HALF
			var out := snappedf(w.rng.randf_range(0.4, 0.9), 0.125)
			var y := -w.rng.randf_range(1.1, 2.8)
			Build.box(w, Vector3(out, 0.5, 1.0), Vector3(face - side * out * 0.5, y, z), rock if zi % 2 == 0 else rock_dark)
			Build.box(w, Vector3(out, 0.08, 1.0), Vector3(face - side * out * 0.5, y + 0.29, z), snow)
