extends "res://src/world/shop_room.gd"
## 東街爐火旅店。進門看見西側壁爐，紅金踏墊原路回街上。

const HEARTH := Vector2(-4, -4)
const GALLERY := Vector2(4, -4.09)
const Inn := preload("res://src/world/tavern_pieces.gd")


func _init() -> void:
	room_setup("tavern", "爐火旅店", "village", Color("#c6977a"))
	for i in GUEST_ROOMS.size():
		var door := "go_" + str(GUEST_ROOMS[i])
		interactions[door] = GALLERY + Vector2(Inn.DOORS[i], 0.07)
		landing_heights[door] = Inn.GALLERY_HEIGHT
	paths = [{"pts": [Vector2(-5.4, -4), Vector2(-2.6, -4)], "width": 2.6}]


func populate(w: GameWorld) -> void:
	room_shell(w, [2, 3], [1, 3], Color("#ae4437"), [-5.57, -2.42])
	w.place(Inn.fireside(), HEARTH)
	w.place(Inn.taproom(), Vector2(3.04, -3.41 + Inn.AISLE_EXTENSION))
	w.place(Inn.lodging(), GALLERY)
	w.place(Inn.stairs(), Vector2(6.12, -3.34))
	w.place(Inn.chandelier(), Vector2(-0.18, -3.53), 0, 4.03)
	w.place(Inn.chandelier(), Vector2(-5.61, 0.06), 90, 4.03)
	w.place(TownPieces.barrel_stack(), Vector2(5.8, -4.19), -9)
	w.place(PropBuilder.barrel(), Vector2(5.97, -3.05))
	w.place(PropBuilder.log_pile(), Vector2(-5.97, -2.64), 90)
	w.place(ShopFloor.path(id), Vector2(0.15, 0.62))
	w.place(Inn.supper(2.7, true), Vector2(3.85, 1.08), -5)
	w.place(Inn.supper(2.6, false), Vector2(-4.41, 1.76), 8)
	w.place(TownPieces.bench(2.1), Vector2(-4.0, 3.71), 178)
	w.place(TownPieces.barrel_stack(), Vector2(-6.2, 3.87), 90)
	w.place(PropBuilder.crate(0.69), Vector2(5.79, 3.97), 5)
	w.place(PropBuilder.barrel(), Vector2(4.93, 4.06), 8)
	w.place(Inn.lamp_table(), Vector2(-1.85, -4.13))
	w.place(TownPieces.bench(1.8), Vector2(-0.36, -4.35))
	w.place(Inn.baggage(Inn.TEAL), Vector2(-0.57, -4.26), -6, 0.455)
	w.place(Inn.baggage(Inn.WINE), Vector2(-4.36, 3.65), 5, 0.455)
	w.place(Inn.baggage(Inn.TEAL), Vector2(5.79, 3.97), -12, 0.69)
	w.place(TownPieces.notice_board(), Vector2(-6.37, -0.18), 90)
	for x: float in [1.17, 4.94]:
		w.place(TownPieces.hanging_banner(Color("#286867"), 0.67, 0.52), Vector2(x, -3.22), 0, 3.1)
