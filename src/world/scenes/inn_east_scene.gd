extends "res://src/world/guest_room.gd"
## 商旅套房。西側半罩雙人床，東側留出爐邊會客區。

const Furniture := preload("res://src/world/guest_room_pieces.gd")
const AMBER := Furniture.AMBER


func _init() -> void:
	guest_setup("inn_east", "商旅套房", Color("#d0b49d"))


func populate(w: GameWorld) -> void:
	guest_shell(w, [2, 4], [2, 3], AMBER, Vector2(2, -3.3), Vector2(-4.35, 1.25), 90)
	w.place(Furniture.bed(AMBER), Vector2(-2.49, -2.15))
	w.place(Furniture.nightstand(AMBER), Vector2(-4.27, -3.14))
	w.place(Furniture.writing_desk(AMBER), Vector2(-0.095, -3.13))
	w.place(Furniture.tea_table(), Vector2(3.67, 1.41))
	w.place(Furniture.rug(AMBER, 3.86, 3.16), Vector2(0.03, 0.63))
	w.place(Furniture.landscape(AMBER), Vector2(-4.805, 2.95), 90, 2.21)
	w.place(Furniture.strongbox(AMBER), Vector2(3.93, -3.12))
	w.place(Furniture.strongbox(Furniture.PLUM), Vector2(-2.66, -0.194))
	w.place(Furniture.bath_shelf(AMBER), Vector2(-4.593, 1.25), 90, 2.16)
	w.place(Furniture.luggage(Furniture.INDIGO), Vector2(-3.87, 3.06), 172)
