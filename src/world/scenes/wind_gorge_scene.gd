extends "res://src/world/seasonal_scene.gd"
## 南面吊橋越過風眼，北面窄橋穿過岩柱。西岸曬布，東岸的花燈逐漸長出根鬚。
const LEVEL := -5.1
## 西岸岩柱之間的石階，往北爬上鳴雷高地。
const STAIRS := Vector2(-14.5, -13.6)


func _init() -> void:
	super()
	id = "wind_gorge"
	title = "銅羽風峽"
	define_shortcut(WorldRoutes.GORGE_WINCH, Vector2(11.5, -10.8), Vector2.DOWN)
	play_half = Vector2(23, 15)
	world_size = 80
	player_start = Vector3(-1.9, 0, 0.48)
	interactions = {"go_dye_quay": Vector2(-21.6, 0), "go_root_hollow": Vector2(21.6, 0), "go_storm_terrace": STAIRS}
	entry_directions["go_storm_terrace"] = Vector2.DOWN
	ground["path"] = "dirt"
	bridges = [Rect2(-5, -2, 10, 4), Rect2(-5, -11, 10, 2)]
	paths = [
		{"pts": [Vector2(-34, 0), Vector2(-13, 0.8), Vector2(-6, 0), Vector2(6, 0), Vector2(14, -0.75), Vector2(32, 0)], "width": 3.1},
		{"pts": [Vector2(-13, 1), Vector2(-10, -6), Vector2(-7, -10), Vector2(8, -10), Vector2(12, -5), Vector2(14, 0)], "width": 1.9},
		{"pts": [Vector2(8, -10), Vector2(11.5, -9.8)], "width": 2.0},
		{"pts": [Vector2(-10, -6), STAIRS, STAIRS + Vector2(0, -4)], "width": 1.8},
	]


func is_void(p: Vector2) -> bool:
	return super.is_void(p) or absf(p.x) < 5.0


func populate(w: GameWorld) -> void:
	super.populate(w)
	var snow := season == "winter"
	TownPieces.street_gate(w, "go_dye_quay", 90, Color("#3d779a"), true)
	w.place(SetPieces.root_door(true), Vector2(22.65, 0), -66)
	w.add_child(SetPieces.water_fill(Rect2(-5, -40, 10, 80), LEVEL, Vector2(0, 0.85), Color("#16244a"), Color("#318693")))
	w.place(SetPieces.rope_bridge(10.6, 4, snow), Vector2.ZERO)
	w.place(SetPieces.plank_bridge(10.6, 2, snow), Vector2(0, -10))
	for p: Vector2 in [Vector2(0.45, -5.85), Vector2(-1.95, -15.5)]:
		var far := p.y < -10
		var height := 7.6 if far else 5.44
		w.place(SetPieces.basalt_needle(7 if far else 3, height, 4.0, snow), p, 0, LEVEL)
		w.place(SetPieces.wind_tower(1.66 if far else 2.58), p, -18 if far else 0, LEVEL + height)
	for side: int in [-1, 1]:
		for i in 10:
			var h := 2.9 + sin(i * 7.0 + side) * 1.6
			w.place(SetPieces.basalt_needle(i + 12, h, 2.6, snow), Vector2(side * 4.24, -14 + 3 * i), 0, LEVEL)
		for i in 6:
			if side < 0 and i in [2, 3]:
				continue
			var p := Vector2(side * (7 + i * 3), -15 + 1.2 * sin(i * 3.8))
			w.place(SetPieces.basalt_needle(10 + side + i, 5.2 + cos(i * 2.1 + side) * 3.8, 4.2, snow), p)
		w.place(TownPieces.seed_post(3.1), Vector2(side * 5.5, -2.45), -side * 90)
		w.place(TownPieces.seed_post(), Vector2(side * 5.5, -11.45))
		w.place(TownPieces.banner_post(Color("#cc6239"), 3.4), Vector2(side * 7.4, -3.4))
		w.place(PropBuilder.rock(7 + side, 1.5), Vector2(side * 6.5, 3.3))
		w.place(SetPieces.cairn(10 + side), Vector2(side * 11, 3.9))
		for p: Vector2 in [Vector2(side * 7, -6.7), Vector2(side * 12, 8), Vector2(side * 18, 5.6), Vector2(side * 17, -9.5)]:
			season_tree(w, p, 0.9, Color("#c0dda3"))
			butterfly_home(w, p, 0.8)
		for i in 5:
			w.conifer(Vector2(side * (6.6 + i * 3.5), 11.75 + 1.25 * sin(i)), 1.18, Color("#99bec1"), snow)
			w.place(PropBuilder.rock(i, 1.0 + 0.38 * i), Vector2(side * (6 + i * 3.75), 13.5))
	w.place(SetPieces.pass_arch(snow), STAIRS, 90)
	w.place(TownPieces.banner_post(Color("#d6a83a"), 3.2), STAIRS + Vector2(2.6, 1.4))
	w.place(TownPieces.dye_rack(4, snow), Vector2(-17.5, -3.8), 7)
	w.place(TownPieces.seed_post(), Vector2(-24, -3.1))
	w.place(TownPieces.dye_rack(3, snow), Vector2(-27.5, -4.7), -18)
	w.place(TownPieces.cart(13), Vector2(-15, 4.1), 116)
	w.place(SetPieces.lantern_root(1, 0.93, 8), Vector2(17.6, -5.5))
	for i in 5:
		w.place(SetPieces.mushrooms(17 + i, true), Vector2(14.8 + i * 1.7, -3.95 - 0.6 * sin(i)))
		w.place(SetPieces.basalt_needle(i, 4.8 + sin(i), 3.6, snow), Vector2(23.8, -6 - i * 2.5))
	# 花門外的岩柱夾住土路，中央仍看得見延伸進根窟的路面。
	w.place(SetPieces.basalt_needle(21, 4.15, 3.9, snow), Vector2(25, -4.2))
	w.place(SetPieces.basalt_needle(23, 2.7, 3.8, snow), Vector2(25.6, 3.9))
	w.place(SetPieces.basalt_needle(24, 5.9, 4.8, snow), Vector2(28.1, -3.6))
	w.place(SetPieces.lantern_root(-1, 1.13, 12), Vector2(24.4, -3.6))
