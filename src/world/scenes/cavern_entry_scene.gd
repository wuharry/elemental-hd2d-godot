extends SceneDef
## 寒崖地底前庭：雪原與地下城之間的過渡。西邊是露天的雪地與冷月光，往東雪漸漸變成石地，
## 岩壁與只投影子的頂板把陽光擋在外面；北壁是通往地下城的鐵柵門與一對火盆，
## 中央是漂著薄冰的融雪池，北壁另有一道泛紫光的水晶裂隙（預留支線入口）。
## 玩法上預留的互動：融雪池（潮濕／導電）、冰面（火融／滑行）。

const WEST := Vector2(-27.0, 0.5)
const GATE := Vector2(19.0, -8.4)
const POOL := Rect2(-6.0, 2.4, 9.0, 4.8)
const CLIFF_Z := -11.0


func _init() -> void:
	id = "cavern_entry"
	title = "寒崖地底前庭"
	player_start = Vector3(5.0, 0.0, -0.8)
	play_half = Vector2(30.0, 14.0)
	interactions = {"go_snow": WEST, "go_dungeon": GATE}
	paths = [
		{"pts": [Vector2(-40, 0.5), WEST, Vector2(-12, 0.0), Vector2(0, -0.6), Vector2(10, -2.0), Vector2(16, -5.0), GATE, Vector2(19.0, -10.0)], "width": 2.6},
	]
	# 地面第二層在這張圖是洞窟的石地：由 dirt_at() 從西到東漸增。
	ground = {
		"base": "snow", "base_tint": Color.WHITE,
		"dirt": "flagstone", "dirt_tint": Color("#a8a4b4"),
		"path": "cobble", "path_tint": Color("#b8bccc"),
		"side": "stone_wall", "side_tint": Color("#7e869c"),
		"base_roughness": 0.8, "path_roughness": 0.7,
	}
	grass_count = 5000
	flower_count = 0
	grass_atlas = "grass_tuft_frost"
	grass_tints = [Color("#f2efe6"), Color("#ffffff"), Color("#f6eed8")]
	backdrop = {"kind": "terraces", "cliff_tint": Color("#8e96aa"), "top": "snow", "tree_tint_a": Color("#8fb09a"), "tree_tint_b": Color("#6a8f86"), "snow": true}
	ambient = {"dust": false, "fireflies": false, "clouds": true, "birds": 3, "snow": true}


## 石地覆蓋率：西邊 0（雪），往東到洞窟裡是 1。
func stone_at(p: Vector2) -> float:
	var t := (p.x + 3.0) / 14.0
	return smoothstep(0.35, 0.65, t + (FoliageField.patch(p, 0.12, 6.3) - 0.5) * 0.6)


func dirt_at(p: Vector2) -> float:
	return stone_at(p)


func is_void(p: Vector2) -> bool:
	return POOL.has_point(p)


func can_grow(p: Vector2) -> bool:
	return stone_at(p) < 0.4 and path_at(p) < 0.12 and not near_void(p, 0.6) and p.y > CLIFF_Z + 1.5


func grow_density(p: Vector2) -> float:
	return smoothstep(0.5, 0.68, FoliageField.patch(p, 0.14, 4.1))


func populate(w: GameWorld) -> void:
	# --- 岩壁與頂板：北壁從中段一路封到東邊，東側幾座岩堆擋住地平線 ---
	w.place(SetPieces.rock_cliff(14.0, 6.0, 11, Color("#8e96aa"), true), Vector2(-4.0, CLIFF_Z - 1.0))
	w.place(SetPieces.rock_cliff(34.0, 9.0, 12, Color("#767c92")), Vector2(19.0, CLIFF_Z))
	w.place(SetPieces.rock_cliff(7.0, 7.0, 13, Color("#6e748a")), Vector2(33.0, -4.5))
	w.place(SetPieces.rock_cliff(6.0, 5.0, 14, Color("#767c92")), Vector2(34.5, 3.0))
	w.place(SetPieces.rock_cliff(8.0, 3.5, 15, Color("#6e748a")), Vector2(33.0, 10.5))
	w.place(SetPieces.shadow_roof(Vector2(44.0, 70.0)), Vector2(27.0, -4.0), 0.0, 13.0)

	# --- 融雪池與薄冰 ---
	w.add_child(SetPieces.water_fill(POOL, -0.25, Vector2.ZERO, Color("#123a4c"), Color("#3a8a9a")))
	w.place(SetPieces.ice_floes(1, POOL.size - Vector2(1.0, 1.0)), POOL.get_center(), 0.0, -0.21)
	for p in [Vector2(-6.8, 2.0), Vector2(3.6, 7.4), Vector2(-2.0, 7.8), Vector2(3.4, 2.0)]:
		w.place(PropBuilder.rock(int(p.x * 7.0 + p.y * 3.0) + 60, 1.1), p, w.rng.randf() * 360.0)
	w.place(SetPieces.ice_spikes(51, 1.0), Vector2(-7.4, 6.4))
	w.place(SetPieces.ice_spikes(52, 0.8), Vector2(4.2, 4.6))

	# --- 北壁：地下城鐵柵門、火盆、旗幟與火把 ---
	w.place(SetPieces.portcullis_gate(3.2, 3.4), Vector2(GATE.x, CLIFF_Z + 0.5))
	w.place(SetPieces.brazier(), Vector2(GATE.x - 3.0, -8.2))
	w.place(SetPieces.brazier(), Vector2(GATE.x + 3.0, -8.2))
	w.place(SetPieces.banner(Color("#8a2a38"), 2.6), Vector2(GATE.x - 3.4, CLIFF_Z + 0.9), 0.0, 6.2)
	w.place(SetPieces.banner(Color("#8a2a38"), 2.6), Vector2(GATE.x + 3.4, CLIFF_Z + 0.9), 0.0, 6.2)
	for x in [10.5, 27.0]:
		w.place(SetPieces.wall_torch(), Vector2(x, CLIFF_Z + 0.8), 0.0, 2.8)
	# 紫晶裂隙：冷色魔法光，跟門口的暖火對比
	w.place(SetPieces.fissure(3.8), Vector2(6.0, CLIFF_Z + 0.8))
	w.place(SetPieces.crystals(91, Color("#b48cff"), 1.2), Vector2(5.0, -9.2))
	w.place(SetPieces.crystals(92, Color("#c8a0ff"), 0.9), Vector2(7.2, -9.0))
	w.place(SetPieces.crystals(93, Color("#b48cff"), 0.8), Vector2(26.5, 5.5))

	# --- 洞窟地面：營地、水窪、碎石、發光菇與滴水 ---
	w.place(SetPieces.brazier(), Vector2(8.6, 1.6))
	w.place(SetPieces.tent(Color("#7a6a58")), Vector2(12.5, 4.6), 200.0)
	w.place(PropBuilder.crate(0.8), Vector2(10.4, 5.4), 14.0)
	w.place(PropBuilder.crate(0.6), Vector2(11.0, 6.3), 44.0)
	w.place(PropBuilder.barrel(), Vector2(14.6, 3.0))
	w.place(PropBuilder.barrel(), Vector2(22.6, -7.4))
	w.place(PropBuilder.log_pile(), Vector2(15.5, 6.8), 80.0)
	w.place(SetPieces.broken_pillar(21), Vector2(13.0, -7.6), 40.0)
	w.place(SetPieces.broken_pillar(22), Vector2(24.5, -2.0), 200.0)
	for pd in [[Vector2(11.5, -1.0), Vector2(1.6, 1.0)], [Vector2(17.5, 1.5), Vector2(1.3, 0.9)], [Vector2(22.0, 5.5), Vector2(1.5, 1.0)], [Vector2(15.0, -6.6), Vector2(1.1, 0.7)]]:
		w.place(SetPieces.puddle(pd[1]), pd[0], w.rng.randf() * 40.0)
	var shrooms := [Vector2(9.5, -8.4), Vector2(20.5, 3.6), Vector2(25.0, -6.0), Vector2(17.0, 8.6)]
	for i in shrooms.size():
		w.place(SetPieces.mushrooms(720 + i, true), shrooms[i])
	for i in 14:
		var p := Vector2(w.rng.randf_range(7.0, 29.0), w.rng.randf_range(-8.5, 12.0))
		if path_at(p) > 0.05 or near_void(p, 1.0):
			continue
		w.place(PropBuilder.rock(900 + i, w.rng.randf_range(0.6, 1.4)), p, w.rng.randf() * 360.0)
	w.add_child(AmbientLife.drips(Vector3(18.0, 8.0, -1.0), Vector3(10.0, 0.2, 8.0)))

	# --- 西邊露天雪地：積雪針葉樹、雪堆、路燈與疊石 ---
	var pines := [Vector2(-30, -5), Vector2(-24, 6), Vector2(-21, -7.5), Vector2(-16, 8.5), Vector2(-13, -6), Vector2(-9.5, 10.5), Vector2(-27, 11), Vector2(-18, -11.5), Vector2(-7, -8.5), Vector2(-33, 2.5)]
	for i in pines.size():
		w.conifer(pines[i], 1.1 + 0.15 * (i % 4), Color("#9fc0a4").lerp(Color("#7aa090"), (i % 3) * 0.4), true)
	for i in 16:
		var p := Vector2(w.rng.randf_range(-33.0, 0.0), w.rng.randf_range(-12.0, 13.0))
		if path_at(p) > 0.05 or near_void(p, 1.2) or stone_at(p) > 0.4:
			continue
		w.place(SetPieces.snow_mound(840 + i, w.rng.randf_range(0.7, 1.3)), p, w.rng.randf() * 90.0)
	w.place(PropBuilder.lamp_post(true), Vector2(-11.0, 1.8), 150.0)
	w.place(PropBuilder.lamp_post(false), Vector2(-24.5, -1.2), 30.0)
	w.place(SetPieces.cairn(33), Vector2(-17.5, 1.9))
	w.place(SetPieces.cairn(34), Vector2(-3.5, -2.6))
	w.place(SetPieces.crystals(94, Color("#8fe8ff"), 1.0), Vector2(-20.0, 5.0))
	w.place(PropBuilder.fence(4.5), Vector2(-7.5, 1.9), 4.0)
