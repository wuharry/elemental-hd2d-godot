extends SceneDef
## 古樹下的環形書庫。西側結界是回森林的路，工作台在樹根與兩排藏書之間。
const RETURN := Vector2(-5.85, -4.78)
const DESK := Vector2(1.4, -2.0)
const RUG := Rect2(-0.35, -3.85, 3.5, 6.1)


func _init() -> void:
	id = "workshop"
	title = "魔法工坊"
	play_half = Vector2(11, 8)
	world_size = 40.0
	outer_ground = false
	player_start = Vector3(-5.85, 0, -2.13)
	interactions = {"go_forest": RETURN, "mage_workshop": DESK}
	paths = [
		{"pts": [RETURN, Vector2(-5.85, -1.8), DESK], "width": 1.9},
		{"pts": [Vector2(-6, -1.8), Vector2(-3, 2), Vector2(6, 2)], "width": 1.4},
	]
	ground = {
		"base": "planks", "base_tint": Color("#c1937d"), "base_roughness": 0.72,
		"dirt": "grass_ground", "dirt_tint": Color("#8a9d8b"),
		"path": "flagstone", "path_tint": Color("#f6dbc6"),
		"side": "stone_wall", "side_tint": Color("#827592"),
	}
	dirt_spots = [{"c": Vector2(1.35, -6), "r": 2.5}, {"c": Vector2(-8.8, 3.2), "r": 3.6}]
	grass_count = 720
	flower_count = 190
	backdrop = {"kind": "walls", "wall": "stone_wall", "wall_tint": Color("#9e91ae"),
		"height": 8.2, "skylight": Rect2(-1.6, -7.3, 6.5, 7.5)}
	ambient = {"dust": true, "fireflies": true, "petals": true}


func is_void(p: Vector2) -> bool:
	return absf(p.x) > 12 or absf(p.y) > 9


func can_grow(p: Vector2) -> bool:
	return not RUG.grow(0.32).has_point(p) and dirt_at(p) > 0.45 and path_at(p) < 0.1


func grow_density(p: Vector2) -> float:
	return dirt_at(p)


func populate(w: GameWorld) -> void:
	w.place(SetPieces.vine_colonnade(231, 4.0, 4.6), RETURN + Vector2(0, -1.45))
	w.place(SetPieces.ward(), RETURN + Vector2(0, -1.34))
	w.place(SetPieces.runner(RUG.size.y, Color("#6144a5")), RUG.get_center())
	w.place(SetPieces.station(false), DESK + Vector2(0, -1.32))
	w.place(TreeBuilder.broadleaf(203, 1.3, Color("#82cbaa")), Vector2(1.4, -6.4))
	w.place(TreeBuilder.broadleaf(211, 1.18, Color("#65a898")), Vector2(-8.8, 4.8))
	w.place(SetPieces.mushrooms(712, true), Vector2(-7.9, 3.2))
	w.place(TownPieces.pot(54, 1.1), Vector2(-3.6, -4.56))
	for side: int in [-1, 1]:
		w.place(SetPieces.cabinet(30 + side, true), Vector2(1.4 + side * 3.55, -6.46), -side * 14)
		w.place(SetPieces.crystals(34 + side, Color("#5395dd"), 0.92), Vector2(1.4 + side * 1.45, -4.78))
		w.place(TownPieces.lantern_post(1.75), Vector2(1.4 + side * 2.28, 2.33))
		w.place(TownPieces.pot(67 + side), Vector2(1.4 + side * 2.0, 2.94))
		w.place(SetPieces.broken_pillar(90 + side), Vector2(side * 4.8, 6.7))
		w.place(SetPieces.wall_torch(), Vector2(side * 9.9, -5.5), -side * 90, 1.46)
		for i in 3:
			w.place(SetPieces.cabinet(80 + i + side, true), Vector2(side * 10.1, i * 2.8 - 3.3), -side * 90)
		w.place(TownPieces.ivy(2.8, 2.3, 22 + side), Vector2(side * 9.7, -3.3), -side * 90, 4.5)
	w.place(TownPieces.pot(67, 1.2), Vector2(7.34, -3.78))
	w.place(SetPieces.book_crate(), Vector2(8.23, 2.4), -12)
	w.place(TownPieces.lantern_post(2.45), Vector2(6.02, -4.6))
	w.place(SetPieces.cabinet(95, true), Vector2(7.78, -5.3), -38)
	w.place(SetPieces.cabinet(96, true), Vector2(6.63, 6.7), 185)
	w.place(SetPieces.study_table(), Vector2(6.4, -0.67), 90)
	w.place(TownPieces.bench(2.3), Vector2(5.13, -0.65), 90)
	w.place(TownPieces.planter(3.55, 13), Vector2(-3.83, 4.5), -15)
	w.place(SetPieces.candles(32), Vector2(-7.5, -4.28))
	w.place(TownPieces.bench(), Vector2(-4, 3.38), -15)
