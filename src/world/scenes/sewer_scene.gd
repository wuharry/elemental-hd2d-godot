extends SceneDef
## 村井下的舊引水道。西岸銅梯、東岸舊閘，兩道橋繞成小環線。
const WATER := Rect2(-2, -9, 4, 18)
const LEVEL := -0.35
const LADDER := Vector2(-6, -5.55)
const SLUICE := Vector2(6, -5.65)


func _init() -> void:
	id = "sewer"
	title = "城鎮地下水道"
	play_half = Vector2(12, 8)
	world_size = 48.0
	outer_ground = false
	player_start = Vector3(LADDER.x, 0, -2.9)
	interactions = {"go_village": LADDER, "go_shadow_court": SLUICE, "go_root_hollow": Vector2(-10.65, 3.2)}
	entry_directions["go_root_hollow"] = Vector2.RIGHT
	entry_directions["go_shadow_court"] = Vector2.DOWN
	bridges = [Rect2(-2.4, -1, 4.8, 3), Rect2(-2.4, 4, 4.8, 2)]
	paths = [
		{"pts": [Vector2(-12, 3.2), Vector2(-6, 3.2)], "width": 1.9},
		{"pts": [LADDER, Vector2(-6, 0.5), Vector2(6, 0.5), SLUICE], "width": 2.0},
		{"pts": [Vector2(-6, 0.5), Vector2(-6, 5), Vector2(6, 5), Vector2(6, 0.5)], "width": 1.35},
	]
	dirt_spots = [
		{"c": Vector2(-9, -3), "r": 3.4}, {"c": Vector2(9, 3), "r": 3.0},
		{"c": Vector2(3, -6), "r": 2.0}, {"c": Vector2(-4, 6), "r": 2.2},
	]
	ground = {
		"base": "flagstone", "base_tint": Color("#b3b4b8"), "base_roughness": 0.55,
		"dirt": "flagstone", "dirt_tint": Color("#698e76"),
		"path": "cobble", "path_tint": Color("#ceafa0"), "path_roughness": 0.46,
		"side": "brick", "side_tint": Color("#746b74"),
	}
	grass_count = 220
	grass_tints = [Color("#709c68"), Color("#7aa281"), Color("#659078")]
	flower_count = 0
	backdrop = {"kind": "walls", "wall": "brick", "wall_tint": Color("#93909d"),
		"height": 7.0, "skylight": Rect2(-7.55, -7, 7.5, 4.8)}
	ambient = {"dust": true}


func is_void(p: Vector2) -> bool:
	return absf(p.x) > 13 or absf(p.y) > 9 or WATER.has_point(p)


func can_grow(p: Vector2) -> bool:
	return dirt_at(p) > 0.52 and path_at(p) < 0.1 and not near_void(p, 0.48)


func grow_density(p: Vector2) -> float:
	return dirt_at(p) * 0.45


func populate(w: GameWorld) -> void:
	w.add_child(SetPieces.water_fill(WATER, LEVEL, Vector2(0, 0.5), Color("#0b3446"), Color("#238981")))
	w.place(SetPieces.stone_bridge(4.6, 3), bridges[0].get_center())
	w.place(SetPieces.plank_bridge(4.6, 2), bridges[1].get_center())
	w.place(SetPieces.culvert(), Vector2(0, -7.3))
	w.place(SetPieces.root_door(), Vector2(-11.65, 3.2), 90)
	w.place(SetPieces.mushrooms(3, true), Vector2(-10.7, 5.05))
	w.place(SetPieces.mushrooms(5, true), Vector2(-8.3, 4.58))
	w.place(SetPieces.well_ladder(), Vector2(LADDER.x, -7.15))
	for side: int in [-1, 1]:
		w.add_child(AmbientLife.splash(Vector3(side * 1.15, LEVEL + 0.04, -6.14), 0.5))
		w.place(SetPieces.wall_torch(), Vector2(side * 2.38, -6.94), 0, 1.22)
		w.place(SetPieces.wall_moss(6 + side, 3.6), Vector2(side * 2.45, -7.15), 0, 3.75)
		w.place(SetPieces.drain_pipes(8.8), Vector2(side * 11.54, -1.2), 90, 2.25)
		w.place(SetPieces.pillar(6.5), Vector2(side * 9, -5.15))
		w.place(SetPieces.broken_pillar(7 + side), Vector2(side * 9.55, 6.1 if side < 0 else 4.65))
		w.place(SetPieces.puddle(Vector2(2.65, 0.98)), Vector2(side * 5.65, -1.1))
		w.place(TownPieces.barrel_stack(), Vector2(side * 10.1, 1.5), 45 * side)
		w.place(PropBuilder.crate(), Vector2(side * 9, 1), 12 * side)
		w.place(TownPieces.lantern_post(1.8), Vector2(side * 2.7, 2.32))
		w.place(SetPieces.broken_pillar(14 + side), Vector2(side * 3.6, 7.5))
		w.place(SetPieces.chain(3.6), Vector2(side * 5.5, 7.95), 0, 5.5)
		w.place(SetPieces.wall_moss(13 + side, 2.6), Vector2(side * 11.82, 3.35), -90 * side, 0.16)
	w.add_child(AmbientLife.drips(Vector3(0, 4, 3.1), Vector3(1.7, 0.2, 2.7)))
	w.place(SetPieces.wall_torch(), Vector2(-7.95, -7.52), 0, 1.15)
	w.place(SetPieces.gear(1.25, 0.35, Color("#ba8450"), 0.14), Vector2(6, -7.42), 0, 3.55).rotation_degrees.x = 90
	for x: float in [3.85, 8.15]:
		w.place(SetPieces.wall_torch(), Vector2(x, -7.38), 0, 1.24)
	w.place(TownPieces.lantern_post(1.82), Vector2(9.5, -3.74))
	w.place(SetPieces.wall_torch(), Vector2(11.53, 0.5), -90, 1.3)
	w.place(SetPieces.wall_moss(18, 3.3), Vector2(6, -7.45), 0, 4.8)
	w.place(TownPieces.long_table(3.0, 4), Vector2(-9.75, -2.15), 90)
	w.place(SetPieces.candles(1), Vector2(-9.75, -1.5), 0, 0.86)
	w.place(SetPieces.puddle(Vector2(1.7, 1.15)), Vector2(7.9, 3.5))
	w.place(TownPieces.barrel_stack(), Vector2(-6.9, 6.85), -30)
	w.place(PropBuilder.crate(0.9), Vector2(6.95, 6.8), 12)
	w.place(PropBuilder.crate(0.65), Vector2(7.9, 6.92), 25)
	w.place(SetPieces.chain(3.7), Vector2(1.35, -5.65), 0, 5.35)
	w.place(SetPieces.chain(4.1), Vector2(-8.48, -3.84), 0, 5.5)
