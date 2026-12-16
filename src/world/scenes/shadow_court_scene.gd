extends SceneDef
## 水閘背後的舊泵房。從左側維修梯下來，沿暗紅地毯到情報桌。
const RETURN := Vector2(-6.8, -4.62)
const COUNTER := Vector2(1.8, -2.58)


func _init() -> void:
	id = "shadow_court"
	title = "刺客庭院"
	play_half = Vector2(12, 8)
	world_size = 40.0
	outer_ground = false
	player_start = Vector3(-6.8, 0, -1.97)
	interactions = {"go_sewer": RETURN, "shadow_court": COUNTER}
	paths = [
		{"pts": [RETURN, Vector2(-6.8, -0.3), Vector2(1.8, -0.3), COUNTER], "width": 2.35},
		{"pts": [COUNTER, Vector2(1.8, 4.0), Vector2(7.25, 4.0)], "width": 2.3},
	]
	ground = {
		"base": "brick", "base_tint": Color("#968790"), "base_roughness": 0.53,
		"dirt": "flagstone", "dirt_tint": Color("#898084"),
		"path": "flagstone", "path_tint": Color("#a99a9b"), "path_roughness": 0.42,
		"side": "brick", "side_tint": Color("#555369"),
	}
	grass_count = 0
	flower_count = 0
	backdrop = {"kind": "walls", "wall": "brick", "wall_tint": Color("#878095"),
		"height": 8.0, "skylight": Rect2(-8.9, -7.65, 6.45, 6.65)}
	ambient = {"dust": true}


func is_void(p: Vector2) -> bool:
	return absf(p.x) > 13 or absf(p.y) > 9


func populate(w: GameWorld) -> void:
	w.place(SetPieces.well_ladder(), RETURN + Vector2(0, -1.76))
	w.place(SetPieces.wall_torch(), Vector2(-8.87, -6.9), 0, 1.08)
	w.place(SetPieces.puddle(Vector2(3.6, 1.25)), Vector2(-6.6, -3.1))
	w.add_child(AmbientLife.drips(Vector3(-6.6, 4.5, -3.1), Vector3(1.4, 0.25, 0.47)))
	w.add_child(AmbientLife.splash(Vector3(-6.4, 0.0, -3.1), 1.7))
	w.place(SetPieces.runner(7.46, Color("#982438")), Vector2(1.8, -0.49))
	w.place(SetPieces.station(true), COUNTER + Vector2(0, -1.78))
	w.place(SetPieces.gear(1.71, 0.34, Color("#a77b47"), 0.10), Vector2(1.8, -6.75), 0, 3.88).rotation_degrees.x = 90
	for side: int in [-1, 1]:
		var x := 1.8 + side * 2.81
		w.place(SetPieces.banner(Color("#ae2735"), 3.35), Vector2(x, -5.87), 0, 4.87)
		w.place(SetPieces.pillar(6.7), Vector2(x, -6.35))
		w.place(TownPieces.lantern_post(1.6), Vector2(x, 3.42))
		w.place(SetPieces.drain_pipes(10.2), Vector2(side * 11.48, -0.5), 90, 3.3)
		w.place(SetPieces.wall_torch(), Vector2(side * 10.95, -1.4), -side * 90, 1.54)
		w.place(SetPieces.chain(4.6), Vector2(side * 9.15, 6.75), 0, 6.9)
		w.place(SetPieces.timber_support(3.4, 4.6, false), Vector2(side * 7.7, 6.52))
		w.place(TownPieces.barrel_stack(), Vector2(side * 9.55, 4.32), 24 * side)
		w.place(PropBuilder.crate(), Vector2(side * 8.33, 4.75), -15 * side)
	w.place(SetPieces.wall_torch(), Vector2(-2.59, -6.31), 0, 1.46)
	w.place(SetPieces.wall_torch(), Vector2(6.64, -5.89), 0, 1.24)
	w.place(SetPieces.wall_torch(), Vector2(1.8, -6.14), 0, 2.84)
	w.place(TownPieces.lantern_post(1.56), Vector2(-3.12, 2.82))
	w.place(SetPieces.puddle(Vector2(2.63, 0.94)), Vector2(-2.24, 1.45))
	w.place(SetPieces.puddle(Vector2(2.34, 1.02)), Vector2(6.12, -3.85))
	w.place(SetPieces.cabinet(202, false), Vector2(-3.3, -6.36))
	w.place(SetPieces.cabinet(203, false), Vector2(7.25, -6.36))
	w.place(SetPieces.cabinet(204, false), Vector2(10.0, -5.5), -34)
	w.place(TownPieces.notice_board(), Vector2(-4.22, 2.95), -8)
	w.place(TownPieces.long_table(3.1, 32), Vector2(7.7, -1.52), 90)
	w.place(SetPieces.candles(3), Vector2(7.7, -0.54), 0, 0.88)
	w.place(TownPieces.bench(), Vector2(6.58, -1.67), 90)
	w.place(TownPieces.paving(Vector2(4.2, 3.2), 46, Color("#b1846b")), Vector2(-7.09, 3.98))
	w.place(SetPieces.brazier(), Vector2(-7.09, 3.98))
	w.place(TownPieces.bench(2.2), Vector2(-7.09, 5.25))
