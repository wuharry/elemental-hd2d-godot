extends "res://src/world/seasonal_scene.gd"
## 兩排染坊夾住北來的水流。中橋看得到木輪，南橋繞回卸貨的河埠。
const MILL := Vector2(0, -5)
const LEVEL := -0.36
const DYE_HOUSE := Vector2(7.6, -8.6)


func _init() -> void:
	super()
	id = "dye_quay"
	title = "風染水巷"
	play_half = Vector2(22, 15)
	world_size = 80
	player_start = Vector3(1.65, 0, 0.4)
	interactions = {"go_market": Vector2(-20.6, 0), "go_wind_gorge": Vector2(20.6, 0)}
	interactions["go_dyeworks"] = DYE_HOUSE + Vector2(0, 2.76)
	entry_directions["go_dyeworks"] = Vector2.DOWN
	bridges = [Rect2(-3, -2, 6, 4), Rect2(-3, 8, 6, 2)]
	paths = [
		{"pts": [Vector2(-32, 0), Vector2(32, 0)], "width": 3.4},
		{"pts": [Vector2(-13, 0), Vector2(-10, 9), Vector2(10, 9), Vector2(13, 0)], "width": 2.0},
		{"pts": [Vector2(6.9, 0), Vector2(7.6, -3.1), interactions["go_dyeworks"]], "width": 1.5},
	]
	for side: int in [-1, 1]:
		paths.append({"pts": [Vector2(side * 4, -13), Vector2(side * 4, 14)], "width": 1.45})
		houses.append(TownPieces.townhouse(Vector2(side * DYE_HOUSE.x, DYE_HOUSE.y), 47 + side, Color("#ffddac"), Color("#337279"), 2))
		houses.append(TownPieces.townhouse(Vector2(side * 13.8, -7.6), 64 + side, Color("#ebbb9e"), ROOF_RED))
		houses.append(TownPieces.townhouse(Vector2(side * 16.5, 11.4), 16 + side, Color("#efd6aa"), ROOF_SLATE, 1, 180))


func is_void(p: Vector2) -> bool:
	return absf(p.x) < 3.0


func populate(w: GameWorld) -> void:
	super.populate(w)
	var snow := season == "winter"
	TownPieces.street_gate(w, "go_market", 90, Color("#ba4d49"), true)
	w.place(TownPieces.market_stall(TownPieces.FESTIVE[3], TownPieces.CREAM, 23), Vector2(-25.5, -4.9), 22)
	w.place(TownPieces.lantern_post(), Vector2(-23.8, -3.7))
	season_tree(w, Vector2(-28.3, -7), 1.18, Color("#daef9b"))
	TownPieces.street_gate(w, "go_wind_gorge", -90, Color("#3d779a"), true)
	w.add_child(SetPieces.water_fill(Rect2(-3, -40, 6, 80), LEVEL, Vector2(0, 0.72), Color("#105065"), Color("#38b9ae")))
	w.place(SetPieces.plank_bridge(6.6, 4, snow), Vector2.ZERO)
	w.place(SetPieces.plank_bridge(6.6, 2, snow), Vector2(0, 9))
	w.place(SetPieces.dye_mill(), MILL)
	w.add_child(AmbientLife.splash(Vector3(0, LEVEL + 0.05, -4.76), 1.7))
	# 東岸的曬架讓出一條直通門墊的路，靛青和茜紅門簾與屋內染缸相呼應。
	w.place(TownPieces.inn_mat(), interactions["go_dyeworks"])
	w.place(TownPieces.hanging_banner(Color("#2257ae"), 1.23, 0.8), DYE_HOUSE + Vector2(-1.08, 2.15), 0, 1.86)
	w.place(TownPieces.hanging_banner(Color("#c0324f"), 1.23, 0.8), DYE_HOUSE + Vector2(1.52, 2.09), 0, 1.86)
	for side: int in [-1, 1]:
		var rack := Vector2(-7.75, -3.55) if side < 0 else Vector2(14.95, -3.22)
		w.place(TownPieces.dye_rack(2 + side, snow), rack, -side * 8)
		w.place(TownPieces.dye_rack(4 + side, snow), Vector2(side * 7.6, 5.6), side * 12)
		w.place(TownPieces.awning(4.5, Color("#b84a4a"), TownPieces.CREAM), Vector2(side * 13.8, -5.54), 0, 2.25)
		w.place(TownPieces.ivy(0.8, 3.7, 5 + side), Vector2(-5.82 if side < 0 else 5.47, -6.5))
		w.place(TownPieces.barrel_stack(), Vector2(side * 11.65, -3.4))
		w.place(TownPieces.pot(20 + side, 1.35), Vector2(side * 5.3, -2.6))
		w.place(TownPieces.planter(2.5, 31 + side), Vector2(side * 7.4, 3.25))
		w.place(TownPieces.seed_post(), Vector2(side * 3.36, -2.24), -90 * side)
		w.place(TownPieces.seed_post(2.05), Vector2(side * 3.36, 7.55))
		w.place(TownPieces.lantern_post(), Vector2(side * 14, 2.45))
		for z: float in [-11.5, -7.8, 3.1, 11.25]:
			w.place(TownPieces.bollard(), Vector2(side * 3.17, z))
		for p: Vector2 in [Vector2(side * 18, -5), Vector2(side * 7.4, 12.5), Vector2(side * 19, 7), Vector2(side * 14.8, -13)]:
			season_tree(w, p, 1.1, Color("#e6efa8"))
			butterfly_home(w, p, 0.8)
	w.place(TownPieces.market_stall(TownPieces.FESTIVE[2], TownPieces.CREAM, 11), Vector2(-16, 4.2), 170)
	w.place(TownPieces.cart(9), Vector2(-12.5, 7), 85)
	w.place(TownPieces.dye_rack(4, snow), Vector2(16.5, 5.5), 24)
	for i in 4:
		w.place(SetPieces.basalt_needle(i, 2.6 + i, 2.4, snow), Vector2(21 + i * 2, -5.5 - i))
	w.place(SetPieces.wind_tower(1.55), Vector2(25, -7.5), -15, 4.65)
