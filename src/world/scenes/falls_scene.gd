extends "res://src/world/seasonal_scene.gd"
## 林地支流從北崖流下。兩座橋分別穿過瀑布水霧與下游的蘑菇林。
const CHANNEL := Rect2(-4, -12, 8, 60)
const WATERFALL := Vector2(0, -11.65)


func _init() -> void:
	super()
	id = "falls"
	title = "螢光瀑谷"
	define_shortcut(WorldRoutes.SLUICE, Vector2(1.5, -10.0), Vector2.RIGHT)
	play_half = Vector2(25, 17)
	player_start = Vector3(3.0, 0, -0.3)
	interactions = {"go_forest": Vector2(-13, -15.6), "go_plaza": Vector2(23.6, 1)}
	# 沿林道正中進入，避免斜向出生點走入瀑布西崖的鏡頭死角。
	entry_directions["go_forest"] = Vector2.DOWN
	bridges = [Rect2(-4, -2, 8, 4), Rect2(-4, 9, 8, 2), Rect2(0, -10, 4, 3)]
	paths = [
		{"pts": [Vector2(-13, -24), Vector2(-13, -7), Vector2(-9, 0), Vector2(6, 0), Vector2(16, 1), Vector2(32, 1)], "width": 2.6},
		{"pts": [Vector2(-13, -7), Vector2(-19, 1), Vector2(-13, 10), Vector2(11, 10), Vector2(16, 1)], "width": 1.9},
		{"pts": [Vector2(3.9, -8.65), Vector2(7, -7.5)], "width": 1.65},
		{"pts": [Vector2(7, 0), Vector2(8, -7), Vector2(15, -5), Vector2(16, 1)], "width": 1.7}
	]
	ground["path"] = "dirt"
	ground["base_tint"] = Color("#a3d2bc")
	grass_tints = [Color("#7cb697"), Color("#bde49d"), Color("#80caa9")]


func is_void(p: Vector2) -> bool:
	return CHANNEL.has_point(p)


func populate(w: GameWorld) -> void:
	super.populate(w)
	var snowy := season == "winter"
	TownPieces.falls_trail(w, "go_forest")
	TownPieces.street_gate(w, "go_plaza", 90, Color("#419b9b"))
	w.add_child(SetPieces.water_fill(CHANNEL, -0.4, Vector2(0, 0.65)))
	w.place(SetPieces.waterfall(6, 6.8, ground["base"], 3.1), WATERFALL, 0, -0.42)
	w.add_child(AmbientLife.splash(Vector3(-1.65, -0.22, -11.1), 2.9))
	w.place(SetPieces.plank_bridge(8.6, 4, snowy), Vector2.ZERO)
	w.place(SetPieces.rope_bridge(8.6, 2, snowy), Vector2(0, 10))
	for i in 3:
		w.place(PropBuilder.rock(80 + i, 1.45), Vector2(i * 1.25 - 2.5, -11.1 + sin(i) * 0.4), 15 * i, -0.62)
		w.add_child(AmbientLife.splash(Vector3(i * 1.25 - 2.5, -0.28, -10.7), 0.9))
	w.place(SetPieces.ruin_arch(snowy), Vector2(12, -9))
	w.place(PropBuilder.campfire(), Vector2(-13, 4))
	for side: float in [-1, 1]:
		w.place(SetPieces.rock_cliff(5, 4.6, int(52 + side), Color("#87988d"), snowy), Vector2(side * 7.5, -12))
		if snowy:
			for bank_z: float in [-8.5, -4.7, 4.4, 7.2]:
				if side > 0 and bank_z == -8.5:
					continue
				w.place(SetPieces.snow_mound(int(80 + bank_z * side), 0.86), Vector2(side * 4.6, bank_z))
		w.place(PropBuilder.lamp_post(true), Vector2(side * 4.7, -2.25))
		w.place(TownPieces.lantern_post(), Vector2(side * 4.7, 11.6))
		for i in 7:
			var z := -10 + i * 4
			if i != 5:
				w.place(PropBuilder.rock(34 + i, 0.8), Vector2(side * 3.45, z), i * 21, -0.48)
			w.place(SetPieces.mushrooms(18 + i, true), Vector2(side * 5.1, z + 0.25))
		for i in 8:
			var p := Vector2(side * (20 + i % 3), -14 + i * 4)
			if not can_grow(p) or p.distance_to(interactions["go_plaza"]) < 6.5:
				continue
			season_tree(w, p, 1.2, Color("#aaddbd"), i % 2 == 0)
			w.place(SetPieces.mushrooms(64 + i, true), p + Vector2(0.8, 0.5))
	# 西北岸的樹靠近水邊，讓開北口落點到鏡頭之間的視線。
	for p in [Vector2(-6.15, -4.8), Vector2(-8, 5), Vector2(14, 6), Vector2(9.6, -12.8), Vector2(-16, -10), Vector2(17, 11), Vector2(-18, 13)]:
		season_tree(w, p, 1.25, Color("#b7e1ae"))
		butterfly_home(w, p, 1.0)
	for i in 12:
		var x := -22 + i * 4
		if absf(x) > 5:
			w.conifer(Vector2(x, 15.5), 1.2, Color("#7cad88"), snowy)
	# 東端透過同一面藍綠旗與鋪磚預告城鎮。
	w.place(TownPieces.paving(Vector2(4.2, 2.2), 5), Vector2(20, 1))
	w.place(TownPieces.lantern_post(), Vector2(18.3, 2.85))
	w.place(SetPieces.broken_pillar(14), Vector2(18, -2))
	w.place(SetPieces.broken_pillar(15), Vector2(-16, -13))
	w.place(PropBuilder.lamp_post(false), Vector2(14, -6))
