extends "res://src/world/shop_room.gd"
## 裁縫坊。左側織機試紋，右側銅鏡試穿，兩者互不修改。
const Tailor := preload("res://src/world/tailor_pieces.gd")
const MIRROR := Vector2(2.35, -4.03)
const LOOM := Vector2(-2.57, -3.48)
const DISPLAY := Vector2(4.16, -0.22)


func _init() -> void:
	room_setup("tailor", "月梭裁縫坊", "village", Color("#b08a87"))
	interactions["wardrobe"] = MIRROR + Vector2.DOWN * 1.42


func populate(w: GameWorld) -> void:
	room_shell(w, [0, 3, 6], [1, 3], Color("#934e96"), [-0.55])
	var spinner := Tailor.Flywheel.new()
	w.place(Tailor.loom(DISPLAY - LOOM, spinner), LOOM)
	w.place(Tailor.display_stand(), DISPLAY)
	w.place(Tailor.mirror(), MIRROR)
	w.place(ShopFloor.path(id), Vector2(1.48, 0.39), -13)
	w.place(TownPieces.tailor_sign(), Vector2(2.35, -4.83), 0, 3.48)
	w.place(Tailor.bolt_rack(), Vector2(-6.17, -2), 90)
	w.place(Tailor.bolt_rack(), Vector2(6.17, -3.98), -4)
	w.place(Tailor.measure_wall(), Vector2(-6.67, 1.57), 90)
	w.place(Tailor.cutting_table(spinner), Vector2(-4.62, 1.6), 7)
	w.place(TownPieces.bench(2.14), Vector2(-4.46, 2.78), 187)
	w.place(Tailor.side_sample(true), Vector2(5.79, -1.56), -16)
	w.place(Tailor.side_sample(false), Vector2(6.0, 0.64), -29)
	w.place(Tailor.wall_sconce(), Vector2(-6.87, -4.0), 90, 1.46)
	w.place(Tailor.shelf_lamp(), Vector2(4.56, -4.48), 0, 2.11)
	w.place(TownPieces.pot(17, 0.85), Vector2(-6.18, 3.92))
	w.place(PropBuilder.crate(0.72), Vector2(5.98, 3.95))
	w.place(Tailor.parcels(), Vector2(5.98, 3.95), 5, 0.72)
	w.place(TownPieces.bench(1.8), Vector2(4.83, 2.56), 161)
	w.place(Tailor.cushions(), Vector2(4.83, 2.56), 161, 0.46)
	w.place(TownPieces.pot(38), Vector2(6.28, 2.54))
