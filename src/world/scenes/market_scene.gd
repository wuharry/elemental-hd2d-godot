extends "res://src/world/seasonal_scene.gd"
## 市集沿東西舊驛道展開，南邊是卸貨碼頭與跨河橋。

const FruitRoute := preload("res://src/world/market_route.gd")

func _init() -> void:
	super()
	id = "market"
	title = "彩棚市集"
	play_half = Vector2(25, 18)
	player_start = Vector3(1, 0, 1)
	interactions = {"go_village": Vector2(-23.6, 0), "go_dye_quay": Vector2(23.6, -1)}
	entry_directions["go_dye_quay"] = Vector2.LEFT
	summer_greenery = Color("#e2f6b0")
	river_side = 1
	river_crossing("go_plaza", 10.0)
	paths = [
		{"pts": [Vector2(-36, 0), Vector2(-7, 0), Vector2(9, 0), Vector2(19, -1), Vector2(34, -1)], "width": 5.8},
		{"pts": [Vector2(9, 0), Vector2(10, 6), Vector2(10, 22)], "width": 3.4},
		{"pts": [Vector2(-14, 0), Vector2(-14, 9), Vector2(17, 9), Vector2(19, -1)], "width": 2.0},
		{"pts": [Vector2(-12, 0), Vector2(-12, -11), Vector2(15, -11), Vector2(15, 0)], "width": 2.0},
	]
	var walls := ["#e6ccf2", "#ffdea3", "#f6c6ae", "#b5dfcb", "#ffe6b3", "#d6cef2", "#e4c5ab"]
	var roofs := [ROOF_SLATE, ROOF_RED, Color("#337879"), ROOF_BROWN]
	for i in 7:
		var x: float = [-20, -7.5, -1.5, 4.5, 10.5, 19.5, -16][i]
		var z := -6.6 if i != 6 else -14.0
		houses.append(TownPieces.townhouse(Vector2(x, z), 31 + i, Color(walls[i]), roofs[i % 4], 2 if i % 2 else 1))
	for i in 5:
		houses.append(TownPieces.townhouse(Vector2(-8 + i * 6, -15), 51 + i, Color(walls[i]), roofs[(i + 2) % 4]))


func populate(w: GameWorld) -> void:
	super.populate(w)
	TownPieces.street_gate(w, "go_village", 90)
	var gate: Vector2 = interactions["go_village"]
	FruitRoute.opposite_shop(w, gate, true)
	w.place(FruitRoute.fruit_stall(true, true), gate + FruitRoute.VILLAGE_STALL, -8)
	TownPieces.street_gate(w, "go_dye_quay", -90, Color("#ba4d49"), true)
	w.place(TownPieces.dye_rack(3, season == "winter"), Vector2(28.7, -5.6), -14)
	w.place(TownPieces.barrel_stack(), Vector2(26.6, -4.7))
	season_tree(w, Vector2(31.7, -7.4), 1.24, Color("#e6efa8"))
	w.place(TownPieces.seed_post(), Vector2(20.5, 1.35))
	var signs := ["inn", "bakery", "potion", "item", "smith", "inn"]
	for i in 6:
		var front: Vector2 = houses[i]["pos"] + Vector2(0, 2.0)
		w.place(TownPieces.shop_sign(signs[i]), front, 0, 2.6)
		w.place(TownPieces.awning(3.7, TownPieces.FESTIVE[i], TownPieces.CREAM), front, 0, 1.98)
		w.place(TownPieces.pot(i), front + Vector2(-1.9, 0.7))
		w.place(TownPieces.planter(1.3, i), front + Vector2(1.4, 0.5))
		if i == 0:
			w.place(TownPieces.hanging_banner(FruitRoute.JADE, 0.82, 0.53), front + Vector2(-1.16, 0.8), 0, 1.68)
		if i in [1, 3, 5]:
			w.place(TownPieces.ivy(0.68, 2.7, i), front + Vector2(2.05, 0.05))
	# 連排店面間的小樹可從街道中央看清季節，留出主路和門口。
	for x: float in [-4.5, 1.5, 7.5]:
		season_tree(w, Vector2(x, -4.0), 0.62, Color("#daef9b"))
	for i in 6:
		var x: float = [-18, -9, -5, 4, 14, 19][i]
		if i == 0:
			w.place(FruitRoute.fruit_stall(false), gate + FruitRoute.MARKET_STALL, 188)
		else:
			w.place(TownPieces.market_stall(TownPieces.FESTIVE[i], TownPieces.CREAM, i), Vector2(x, 3.8), 170 if i % 2 else 188)
		w.place(TownPieces.barrel_stack(), Vector2(x + 0.6, 5.6))
	for i in 5:
		var x := -15.5 + i * 7.5
		w.place(TownPieces.festival_pole(3.6, i), Vector2(x, -2.55))
		if i < 4:
			w.place(TownPieces.bunting(7.5, i), Vector2(x, -2.55), 0, 3.5)
		w.place(PropBuilder.lamp_post(i == 2), Vector2(x, 2.35))
	for x: float in [-21, -10, -2, 5.25, 16.1, 22]:
		season_tree(w, Vector2(x, 11.6), 0.74 if absf(x - 10.0) < 7.0 else 0.86, Color("#ffe4a5"))
		w.place(TownPieces.bench(), Vector2(x, 10.7), 180)
	w.place(TownPieces.cart(22), Vector2(-1, 4.2), 105)
	w.place(TownPieces.notice_board(), Vector2(12.8, 7), -30)
	w.place(TownPieces.long_table(4, 8), Vector2(-4, 7))
	w.place(TownPieces.bar_counter(), Vector2(17, 6.6), -90)
	w.place(TownPieces.lantern_post(), Vector2(-11, -9))
	w.place(TownPieces.lantern_post(), Vector2(13, -9))
	# 西口南側的兩棵前景樹讓開看向村莊的斜俯視線。
	for p: Vector2 in [Vector2(-21.55, 7.25), Vector2(-16, -6), Vector2(22, -13), Vector2(-21, -12), Vector2(-12.4, 6.8)]:
		season_tree(w, p, 0.73 if p.y > 0 else 1.15, Color("#e5efa6"))
		butterfly_home(w, p, 0.7)
