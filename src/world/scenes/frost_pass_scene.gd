extends SceneDef
## 霜林古道遺蹟：森林與雪原之間的過渡。西邊是秋色森林與木拱掛燈，中段是積水的破石板古道、
## 營火與發光青菇，東邊轉成初雪針葉林，盡頭是半毀的山隘石門與一對火盆。
## 玩法上預留的互動：積水（導電／結冰）、倒木與補給箱（可燃）。

const WEST := Vector2(-27.0, 1.6)
const EAST := Vector2(26.0, -1.0)
const CAMP := Vector2(-3.2, 3.4)


func _init() -> void:
	id = "frost_pass"
	title = "霜林古道遺蹟"
	player_start = Vector3(-0.6, 0.0, 0.8)
	interactions = {"go_forest": WEST, "go_snow": EAST}
	paths = [
		{"pts": [Vector2(-40, 2.2), WEST, Vector2(-14, 1.0), Vector2(-2, -0.4), Vector2(10, 0.2), Vector2(20, -0.8), EAST, Vector2(40, -1.0)], "width": 2.6},
	]
	# 地面第二層在這張圖是雪：由 dirt_at() 從西到東漸增。
	ground = {
		"base": "grass_ground", "base_tint": Color("#e4e2b0"),
		"dirt": "snow", "dirt_tint": Color("#dfe6f0"),
		"path": "flagstone", "path_tint": Color("#dcd8e0"),
		"side": "stone_wall", "side_tint": Color("#8f8f9c"),
		"path_roughness": 0.7,
	}
	grass_count = 30000
	flower_count = 1500
	flower_atlas = "flowers_autumn"
	# 入秋的綠：草還是綠的，只是偏黃；樹葉已經轉紅。
	grass_tints = [Color("#9cbc74"), Color("#d2dc98"), Color("#e6cf86")]
	backdrop = {"kind": "terraces", "cliff_tint": Color("#a4acbe"), "top": "snow", "tree_tint_a": Color("#8fb09a"), "tree_tint_b": Color("#6a8f86"), "snow": true}
	ambient = {
		"dust": true, "fireflies": true, "clouds": true, "birds": 4, "snow": false,
		"leaf_ramp": [Color("#d9442a"), Color("#f0882e"), Color("#f6c648")], "leaf_amount": 16,
	}


## 積雪覆蓋率：西邊 0，往東漸增到 1，邊界用低頻雜訊打散成一塊一塊的殘雪。
func snow_at(p: Vector2) -> float:
	var t := (p.x + 5.0) / 20.0
	return smoothstep(0.35, 0.65, t + (FoliageField.patch(p, 0.11, 2.7) - 0.5) * 0.7)


func dirt_at(p: Vector2) -> float:
	return snow_at(p)


func can_grow(p: Vector2) -> bool:
	if path_at(p) > 0.12 or p.distance_to(CAMP) < 1.9:
		return false
	return snow_at(p) < 0.5


func grow_density(p: Vector2) -> float:
	return 1.0 - snow_at(p) * 1.6


func populate(w: GameWorld) -> void:
	# --- 西口：木拱掛燈與秋色闊葉林 ---
	w.place(SetPieces.timber_arch(3.6), WEST, 90.0)
	var autumn := [Color("#ffdad0"), Color("#ffe8c0"), Color("#fff0b0"), Color("#f0c098")]
	var leafy := [Vector2(-30, -4.5), Vector2(-23.5, 6.5), Vector2(-19, -5.0), Vector2(-15, 7.5), Vector2(-11.5, -6.5), Vector2(-7, 8.5), Vector2(-24, -11), Vector2(-14, -13), Vector2(-4, -11.5), Vector2(-20, 13)]
	for i in leafy.size():
		w.tree(leafy[i], 1.0 + 0.1 * (i % 4), autumn[i % autumn.size()], 0.0, "leaves_autumn")
	w.scatter(26, Rect2(-34, -20, 40, 40), func(rng: RandomNumberGenerator, _p: Vector2) -> Node3D:
		if rng.randf() < 0.6:
			return TreeBuilder.bush(rng.randi(), rng.randf_range(0.8, 1.3), Color("#ffe0b8").lerp(Color("#ffd0b0"), rng.randf()), "leaves_autumn")
		return PropBuilder.rock(rng.randi(), rng.randf_range(0.7, 1.3)))

	# --- 中段：古道遺蹟、營火、積水與青菇 ---
	w.place(SetPieces.ruin_arch(), Vector2(4.5, -5.6), -8.0)
	w.place(SetPieces.broken_pillar(11), Vector2(-9.5, -2.8), 30.0)
	w.place(SetPieces.broken_pillar(12), Vector2(-6.6, 4.4), 140.0)
	w.place(SetPieces.broken_pillar(13), Vector2(8.0, 3.2), 250.0)
	w.place(SetPieces.broken_pillar(14), Vector2(13.0, -3.6), 70.0)
	w.place(SetPieces.pillar(4.6), Vector2(-1.5, -5.2))
	w.place(SetPieces.fallen_log(3.2), Vector2(1.6, 4.9), 18.0)
	w.place(SetPieces.fallen_log(2.6), Vector2(-12.5, 4.2), -30.0)
	w.place(PropBuilder.campfire(), CAMP)
	w.place(SetPieces.tent(Color("#b8683c")), Vector2(-6.6, 6.4), 150.0)
	w.place(PropBuilder.crate(0.7), Vector2(-4.8, 5.6), 12.0)
	w.place(PropBuilder.crate(0.5), Vector2(-4.1, 6.2), 40.0)
	w.place(PropBuilder.barrel(), Vector2(-1.2, 5.6))
	for pd in [[Vector2(-0.4, 1.6), Vector2(1.9, 1.1)], [Vector2(-6.0, 0.6), Vector2(1.5, 0.9)], [Vector2(3.2, -1.4), Vector2(1.6, 1.0)], [Vector2(9.0, 0.9), Vector2(1.3, 0.8)], [Vector2(-11.0, 1.6), Vector2(1.2, 0.8)]]:
		w.place(SetPieces.puddle(pd[1]), pd[0], w.rng.randf() * 40.0)
	var shrooms := [Vector2(-8.6, -1.6), Vector2(2.4, 5.8), Vector2(6.4, -4.2), Vector2(-2.6, -4.4), Vector2(11.8, 3.4), Vector2(-13.6, 3.0)]
	for i in shrooms.size():
		w.place(SetPieces.mushrooms(700 + i, true), shrooms[i])
	w.place(PropBuilder.lamp_post(true), Vector2(-15.0, 2.9), 200.0)
	w.place(PropBuilder.lamp_post(false), Vector2(12.0, 2.2), 160.0)
	w.place(SetPieces.cairn(31), Vector2(15.5, 1.6))
	w.place(SetPieces.cairn(32), Vector2(-20.5, 0.2))

	# --- 東口：初雪針葉林、岩壁與山隘石門 ---
	w.place(SetPieces.pass_arch(true), EAST)
	w.place(SetPieces.brazier(), EAST + Vector2(-3.2, -2.4))
	w.place(SetPieces.brazier(), EAST + Vector2(-3.2, 2.6))
	w.place(SetPieces.rock_cliff(18.0, 6.0, 1, Color("#8e96aa"), true), Vector2(27.0, -6.6))
	w.place(SetPieces.rock_cliff(10.0, 8.0, 2, Color("#858da2"), true), Vector2(33.0, -10.5))
	w.place(SetPieces.rock_cliff(9.0, 2.5, 3, Color("#8e96aa"), true), Vector2(33.5, 9.5))
	var pines := [Vector2(8.5, -9.5), Vector2(13.5, -8.0), Vector2(17.5, -11.0), Vector2(10.5, 7.5), Vector2(15.0, 9.5), Vector2(19.5, 6.0), Vector2(22.5, 10.5), Vector2(20.0, -4.6), Vector2(6.0, 10.5), Vector2(25.5, 14.0), Vector2(3.0, -12.5), Vector2(29.5, 5.0)]
	for i in pines.size():
		var snowy: bool = snow_at(pines[i]) > 0.5
		w.conifer(pines[i], 1.1 + 0.15 * (i % 4), Color("#9fc0a4").lerp(Color("#7aa090"), (i % 3) * 0.4), snowy)
	for i in 14:
		var p := Vector2(w.rng.randf_range(8.0, 32.0), w.rng.randf_range(-15.0, 15.0))
		if path_at(p) > 0.05 or snow_at(p) < 0.6:
			continue
		w.place(SetPieces.snow_mound(800 + i, w.rng.randf_range(0.7, 1.2)), p, w.rng.randf() * 90.0)
	w.place(SetPieces.ice_spikes(41, 0.9), Vector2(22.0, 3.6))
	w.place(SetPieces.ice_spikes(42, 0.8), Vector2(18.5, -6.2))
	w.place(SetPieces.crystals(74, Color("#8fe8ff"), 0.9), Vector2(23.5, -5.0))
