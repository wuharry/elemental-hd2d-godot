extends SceneDef
## 寒崖地底前庭（擴建版 88m × 44m，對照 ref2_frostcliff_cavern.jpg）：
## 西段露天暴雪峽谷（青冰錐、疊石、路燈，降雪嚴格限制在 x < 2 的露天側）
## → 中段石階下切深青融雪池（浮冰方塊）與北壁紫晶裂隙洞
## → 東段半遮蔽地底神殿前庭（磚石浮雕門面、鐵柵正門、雙火盆濕地長反光與前景垂鏈）。

const WEST := Vector2(-40.5, 1.0)
const GATE := Vector2(33.5, -10.2)
const POOL := Rect2(-10.5, 2.2, 13.5, 6.2)
const CLIFF_Z := -13.5
## 北壁紫晶裂隙：側身擠進去就是稜光晶窟。
const FISSURE := Vector2(5.5, -10.4)


func _init() -> void:
	id = "cavern_entry"
	title = "寒崖地底前庭"
	define_shortcut(WorldRoutes.SLUICE, Vector2(9.5, -10.0))
	world_size = 132.0
	play_half = Vector2(44.0, 22.0)
	player_start = Vector3(6.0, 0.0, -0.8)
	interactions = {"go_snow": WEST, "go_dungeon": GATE, "go_prism_vault": FISSURE}
	# 北側可走區止於崖壁，後方只留給洞頂與天光。
	walk_thresholds["go_dungeon"] = Vector2(GATE.x, CLIFF_Z + 1.55)
	walk_thresholds["go_prism_vault"] = Vector2(FISSURE.x, CLIFF_Z + 1.55)
	entry_directions["go_dungeon"] = Vector2.DOWN
	entry_directions["go_prism_vault"] = Vector2.DOWN
	env_props = [
		{"kind": "frost_crystal", "pos": Vector2(-21.5, -4.2)},
		{"kind": "puddle", "pos": Vector2(19.5, 5.5), "radius": 1.45, "spawn_mesh": true},
		{"kind": "brazier", "pos": Vector2(16.5, 2.5), "lit": false},
	]
	encounters = [
		{"kind": "frost_sentinel", "pos": Vector2(-19.5, -6.4), "level": 8, "facing": Vector2.DOWN},
		{"kind": "mire_slime", "pos": Vector2(18.4, 5.6), "level": 8, "facing": Vector2.UP},
		{"kind": "stone_golem", "pos": Vector2(23.5, 4.5), "level": 9, "facing": Vector2.LEFT},
	]
	paths = [
		{"pts": [Vector2(-56, 1.4), WEST, Vector2(-24, 0.6), Vector2(-6, -0.4), Vector2(8, -1.2), Vector2(22, -4.2), GATE, Vector2(33.5, -12.6)], "width": 2.8},
		{"pts": [Vector2(8, -1.2), Vector2(9.5, -6.5), threshold], "width": 2.15},
		{"pts": [Vector2(9.5, -6.5), Vector2(6.2, -9.2), FISSURE, walk_thresholds["go_prism_vault"]], "width": 1.6},
		{"pts": [Vector2(8, -1.2), Vector2(14, 8.5), Vector2(28, 9.5), Vector2(36, 1.5), Vector2(28, -5.5)], "width": 1.9},
		{"pts": [Vector2(-24, 0.6), Vector2(-18, -8.5), Vector2(-4, -9.2), Vector2(4, -1.0)], "width": 1.8},
	]
	ground = {
		"base": "snow", "base_tint": Color.WHITE,
		"dirt": "flagstone", "dirt_tint": Color("#a8a2b4"),
		"path": "cobble", "path_tint": Color("#b4b8ca"),
		"side": "stone_wall", "side_tint": Color("#7c849c"),
		"base_roughness": 0.8, "path_roughness": 0.65,
	}
	grass_count = 8800
	flower_count = 0
	grass_atlas = "grass_tuft_frost"
	grass_tints = [Color("#f2efe6"), Color("#ffffff"), Color("#f6eed8")]
	backdrop = {"kind": "terraces", "cliff_tint": Color("#8e96aa"), "top": "snow", "tree_tint_a": Color("#8fb09a"), "tree_tint_b": Color("#6a8f86"), "snow": true}
	# 降雪嚴格限制在西側露天雪谷（x ∈ [-50, +2]），東側洞窟內不飄雪。
	ambient = {
		"dust": true, "fireflies": false, "clouds": true, "birds": 3,
		"snow": true, "snow_rect": Rect2(-50.0, -26.0, 52.0, 52.0),
	}


func stone_at(p: Vector2) -> float:
	var t := (p.x + 2.0) / 18.0
	return smoothstep(0.32, 0.68, t + (FoliageField.patch(p, 0.11, 6.3) - 0.5) * 0.58)


func dirt_at(p: Vector2) -> float:
	return stone_at(p)


func is_void(p: Vector2) -> bool:
	return POOL.has_point(p) or Rect2(8, -13, 3, 3).has_point(p)


func can_grow(p: Vector2) -> bool:
	return stone_at(p) < 0.42 and path_at(p) < 0.12 and not near_void(p, 0.6) and p.y > CLIFF_Z + 1.8


func grow_density(p: Vector2) -> float:
	return smoothstep(0.5, 0.68, FoliageField.patch(p, 0.14, 4.1))


func populate(w: GameWorld) -> void:
	# --- 北壁與東側洞窟圍岩＋遮光頂板（把直射陽光擋在洞外） ---
	w.place(SetPieces.rock_cliff(18.0, 6.5, 11, Color("#8e96aa"), true), Vector2(-6.0, CLIFF_Z - 0.8))
	w.place(SetPieces.rock_cliff(46.0, 9.6, 12, Color("#747a90")), Vector2(25.0, CLIFF_Z))
	w.place(SetPieces.rock_cliff(10.0, 8.0, 13, Color("#6c7288")), Vector2(47.0, -5.5))
	w.place(SetPieces.rock_cliff(9.0, 6.0, 14, Color("#747a90")), Vector2(48.0, 4.5))
	w.place(SetPieces.rock_cliff(11.0, 4.2, 15, Color("#6c7288")), Vector2(46.5, 14.0))
	w.place(SetPieces.shadow_roof(Vector2(54.0, 76.0)), Vector2(33.0, -4.0), 0.0, 13.5)

	# --- 中段：深青融雪池、方塊浮冰、岸畔裝飾石階與北壁紫晶裂隙洞（ref2 中景核心） ---
	w.add_child(SetPieces.water_fill(POOL, -0.25, Vector2.ZERO, Color("#123a4c"), Color("#3a8a9a")))
	w.place(SetPieces.ice_floes(1, POOL.size - Vector2(1.2, 1.2)), POOL.get_center(), 0.0, -0.21)
	w.place(SetPieces.decorative_stairs(4.2, 6, true), Vector2(-1.5, -5.8), 6.0)
	for p in [Vector2(-11.2, 2.0), Vector2(3.6, 8.8), Vector2(-3.5, 9.0), Vector2(3.4, 2.0), Vector2(-11.4, 7.8)]:
		w.place(PropBuilder.rock(int(p.x * 7.0 + p.y * 3.0) + 60, 1.15), p, w.rng.randf() * 360.0)
	w.place(SetPieces.ice_spikes(51, 1.15), Vector2(-11.8, 6.4))
	w.place(SetPieces.ice_spikes(52, 0.9), Vector2(4.2, 5.2))
	w.place(SetPieces.ice_spikes(53, 1.25), Vector2(-15.5, -4.8))
	# 紫晶裂隙洞：冷色魔法光對撞右側神殿暖火
	w.place(SetPieces.fissure(4.6), Vector2(5.5, CLIFF_Z + 0.8))
	w.place(SetPieces.crystals(91, Color("#b48cff"), 1.35), Vector2(4.2, CLIFF_Z + 2.0))
	w.place(SetPieces.crystals(92, Color("#c8a0ff"), 1.05), Vector2(6.9, CLIFF_Z + 2.2))

	w.place(SetPieces.puddle(Vector2(2.4, 1.2)), threshold + Vector2(0, 1.6), -8)
	w.place(SetPieces.aqueduct(4, false), threshold + Vector2(-5.45, 0.28))
	# --- 東段：地底神殿磚石浮雕正門、雙火盆濕地長反光、探險營地與前景垂鏈（ref2 右翼） ---
	w.place(SetPieces.temple_facade(12.6, 7.2), Vector2(GATE.x, CLIFF_Z + 0.35))
	w.place(SetPieces.portcullis_gate(3.4, 3.6), Vector2(GATE.x, CLIFF_Z + 0.55))
	w.place(SetPieces.brazier(), Vector2(GATE.x - 3.4, -9.8))
	w.place(SetPieces.brazier(), Vector2(GATE.x + 3.4, -9.8))
	w.place(SetPieces.banner(Color("#8a2a38"), 3.0), Vector2(GATE.x - 4.6, CLIFF_Z + 1.1), 0.0, 6.4)
	w.place(SetPieces.banner(Color("#8a2a38"), 3.0), Vector2(GATE.x + 4.6, CLIFF_Z + 1.1), 0.0, 6.4)
	for x in [16.5, 25.0, 41.5]:
		w.place(SetPieces.wall_torch(), Vector2(x, CLIFF_Z + 0.85), 0.0, 3.0)
	# 火盆正前方的濕石板水窪，拉出長條橘金火焰倒影
	var puddles := [
		[Vector2(GATE.x - 2.6, -7.2), Vector2(2.2, 1.3)],
		[Vector2(GATE.x + 2.4, -7.4), Vector2(2.1, 1.2)],
		[Vector2(13.5, -1.2), Vector2(1.8, 1.1)],
		[Vector2(21.5, 2.2), Vector2(1.6, 1.0)],
		[Vector2(29.0, 6.5), Vector2(1.7, 1.05)],
	]
	for pd in puddles:
		w.place(SetPieces.puddle(pd[1]), pd[0], w.rng.randf() * 35.0)

	w.place(SetPieces.brazier(), Vector2(10.5, 1.6))
	w.place(SetPieces.brazier(), Vector2(26.5, 4.2))
	w.place(SetPieces.tent(Color("#7a6a58")), Vector2(16.5, 6.2), 200.0)
	w.place(PropBuilder.crate(0.8), Vector2(13.8, 6.8), 14.0)
	w.place(PropBuilder.crate(0.6), Vector2(14.5, 7.6), 44.0)
	w.place(PropBuilder.barrel(), Vector2(19.2, 4.6))
	w.place(PropBuilder.barrel(), Vector2(38.5, -8.8))
	w.place(PropBuilder.crate(0.75), Vector2(39.4, -8.2), 28.0)
	w.place(PropBuilder.log_pile(), Vector2(20.5, 11.2), 80.0)
	w.place(SetPieces.vine_colonnade(221, 4.2, 4.4), Vector2(18.5, -8.8), 4.0)
	w.place(SetPieces.broken_pillar(21), Vector2(13.5, -8.4), 40.0)
	w.place(SetPieces.broken_pillar(22), Vector2(25.5, -1.6), 200.0)
	w.place(SetPieces.broken_pillar(23), Vector2(37.0, 5.2), 115.0)
	w.place(SetPieces.crystals(93, Color("#b48cff"), 0.95), Vector2(39.5, 8.5))
	var shrooms := [Vector2(11.9, -9.6), Vector2(23.5, 4.8), Vector2(38.0, -5.5), Vector2(21.5, 12.2), Vector2(32.5, 11.5)]
	for i in shrooms.size():
		w.place(SetPieces.mushrooms(720 + i, true), shrooms[i])
	for i in 24:
		var p := Vector2(w.rng.randf_range(8.0, 42.0), w.rng.randf_range(-11.0, 18.0))
		if path_at(p) > 0.05 or near_void(p, 1.0) or p.distance_to(GATE) < 4.2:
			continue
		w.place(PropBuilder.rock(900 + i, w.rng.randf_range(0.6, 1.4)), p, w.rng.randf() * 360.0)
	# 右上前景焦外垂掛鐵鏈（對應 ref2 右上散景鐵鏈）
	for c in [Vector3(16.0, 5.2, 6.5), Vector3(24.5, 5.6, 8.0), Vector3(33.5, 4.8, 5.5), Vector3(38.0, 5.4, -2.5)]:
		w.place(SetPieces.chain(c.y), Vector2(c.x, c.z), w.rng.randf() * 90.0, 10.8)
	w.add_child(AmbientLife.drips(Vector3(25.0, 8.5, -1.0), Vector3(16.0, 0.2, 12.0)))

	# --- 西段露天雪谷：積雪針葉林、高大青冰錐、雪丘、路燈與疊石（ref2 左翼） ---
	var pines := [
		Vector2(-44, -6), Vector2(-37, 7.5), Vector2(-33, -9.5), Vector2(-26, 10.5),
		Vector2(-22, -7.5), Vector2(-15, 12.5), Vector2(-39, 14.5), Vector2(-28, -13.5),
		Vector2(-12, -11.5), Vector2(-46, 3.5), Vector2(-19, 16.5), Vector2(-32, 17.0),
		# 左下前景覆雪松樹框景
		Vector2(-8.5, 12.5),
	]
	for i in pines.size():
		w.conifer(pines[i], 1.15 + 0.15 * (i % 4), Color("#9fc0a4").lerp(Color("#7aa090"), (i % 3) * 0.4), true)
	for i in 26:
		var p := Vector2(w.rng.randf_range(-45.0, 0.0), w.rng.randf_range(-16.0, 18.0))
		if path_at(p) > 0.05 or near_void(p, 1.2) or stone_at(p) > 0.4 or p.distance_to(WEST) < 4.0:
			continue
		w.place(SetPieces.snow_mound(840 + i, w.rng.randf_range(0.75, 1.35)), p, w.rng.randf() * 90.0)
	w.place(PropBuilder.lamp_post(true), Vector2(-13.5, 2.2), 150.0)
	w.place(PropBuilder.lamp_post(true), Vector2(-31.5, -1.6), 30.0)
	w.place(SetPieces.cairn(33), Vector2(-22.5, 2.4))
	w.place(SetPieces.cairn(34), Vector2(-5.5, -3.0))
	w.place(SetPieces.cairn(38), Vector2(-36.5, 3.8))
	w.place(SetPieces.ice_spikes(54, 1.2), Vector2(-35.0, -5.2))
	w.place(SetPieces.ice_spikes(55, 1.05), Vector2(-25.5, 5.8))
	w.place(SetPieces.crystals(94, Color("#8fe8ff"), 1.05), Vector2(-28.0, 6.2))
	w.place(PropBuilder.crate(0.7), Vector2(-15.2, 4.2), 20.0)
	w.place(PropBuilder.fence(5.0), Vector2(-9.5, 1.8), 4.0)
