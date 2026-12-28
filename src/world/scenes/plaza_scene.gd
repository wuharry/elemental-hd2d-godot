extends "res://src/world/seasonal_scene.gd"
## 北岸兩座橋在鐘樓下匯合。西邊沿河溯溪，東邊是露天茶座。

const Clockwork := preload("res://src/world/clocktower_pieces.gd")
const TOWER := Vector2(-4, -6.5)


func _init() -> void:
	super()
	id = "plaza"
	title = "河岸鐘塔廣場"
	play_half = Vector2(24, 18)
	player_start = Vector3(3.0, 0, -0.4)
	summer_greenery = Color("#cee59c")
	river_side = -1
	define_shortcut(WorldRoutes.LIFT, Vector2(-4, -3))
	river_crossing("go_village", -10)
	river_crossing("go_market", 12)
	interactions["go_falls"] = Vector2(-22.6, 1)
	# 正面是往地下城的吊籠，星象室走側門，出門面向東街。
	interactions["go_clocktower"] = TOWER + Vector2(2.33, 0)
	entry_directions["go_clocktower"] = Vector2.RIGHT
	paths = [
		{"pts": [Vector2(-34, 1), Vector2(-8, 1), Vector2(0, 3), Vector2(9, 1), Vector2(18, 1)], "width": 3.2},
		{"pts": [Vector2(-10, -23), Vector2(-10, -6), Vector2(-6, 1), Vector2(-4, 10), Vector2(9, 10), Vector2(12, 1), Vector2(12, -23)], "width": 2.8},
		{"pts": [Vector2(-18, -9), Vector2(18, -9)], "width": 2.1},
		{"pts": [TOWER, Vector2(0.95, -6.5), Vector2(0.95, -4.5)], "width": 1.89},
	]
	houses = [
		TownPieces.townhouse(Vector2(-16, -5), 51, Color("#f7d7aa"), ROOF_SLATE, 2, 10),
		TownPieces.townhouse(Vector2(6.8, -5), 53, Color("#ffccb8"), ROOF_RED),
		TownPieces.townhouse(Vector2(17, -5), 55, Color("#dad1f2"), ROOF_SLATE, 2, -12),
		TownPieces.townhouse(Vector2(-16, 10), 56, Color("#dbe4b6"), ROOF_RED, 1, 40),
		TownPieces.townhouse(Vector2(19, 10), 57, Color("#ffe4bc"), ROOF_BROWN, 1, -68),
	]


func can_grow(p: Vector2) -> bool:
	if Rect2(-2.6, -7.72, 4.56, 2.64).has_point(p):
		return false
	return (absf(p.x) > 6.3 or absf(p.y) > 5.3) and super.can_grow(p)


func populate(w: GameWorld) -> void:
	super.populate(w)
	TownPieces.street_gate(w, "go_falls", 90, Color("#419b9b"))
	# 留出鐘塔前的井口，鋪面不跨過中空井道。
	w.place(TownPieces.paving(Vector2(12, 7.5), 42), Vector2(0, 1.25))
	w.place(TownPieces.paving(Vector2(7.45, 2.0), 53), Vector2(2.25, -3.9))
	w.place(TownPieces.fountain(), Vector2.ZERO)
	for side: float in [-1, 1]:
		w.add_child(AmbientLife.splash(Vector3(0.9 * side, 0.49, 0), 0.18))
		w.place(TownPieces.festival_pole(3.4, int(2 + side)), Vector2(0.75 + side * 2.5, -2.8))
	w.place(TownPieces.bunting(5, 4), Vector2(-1.75, -2.8), 0, 3.28)
	w.place(TownPieces.clock_tower(season == "winter"), TOWER)
	w.place(Clockwork.side_door(), TOWER + Vector2(1.67, 0), 90)
	w.place(TownPieces.inn_mat(), interactions["go_clocktower"], 90)
	w.place(TownPieces.paving(Vector2(3.6, 0.65), 56), Vector2(-4, -2.42))
	for i in 8:
		var a := TAU * i / 8 + PI / 8
		w.place(TownPieces.bollard(), Vector2.from_angle(a) * 2.65)
	for side: float in [-1, 1]:
		for z: float in [-3.7, 4.1]:
			if side < 0 and z < 0:
				continue
			w.place(TownPieces.lantern_post(2.6), Vector2(side * 5, z))
			w.place(TownPieces.planter(1.6, int(z + 10), true), Vector2(side * 3.4, z))
		w.place(TownPieces.bench(2), Vector2(side * 6.55, -1.7), -90 * side)
		w.place(TownPieces.banner_post(Color("#408b97")), Vector2(side * 7, 3))
		for x: float in [3, 9, 14]:
			season_tree(w, Vector2(side * x, 14.5), 1.05, Color("#ddeca2"))
	# 橋頭兩側用較低的行道樹，讓玩家在對岸能看清橋面與燈柱。
	for x: float in [-20, -15.1, -4.7, 2, 6.2, 18.2, 21]:
		var near_bridge := minf(absf(x + 10.0), absf(x - 12.0)) < 6.5
		season_tree(w, Vector2(x, -11.5), 0.69 if near_bridge else 0.95, Color("#d5edb4"))
		w.place(TownPieces.bench(), Vector2(x, -10.6))
	for i in 3:
		var p := Vector2(15 + (i % 2) * 4, 4 + i * 2)
		w.place(TownPieces.cafe_table(TownPieces.FESTIVE[i], TownPieces.CREAM), p)
		w.place(TownPieces.pot(i), p + Vector2(1.5, 0))
		w.place(TownPieces.hedge(3.2, i), Vector2(-12 + i * 4, 12))
	# 西行先看見瀑谷的螢菇和殘柱，再從石板街轉入土路。
	w.place(SetPieces.broken_pillar(18), Vector2(-13, 3.3))
	w.place(SetPieces.mushrooms(28, true), Vector2(-13.6, 2.9))
	w.place(SetPieces.mushrooms(17, true), Vector2(-18, -1.1))
	w.place(TownPieces.cart(8), Vector2(-12, 5), 50)
	w.place(TownPieces.lantern_post(), Vector2(-12, 3))
	w.place(TownPieces.lantern_post(), Vector2(17, 2))
	w.place(TownPieces.mage_statue(), Vector2(3, 12))
	for p: Vector2 in [Vector2(-20.75, 8.6), Vector2(-9, 8), Vector2(12.8, 6), Vector2(20, -1)]:
		season_tree(w, p, 0.72 if p.x < -18.0 else 1.15, Color("#ceeca8"), false)
		butterfly_home(w, p, 0.8)
