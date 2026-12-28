extends "res://src/world/shop_room.gd"
## 從鐘塔東側的小門上樓。北牆是廣場大鐘的背面，門口直望儀座。

const Clockwork := preload("res://src/world/clocktower_pieces.gd")
const ORRERY := Vector2(0, -1.55)


func _init() -> void:
	room_setup("clocktower", "鐘塔星象室", "plaza", Color("#a196b8"), "flagstone")


func populate(w: GameWorld) -> void:
	room_shell(w, [2, 5], [1, 3], Color("#284076"), [-2.84, 5.58])
	w.place(Clockwork.clock_face(), Vector2(1.08, -4.6))
	w.place(Clockwork.counterweights(), Vector2(-4.55, -4.29))
	for x: float in [-2.02, 4.16]:
		w.place(Clockwork.star_chain(), Vector2(x, -4.16), 0, 4.1)
	w.place(Clockwork.star_floor(), Vector2(0, 0.32))
	w.place(Clockwork.orrery(), ORRERY)
	w.place(SetPieces.cabinet(21, true), Vector2(-6.29, -1.02), 90)
	w.place(Clockwork.chart_table(), Vector2(-4.58, 1.47), 9)
	w.place(TownPieces.bench(1.67), Vector2(-4.15, 2.61), 9)
	w.place(SetPieces.book_crate(), Vector2(-5.87, 3.77), -12)
	w.place(SetPieces.brazier(true), Vector2(5.48, -3.51))
	w.place(Clockwork.telescope(), Vector2(4.39, 0.64), 8.1)
	w.place(SetPieces.book_crate(), Vector2(5.86, 1.98), 12)
	w.place(TownPieces.sluice_inlay(12), Vector2(3.69, 3.06), -8)
	w.place(PropBuilder.crate(0.74), Vector2(5.97, 3.67), -11)
	w.place(SetPieces.candles(55), Vector2(5.97, 3.67), -11, 0.74)
	var stars := AmbientLife.fireflies(Vector2(1.3, 1.2))
	stars.position = Vector3(ORRERY.x, 1.69, ORRERY.y)
	stars.amount = 11
	w.add_child(stars)
