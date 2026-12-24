extends SceneDef
## 鳴雷高地：銅羽風峽北岸爬上來的玄武岩台地，雷雲壓得很低。
## 北緣的斷崖遠眺河岸鐘塔；東端是雷神遺跡，西側石堆旁有守夜營地。風峽上方的支線，原路折返。

const SOUTH := Vector2(-8, 14.6)
const LOOKOUT := Rect2(-6, -32, 14, 18)
const STONE := Vector2(-15, -5.4)
const RUIN := Vector2(15, -10.5)


func _init() -> void:
	id = "storm_terrace"
	title = "鳴雷高地"
	world_size = 96
	play_half = Vector2(26, 16)
	player_start = Vector3(-6.5, 0, 9.0)
	interactions["go_wind_gorge"] = SOUTH
	entry_directions["go_wind_gorge"] = Vector2.UP
	env_props = [
		{"kind": "puddle", "pos": Vector2(2.5, 1.2), "radius": 1.4, "spawn_mesh": true},
		{"kind": "puddle", "pos": Vector2(9.5, -3.5), "radius": 1.3, "spawn_mesh": true},
		{"kind": "brazier", "pos": Vector2(-3.6, 6.4), "lit": false},
	]
	encounters = [
		{"kind": "stone_golem", "pos": Vector2(3.0, 0.4), "level": 7, "facing": Vector2.DOWN},
		{"kind": "frost_sentinel", "pos": Vector2(11.5, -4.5), "level": 8, "facing": Vector2.LEFT,
			"social": "squad", "group_id": "ruin_guard", "role": "sentry", "report_range": 12.0},
		{"kind": "mire_slime", "pos": Vector2(15.0, -6.8), "level": 7, "facing": Vector2.DOWN,
			"social": "squad", "group_id": "ruin_guard", "role": "guard"},
	]
	paths = [
		{"pts": [SOUTH + Vector2(0, 4), SOUTH, Vector2(-7, 8), Vector2(-3, 3), Vector2(4, 0.5), Vector2(10, -3.5), Vector2(15, -6.5), RUIN], "width": 2.6},
		{"pts": [Vector2(-7, 8), Vector2(-13, 2), STONE + Vector2(0, 1)], "width": 2.0},
		{"pts": [Vector2(-13, 2), Vector2(-8, -9), Vector2(2, -12), Vector2(10, -9), Vector2(10, -3.5)], "width": 1.8},
	]
	dirt_spots = [{"c": Vector2(3, -12.5), "r": 3.0}, {"c": Vector2(-20, 8), "r": 2.6}]
	ground = {
		"base": "grass_ground_autumn", "base_tint": Color("#c8c09c"),
		"dirt": "stone_wall", "dirt_tint": Color("#77708a"),
		"path": "flagstone", "path_tint": Color("#cfc7bc"), "path_roughness": 0.55,
		"side": "stone_wall", "side_tint": Color("#6d6884"),
	}
	grass_count = 26000
	flower_count = 1200
	flower_atlas = "flowers_autumn"
	grass_atlas = "grass_tuft_autumn"
	grass_tints = [Color("#c8b878"), Color("#a6a26e"), Color("#e0cc88")]
	backdrop = {"kind": "terraces", "cliff_tint": Color("#7a7590"), "top": "grass_ground_autumn",
		"tree_tint_a": Color("#9aa47a"), "tree_tint_b": Color("#6f7d6a"), "snow": false}
	ambient = {"dust": true, "fireflies": false, "clouds": true, "birds": 4, "snow": false,
		"leaf_ramp": [Color("#e0b048"), Color("#f2d27a"), Color("#a06a3a")], "leaf_amount": 16}


func is_void(p: Vector2) -> bool:
	return super.is_void(p) or LOOKOUT.has_point(p)


func can_grow(p: Vector2) -> bool:
	return super.can_grow(p) and p.distance_to(STONE) > 2.4 and p.distance_to(RUIN) > 3.0


func populate(w: GameWorld) -> void:
	# 南口：從風峽爬上來的石階與藍旗，跟對岸同一面旗。
	w.place(SetPieces.pass_arch(false), SOUTH, 90)
	w.place(TownPieces.banner_post(Color("#3d779a"), 3.2), SOUTH + Vector2(-3.0, -1.2))
	w.place(TownPieces.banner_post(Color("#3d779a"), 3.2), SOUTH + Vector2(3.0, -1.2))
	w.place(PropBuilder.lamp_post(true), Vector2(-4.5, 9.5), 160)
	w.place(PropBuilder.campfire(), Vector2(-9.8, 7.0))
	w.place(SetPieces.tent(Color("#7a6a58")), Vector2(-13.0, 9.5), 200)
	w.place(PropBuilder.crate(0.7), Vector2(-11.2, 11.2), 20)
	# 北緣斷崖：遠眺鐘塔。
	w.place(TownPieces.clock_valley(), Vector2(LOOKOUT.get_center().x, LOOKOUT.end.y - 6.5), 0, -7.4)
	for x: float in [-9.0, 10.5]:
		w.place(SetPieces.broken_pillar(int(x) + 60), Vector2(x, -13.0), x * 9)
	# 雷台：玄武岩柱圍著三座銅風輪，風輪一直在轉。
	for i in 7:
		var x := -22.0 + i * 7.0
		if absf(x - 1.0) < 9.0:
			continue
		w.place(SetPieces.basalt_needle(70 + i, 4.5 + sin(i * 1.7) * 2.0, 3.6), Vector2(x, -15.2 + cos(i) * 0.6))
	for p: Vector2 in [Vector2(-21, -2), Vector2(21, 3), Vector2(19, 10)]:
		w.place(SetPieces.basalt_needle(int(p.x * 3 + p.y), 3.4, 3.0), p)
	w.place(SetPieces.wind_tower(1.8), Vector2(-20.5, -7.5), 12)
	w.place(SetPieces.wind_tower(2.2), Vector2(22.0, -11.5), -18)
	w.place(SetPieces.wind_tower(1.5), Vector2(6.0, 10.5), 4)
	# 東端的雷神遺跡：一圈斷柱與發光的黃晶。
	w.place(SetPieces.vine_colonnade(231, 4.2, 4.2), Vector2(8.5, -9.5), -6)
	w.place(SetPieces.crystals(232, Color("#ffd65c"), 1.1), Vector2(19.0, -7.0))
	w.place(SetPieces.crystals(233, Color("#ffe48a"), 0.85), Vector2(4.5, -6.5))
	w.place(SetPieces.brazier(), RUIN + Vector2(-3.0, 2.0))
	w.place(SetPieces.brazier(), RUIN + Vector2(3.0, 2.0))
	w.place(SetPieces.crystals(234, Color("#ffd65c"), 1.7), RUIN + Vector2(0, -1.0))
	w.place(SetPieces.puddle(Vector2(2.6, 1.3)), Vector2(2.5, 1.2), 12)
	w.place(SetPieces.puddle(Vector2(2.2, 1.1)), Vector2(9.5, -3.5), -8)
	# 石堆旁的守夜營地。
	w.place(SetPieces.cairn(240), STONE)
	w.place(PropBuilder.lamp_post(true), STONE + Vector2(2.6, 1.4), 30)
	w.place(SetPieces.fallen_log(3.0), Vector2(-18.5, 6.0), 20)
	for i in 6:
		var p := Vector2(-23.0 + i * 9.0, 13.8 - (i % 2) * 1.2)
		if p.distance_to(SOUTH) > 4.0:
			w.tree(p, 1.0 + 0.1 * (i % 3), Color("#ffe0a8"), 0.0, "leaves_autumn")
	w.scatter(26, Rect2(-25, -14, 50, 29), func(rng: RandomNumberGenerator, p: Vector2) -> Node3D:
		if p.distance_to(RUIN) < 4.5 or p.distance_to(STONE) < 4.0 or p.distance_to(SOUTH) < 4.0:
			return null
		if rng.randf() < 0.55:
			return PropBuilder.rock(rng.randi(), rng.randf_range(0.7, 1.3))
		return TreeBuilder.bush(rng.randi(), rng.randf_range(0.8, 1.2), Color("#ffe0b8"), "leaves_autumn"))
