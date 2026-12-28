extends "res://src/world/shop_room.gd"
## 水巷的支渠從西牆邊穿過。由入口直望染缸，東邊是調色和晾曬的工作區。

const Dyer := preload("res://src/world/dyeworks_pieces.gd")
const RACE := Rect2(-6, -5, 2, 10)
const LEVEL := -0.36
const MILL := Vector2(-5, -2)
const VAT := Vector2(0, -2.5)


func _init() -> void:
	room_setup("dyeworks", "水車染布坊", "dye_quay", Color("#b79076"))
	paths = [
		{"pts": [Vector2(-4, -5), Vector2(-4, 5)], "width": 2.45},
		{"pts": [Vector2(-3.8, -2.65), Vector2(1.4, -2.65)], "width": 3.25},
		{"pts": [Vector2(3.15, -0.28), Vector2(6.13, 0.17)], "width": 2.1},
	]


func is_void(p: Vector2) -> bool:
	return super.is_void(p) or RACE.has_point(p)


func populate(w: GameWorld) -> void:
	room_shell(w, [1, 3], [1, 3], Dyer.INDIGO, [-5.58, 1.7])
	w.place(Dyer.channel_trim(), Vector2.ZERO)
	w.add_child(SetPieces.water_fill(RACE, LEVEL, Vector2(0, 0.72), Color("#105065"), Color("#38b9ae")))
	w.place(Dyer.wheel(), MILL)
	w.add_child(AmbientLife.splash(w.v3(MILL + Vector2(0, 0.22), LEVEL + 0.05), 0.92))
	w.place(Dyer.rinsing_rail(), Vector2(-5, 1.86))
	w.add_child(AmbientLife.drips(Vector3(-5, 1.46, 1.86), Vector3(0.68, 0.05, 0.05)))
	w.place(Dyer.vat(), VAT)
	w.place(ShopFloor.path(id), Vector2(0, 0.75))
	w.place(TownPieces.seed_post(2.86), Vector2(-2.41, -2.17), 56)
	w.place(Dyer.drying_rack(), Vector2(4.05, -4.22))
	w.place(TownPieces.barrel_stack(), Vector2(5.59, -3.48))
	w.place(PropBuilder.crate(), Vector2(2.79, -3.45), 8)
	w.place(Dyer.candle_guard(22), Vector2(2.79, -3.45), 8, 0.8)
	w.place(Dyer.mixing_table(), Vector2(4.41, -0.31), -8)
	w.place(TownPieces.bench(1.7), Vector2(4.47, 1.16), 174)
	w.place(TownPieces.barrel_stack(), Vector2(-2.83, 3.94), -11)
	w.place(PropBuilder.barrel(), Vector2(-2.37, 3.08))
	w.place(Dyer.stock(), Vector2(-2.83, 3.94), -11, 1.52)
	w.place(Dyer.bolts(), Vector2(5.47, 3.68), 7)
	w.place(PropBuilder.crate(0.77), Vector2(3.62, 3.62), -5)
	w.place(Dyer.candle_guard(11), Vector2(3.62, 3.62), -5, 0.77)
