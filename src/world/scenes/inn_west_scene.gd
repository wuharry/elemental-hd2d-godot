extends "res://src/world/guest_room.gd"
## 旅人單間。書桌朝北窗，乾衣櫃和盥洗架沿西牆，單床靠東側安靜的牆角。

const Furniture := preload("res://src/world/guest_room_pieces.gd")
const TEAL := Furniture.TEAL


func _init() -> void:
	guest_setup("inn_west", "旅人單間", Color("#dbbb9a"))


func populate(w: GameWorld) -> void:
	guest_shell(w, [0, 1, 3], [3], TEAL, Vector2(0, -3.3), Vector2(-4.35, 1.25), 90)
	w.place(Furniture.bed(TEAL), Vector2(3.63, -2.15))
	w.place(Furniture.nightstand(TEAL), Vector2(1.99, -3.14))
	w.place(Furniture.writing_desk(TEAL), Vector2(-2.97, -3.13))
	w.place(Furniture.rug(TEAL, 3.65, 3.26), Vector2(0.32, 0.48))
	w.place(Furniture.wardrobe(TEAL), Vector2(-4.34, -0.84), 90)
	w.place(Furniture.coat_rack(TEAL), Vector2(-4.56, 2.94), 90)
	w.place(Furniture.luggage(TEAL), Vector2(3.62, -0.214))
	w.place(Furniture.landscape(TEAL), Vector2(3.94, -3.786), 0, 2.52)
	w.place(Furniture.rest_bench(TEAL, 2.18), Vector2(4.38, 2.012), -90)
	w.place(Furniture.bath_shelf(TEAL), Vector2(-4.593, 1.25), 90, 2.16)
	w.place(Furniture.strongbox(TEAL), Vector2(-2.31, 3.025), 177)
	w.place(TownPieces.pot(73, 1.14), Vector2(-4.34, -0.61), 90, 2.206)
