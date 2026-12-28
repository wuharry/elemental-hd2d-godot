extends "res://src/world/shop_room.gd"
## 三間房都從南面回到同一扇門。窗簾、床罩與迴廊門牌用同一房色。

const Fixtures := preload("res://src/world/guest_fixtures.gd")
const Inn := preload("res://src/world/tavern_pieces.gd")


func guest_setup(room_id: String, room_title: String, floor_tint: Color) -> void:
	room_setup(room_id, room_title, "tavern", floor_tint, "planks", Vector2(5, 4))
	camera_limit = Vector2(1.55, 0.85)


func _place_door_mat(w: GameWorld) -> void:
	# 迴廊從南面進房，房內從北面走向門口，兩側金扣都向著來人。
	w.place(Inn.room_mat(GUEST_ROOMS.find(id)), door_mat, 180)


func guest_shell(w: GameWorld, north: Array, west: Array, tint: Color, stove: Vector2,
		basin: Vector2, yaw: float) -> void:
	room_shell(w, north, west, tint, [])
	w.place(Fixtures.stove(), stove)
	w.place(Fixtures.washstand(), basin, yaw)
