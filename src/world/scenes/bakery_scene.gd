extends "res://src/world/shop_room.gd"
## 石窯在北牆，從門口能看見左側麵糰、右側成品之間的差別。

const Baker := preload("res://src/world/bakery_pieces.gd")
const OVEN := Vector2(-2.72, -3.72)


func _init() -> void:
	room_setup("bakery", "石窯烘焙坊", "village", Color("#dbaf86"))
	paths = [{"pts": [Vector2(-4.05, -3.6), Vector2(-1.26, -3.6)], "width": 3.2}]


func populate(w: GameWorld) -> void:
	room_shell(w, [3, 4], [1, 2, 3], Color("#d26929"), [-4.94, -0.62])
	w.place(Baker.flour_marks(), Vector2.ZERO)
	w.place(Baker.oven(), OVEN)
	w.place(PropBuilder.log_pile(), Vector2(-5.73, -3.71), 0)
	w.place(Baker.crock(), Vector2(-6.15, -1.96), -24.6)
	w.place(Baker.peel_rack(), Vector2(-5.88, -4.72), 0, 3.29)
	w.place(Baker.bread_case(), Vector2(4.84, -4.25))
	w.place(TownPieces.awning(3.66, Color("#984327"), Color("#ffe0a3"), 0.99), Vector2(4.84, -4.85), 0, 4.02)
	w.place(Baker.counter(false), Vector2(4.19, -1.66), -5)
	w.place(Baker.counter(true), Vector2(-5.3, 0.26), 90)
	w.place(Baker.pantry(), Vector2(-6.8, 0.41), 90)
	w.place(Baker.wall_lamp(), Vector2(-6.28, 3.42), 90, 2.44)
	w.place(TownPieces.bench(2.6), Vector2(0.87, -4.21))
	w.place(TownPieces.planter(2.19, 31), Vector2(0.81, -4.2), 0, 0.45)
	w.place(ShopFloor.path(id), Vector2(0.37, 0.76))
	w.place(Baker.breakfast(), Vector2(4.3, 1.68), -9)
	w.place(TownPieces.barrel_stack(), Vector2(5.78, 3.82))
	w.place(PropBuilder.crate(0.71), Vector2(-5.88, 3.92))
	w.place(Baker.order_box(), Vector2(-5.88, 3.92), 18, 0.71)
	for p: Vector2 in [Vector2(-4.95, 3.84), Vector2(-4.15, 3.86), Vector2(-4.54, 3.09), Vector2(2.56, -4.08)]:
		w.place(Baker.flour_sack(p.x < -4.8 or p.x > 0), p, p.x * 4)
	for x: float in [-4.46, -1.01]:
		w.place(Baker.wall_lamp(), Vector2(x, -4.28), 0, 2.52)
