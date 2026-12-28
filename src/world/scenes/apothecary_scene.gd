extends "res://src/world/shop_room.gd"
## 藥櫃與乾燥束沿牆，正中的銅釜留出四種藥液狀態的剪影。

const Herbs := preload("res://src/world/apothecary_pieces.gd")
const CAULDRON := Vector2(0, -2.55)


func _init() -> void:
	room_setup("apothecary", "坩堝藥劑屋", "village", Color("#828095"), "flagstone")
	paths = [{"pts": [Vector2(-0.87, -2.6), Vector2(0.87, -2.6)], "width": 3.4}]


func populate(w: GameWorld) -> void:
	room_shell(w, [0, 3, 6], [1, 3], Color("#478b7a"), [-1.34, 1.34])
	w.place(Herbs.herb_litter(), Vector2.ZERO)
	for side: int in [-1, 1]:
		w.place(Herbs.hanging_garden(27 + side, 0.93 if side > 0 else 1.27), Vector2(5.88 * side, -4.17), 0, 4.04)
		w.place(Herbs.herbarium(95 + side), Vector2(-6.79, side * 4.06), 90, 2.03)
		w.place(Herbs.elixir_case(41 + side), Vector2(3.34 * side, -4.25))
		w.place(Herbs.drying_rack(), Vector2(side * 2.81, -4.35), 0, 4.02)
		var lamp := TownPieces.seed_lantern(0.72)
		Build.box(lamp, Vector3(0.08, 0.09, 0.65), Vector3(0, 0.26, -0.29), Mats.metal(TownPieces.GOLD))
		w.place(lamp, Vector2(1.34 * side, -4.25), 0, 2.44)
	w.place(Herbs.specimen(73, Color("#309f9b")), Vector2(-4.37, -4.24), 0, 2.78)
	w.place(Herbs.specimen(167, Color("#8655c9")), Vector2(4.37, -4.24), 0, 2.78)
	w.place(Herbs.cauldron(), CAULDRON)
	w.place(ShopFloor.path(id), Vector2(0, 0.99))
	w.place(Herbs.mortar_desk(), Vector2(-4.21, 0.85), 56)
	w.place(SetPieces.cabinet(42, true), Vector2(-6.19, 0.04), 90)
	for i in range(-1, 2):
		w.place(TownPieces.pot(71 + i, 0.74 if i else 1.0), Vector2(-6.15, 0.04 + i * 0.68), 0, 3.49)
	w.place(SetPieces.book_crate(), Vector2(-5.41, 3.64), -18)
	w.place(PropBuilder.crate(0.81), Vector2(-4.51, 3.66), 9)
	w.place(TownPieces.pot(26), Vector2(-4.55, 3.66), 0, 0.81)
	w.place(Herbs.still(), Vector2(4.42, -0.43), -8)
	w.place(TownPieces.bench(2.25), Vector2(5.96, 2.82), -90)
	w.place(TownPieces.planter(2.2, 107, true), Vector2(4.05, 3.67), 7)
