extends "res://src/world/guest_room.gd"
## 山行雙床房。兩側單床留出通往爐前的共用走道。

const Furniture := preload("res://src/world/guest_room_pieces.gd")
const RUSSET := Furniture.RUSSET


func _init() -> void:
	guest_setup("inn_middle", "山行雙床房", Color("#caad9a"))


func populate(w: GameWorld) -> void:
	guest_shell(w, [1, 3], [2, 3], RUSSET, Vector2(0, -3.3), Vector2(-4.35, 1.25), 90)
	for side: int in [-1, 1]:
		w.place(Furniture.bed(RUSSET), Vector2(3.53 * side, -2.15))
		w.place(Furniture.nightstand(RUSSET), Vector2(1.94 * side, -3.14))
		w.place(Furniture.landscape(RUSSET, side > 0), Vector2(side * 3.93, -3.786), 0, 2.53)
		w.place(Furniture.luggage(RUSSET if side > 0 else Furniture.INDIGO), Vector2(side * 3.53, -0.214))
	w.place(Furniture.rug(RUSSET, 3.21, 3.88), Vector2(0, 0.35))
	w.place(Furniture.writing_desk(RUSSET), Vector2(4.11, 1.59), -90)
	w.place(Furniture.coat_rack(RUSSET), Vector2(-4.56, 2.94), 90)
	w.place(Furniture.bath_shelf(RUSSET), Vector2(-4.593, 1.25), 90, 2.16)
	w.place(Furniture.rest_bench(RUSSET, 1.95), Vector2(-2.89, 3.21), 180)
	w.place(Furniture.strongbox(RUSSET), Vector2(2.54, 3.07), 180)
