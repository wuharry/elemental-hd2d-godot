extends SceneDef
## 城鎮店屋沿用同一剖面、視角與出入口。擺設與施法標的由各間店組裝。
var door_mat: Vector2
const Architecture := preload("res://src/world/shop_architecture.gd")
const ShopFloor := preload("res://src/world/shop_floor.gd")


func room_setup(room_id: String, room_title: String, street: String, tint: Color, floor_tex := "planks",
		half := Vector2(7, 5)) -> void:
	id = room_id
	title = room_title
	play_half = half
	door_mat = Vector2(0, half.y - 0.88)
	world_size = 20.0
	camera_limit = Vector2(2.9, 1.85)
	outer_ground = false
	player_start = Vector3(0, 0, door_mat.y - 2.65)
	interactions["go_" + street] = door_mat
	entry_directions["go_" + street] = Vector2.UP
	ground = {
		"base": floor_tex, "base_tint": tint, "base_roughness": 0.41,
		"dirt": floor_tex, "dirt_tint": Color("#966956"),
		"path": "flagstone", "path_tint": Color("#b1a39e"),
		"side": "stone_wall", "side_tint": Color("#45313d"),
	}
	grass_count = 0
	flower_count = 0
	backdrop = {"kind": "none"}
	ambient = {}


func is_void(p: Vector2) -> bool:
	return absf(p.x) > play_half.x or absf(p.y) > play_half.y


func _place_door_mat(w: GameWorld) -> void:
	w.place(TownPieces.inn_mat(false), door_mat)


func room_shell(w: GameWorld, north: Array, west: Array, cloth_tint: Color, banner_x := [-5.58, 5.58]) -> void:
	# 戶外季節會改變長椅、花箱和盆栽的共用外觀，屋裡一律不積雪。
	TownPieces.set_greenery("leaves", Color("#e6f0c0"))
	w.place(Architecture.wall(id, int(play_half.x), north, cloth_tint), Vector2(0, -play_half.y))
	w.place(Architecture.wall(id, int(play_half.y), west, cloth_tint), Vector2(-play_half.x, 0), 90)
	w.place(Architecture.surroundings(id, play_half), Vector2.ZERO)
	w.place(TownPieces.inn_cutaway(play_half), Vector2.ZERO)
	_place_door_mat(w)
	for x: float in banner_x:
		var pennant := Architecture.pennant(cloth_tint)
		w.place(AmbientLife.tag(pennant, "wind"), Vector2(x, -play_half.y + 0.26), 0, 3.96)
	w.add_child(AmbientLife.dust(play_half - Vector2(1.5, 1.3)))
