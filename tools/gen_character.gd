extends SceneTree
## 原創深紫法師。以可獨立移動的像素層繪圖；每格共用色盤，頭髮、袍袖與鞋各自轉面。
## godot --headless --path . --script res://tools/gen_character.gd

const OUT := "res://assets/characters/"
const CharacterAnimation := preload("res://src/player/character_animation.gd")
const PaperDoll := preload("res://src/player/paper_doll.gd")
const W := CharacterAnimation.FRAME_SIZE.x
const H := CharacterAnimation.FRAME_SIZE.y
const COLUMNS := CharacterAnimation.COLUMNS
const ROWS := CharacterAnimation.ROWS

# 墨色、黑髮、紫布、酒紅帽帶、皮革與金屬、膚色、琥珀。
const PALETTE := {
	"k": Color("#231b2b"), "i": Color("#312137"), "h": Color("#211d29"),
	"j": Color("#352d38"), "u": Color("#504452"),
	"a": Color("#352041"), "v": Color("#51305e"), "p": Color("#734485"),
	"r": Color("#571c3b"), "s": Color("#8a2947"), "t": Color("#bc3f53"),
	"d": Color("#593241"), "b": Color("#8f5144"),
	"g": Color("#c8844e"), "y": Color("#f4be6b"),
	"e": Color("#57313c"), "x": Color("#db977f"), "f": Color("#f5bca3"),
	"n": Color("#ffe2c6"), "o": Color("#ed812b"), "m": Color("#fff2b7"),
}

# 輪廓取自 B 草稿，以約 25 個原稿像素對一格，收進主角原有色票。
# 臉與去帽頭形分開於帽簷，手指遮在杖柄前方，雙腳可交替抬起。
const HAT := [
	"........iiiii",
	".......pppppppi",
	"......ipvvvppppi",
	"......ivvvvvvppppi",
	".....ipvvvvvvvpppppi",
	".....ivvvvvivvvvppppi",
	"....ivviiiiivvvppvvvv",
	"....ivi..iivvvppvvvvvvi",
	"....ii....ivvvpvvvvvvvvi",
	"..........ivvvvvvvvvvvvvi",
	"..........ivvvvvmyvvkssssk",
	".........ivvvvvmyyytssssssk..iiiii",
	"........kkkvvvyyrkmysskhvvpppppppppppi",
	".......kttssksrykkyrhkvvvpppppiiiiiippi",
	"......ksssssssrsyyrvvvvvpppiiiiaaaaaaipi",
	"......kssrrkkbskkkvvvppppiiiiiaaaaaaaai",
	"......ksrrrskkvvvvvppp.....iiiaaaaaaaai",
	".......kkkssvvvvvppp........iaaaaaaaa",
	".....ktsssskvvvvpp...........aaaaaaai",
	".....stskssvvppp.............aaaaaai",
	".....ssksssppp................aaaai",
	".....skksss...................aaai",
	"..ippavkkks...................ai",
	".iipppi.......................i",
	".ipppi",
	"ipvvvi",
	"ivvvii",
	"iivvii",
	"..iii",
]

# 帽簷原本只畫前緣，頭與帽子分開延遲後，兩者之間會露出背景。
# 帽內襯先畫在頭髮後面；只補帽簷包圍的內側，不封住帽尖彎鉤的留白。
const HAT_LINING := [
	"....................aaaaaaaaaaa",
	"...................aaaaaaaaaaaa",
	"..................aaaaaaaaaaaaa",
	"................aaaaaaaaaaaaaaa",
	"..............aaaaaaaaaaaaaaaaa",
	"...........aaaaaaaaaaaaaaaaaaaa",
	"...........aaaaaaaaaaaaaaaaaaaa",
	".......aaaaaaaaaaaaaaaaaaaaaaaa",
]

const FRONT_HEAD := [
	"........hhhhjjjjjhjjh",
	".....hhhhjjjjhhhjjhjuh",
	"...hhhhhhhhhhhjjjuhjuuh",
	".hhhhhhhhhhhjhjjuuhjjuh",
	"hhhhhhhhhhhjhhujuuhhjuuh",
	"hhhhhhhhhhjjhhjjjjhhjjjh",
	"hhhhhhhjjjjjnhjhjjhhjjjh",
	"hhhhhhjjjjjnnjjhjjhnjhjh",
	"hhhjjhjjjhhhhhnjjhnnjhjh",
	"hjjjhhhjjhhkkknhnnnhhhjh",
	"hjhjnnhhjhnnrrnnnnrhhjh",
	"hjhjnxhhjhnnrrnnnnrhjjj",
	"hjhjhnhhjjnnssnnnnshjhj",
	".jhjhhhjhjxfnnnnnnxhjhj",
	".hhhjhhjjhhfnnnnnnxhjhh",
	"...hjjhhhjhhhhhhhhhjhh",
	".....h..hh.........h",
]

const BACK_HEAD := [
	"........hhhhhhhhhhhh",
	".....hhhhjjjjjjjuujjhh",
	"...hhhhjjjjjjjuuuujjjhh",
	"..hhhjjjjjjuuuuujuujjjh",
	".hhhjjuujuuuuujjjjujjjjh",
	"hhhjjjuuuuuujjjjjjujjjjh",
	"hhhjjuuujjjjjjjjhjuujjjh",
	"hhjjjuujjjjjjjjjjhjujjjh",
	"hhjjjujjjjjjjhjjjhjjjjjh",
	"hhjjjjjjjjjjjhjjjhhjjjjh",
	"hhjjjhjjjjjjhhjjjhhjjjjh",
	"hhjjjhjjjjjjhhjjjjhhjjjh",
	".hjjjhhjjjjjhhjjjjhhjjjh",
	".hhjjhhjjjjhhhhjjjhhhjjh",
	"..hhjjhhjjjhhhjjjjhhjhh",
	"...hhjjhhjhhhhjjjhhhhh",
	".....hhhhhh..hhh...hh",
]

const SIDE_HEAD := [
	"........hhhhhhhhhhhh",
	".....hhhhjjjjjjjuujjhh",
	"...hhhhjjjjjjjuuuujjjhh",
	"..hhhjjjjjjuuuuujjujjjh",
	".hhhjjjjjjuuujjjhjjujjjh",
	"hhhhjjjjjuuujjjjhjjjjujh",
	"hhhjjjjjuujjjjjhhjjjjjjh",
	"hhhjjuujjjjjjjhhjjjjnjhh",
	"hhhjjujjjjjhjjhhjjjnnhh",
	"hhjjjjjjhjjhhjhhjjnnnhh",
	"hhjjjjjhjjjhnnhhjnnhhrh",
	"hhjjjjhhjjjhnxhhjnnnrrn",
	".hjjjjhhjjjhhnhhjnfnrrnn",
	".hhjjjhhjjjjhhhhjnnnnnnh",
	"..hhjjhhhjjjhhhhjhfnnnx",
	"...hhjjhhjjhhhjhhhhhxh",
	".....hhh.hhhh..hh",
]

const FRONT_ROBE := [
	".....avvymha",
	"...vvvvvkykvva",
	"..vyyhssrssyya",
	"..pvhssrssavvh",
	"..pvvhsrshvvva",
	"..vvppavvvvaav",
	"..vvppvvyvvvvv",
	"hgyyyyyyyyyygh",
	".hhh..hhh..hh",
]

const BACK_ROBE := [
	".....ahvvva",
	"...avppvvvva",
	"..vvvppppvvvva",
	"..vppvvvvvppva",
	"..vvvaaaaavvva",
	"..vvvvavavvvva",
	"..vvvavvavvvva",
	".ayyyvvvavvyyya",
	"..hhyyyyyyyhhh",
]

const SIDE_ROBE := [
	"......avyya",
	"....vppvvygga",
	"...vvppavvhsv",
	"...vvvaavvvss",
	"...vvvaavvvvha",
	"...vvvavvvvyva",
	"..avvvaavvvyva",
	"..ayyvvvyyvyya",
	"...hyyyyyyyhh",
]

const STAFF := [
	"....d",
	"....myd",
	"...dmyyd",
	"...dym.d",
	"...ddmy",
	"....dmyy.d",
	"..y.ymoy..md",
	"..d.ymoo..yd",
	".dm.yoood..gd",
	".dy.yoood..gd",
	"dmy..oggg.yd",
	"dgyy..dd.yyd",
	"..dyygymmyd",
	"....dgoygd",
	".....dgyd",
	".......dyk",
	"......kyyk",
	".......kbk",
	"........yyk",
	"........kbk",
	".........bb",
	".........kbk",
	"..........bk",
	"..........bb",
	"..........kb",
	"...........bk",
	"...........bb",
	"...........kb",
	"............bk",
	"............bk",
	"............bb",
	"............kb",
	"............kbk",
	".............bk",
	".............bb",
	".............kb",
	".............kb",
	".............kb",
	"..............bk",
]

const GRIP := [
	"....hhvv",
	"knxkyvva",
	"knnkyav",
	"kfxkyvv",
	"...kyyv",
	"....hha",
]

const FAR_SLEEVE := [
	"avv",
	"vpva",
	"vpya",
	"hynn",
	".fn",
]

const BOOT := [
	".fn",
	"dgbd",
	"dbdd",
	"dddd",
]

const BACK_BOOT := [
	".dx",
	"dbdd",
	"dbdd",
	"dddd",
]

func _init() -> void:
	for directory: String in [OUT, "res://test_output"]:
		var result := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
		if result != OK:
			printerr("Cannot create ", directory, ": ", error_string(result))
			quit(1)
			return

	var atlas := Image.create_empty(W * COLUMNS, H * ROWS, false, Image.FORMAT_RGBA8)
	var atlas_n := Image.create_empty(W * COLUMNS, H * ROWS, false, Image.FORMAT_RGB8)
	var atlas_m := Image.create_empty(W * COLUMNS, H * ROWS, false, Image.FORMAT_RGBA8)
	var hands := Image.create_empty(W * COLUMNS, H * ROWS, false, Image.FORMAT_RGBA8)
	var hands_n := Image.create_empty(W * COLUMNS, H * ROWS, false, Image.FORMAT_RGB8)
	var hands_m := Image.create_empty(W * COLUMNS, H * ROWS, false, Image.FORMAT_RGBA8)
	var combined := Image.create_empty(W * COLUMNS, H * ROWS, false, Image.FORMAT_RGBA8)
	atlas_n.fill(Color(0.5, 0.5, 1.0))
	atlas_m.fill(Color(0.86, 0.0, 0.0, 0.0))
	hands_n.fill(Color(0.5, 0.5, 1.0))
	hands_m.fill(Color(0.86, 0.0, 0.0, 0.0))
	for facing in ROWS:
		for pose in COLUMNS:
			var region := Rect2i(0, 0, W, H)
			var origin := Vector2i(pose * W, facing * H)
			var body_layers := draw_body_maps(facing, pose)
			var hand_layers := draw_hand_maps(facing, pose)
			var frame := draw_frame(facing, pose)
			atlas.blit_rect(body_layers["albedo"], region, origin)
			atlas_n.blit_rect(body_layers["normal"], region, origin)
			atlas_m.blit_rect(_apply_rim_mask(body_layers["material"], frame, body_layers["face_mask"]), region, origin)
			hands.blit_rect(hand_layers["albedo"], region, origin)
			hands_n.blit_rect(hand_layers["normal"], region, origin)
			hands_m.blit_rect(_apply_rim_mask(hand_layers["material"], frame, {}), region, origin)
			combined.blit_rect(frame, region, origin)

	var weapon_maps := draw_weapon_maps()
	var weapon_m := _apply_rim_mask(weapon_maps["material"], weapon_maps["albedo"], {})
	var idle := combined.get_region(Rect2i(0, 0, W, H))
	var front: Image = idle.duplicate()
	front.resize(W * 10, H * 10, Image.INTERPOLATE_NEAREST)
	var preview: Image = combined.duplicate()
	preview.resize(W * COLUMNS * 4, H * ROWS * 4, Image.INTERPOLATE_NEAREST)
	var normal_preview: Image = atlas_n.duplicate()
	normal_preview.resize(W * COLUMNS * 2, H * ROWS * 2, Image.INTERPOLATE_NEAREST)
	var outputs := {
		OUT + "mage_idle.png": idle,
		OUT + "mage_atlas.png": atlas,
		OUT + "mage_atlas_n.png": atlas_n,
		OUT + "mage_atlas_m.png": atlas_m,
		OUT + "mage_hand_atlas.png": hands,
		OUT + "mage_hand_atlas_n.png": hands_n,
		OUT + "mage_hand_atlas_m.png": hands_m,
		OUT + "mage_staff.png": weapon_maps["albedo"],
		OUT + "mage_staff_n.png": weapon_maps["normal"],
		OUT + "mage_staff_m.png": weapon_m,
		"res://test_output/mage_front_preview.png": front,
		"res://test_output/mage_unhatted.png": draw_frame(0, 0, false),
		"res://test_output/mage_composed_atlas.png": combined,
		"res://test_output/mage_preview.png": preview,
		"res://test_output/mage_normal_preview.png": normal_preview,
	}
	for path: String in outputs:
		var output: Image = outputs[path]
		var result := output.save_png(path)
		if result != OK:
			printerr("Cannot save ", path, ": ", error_string(result))
			quit(1)
			return
	var err := _generate_wardrobe()
	if err == OK:
		err = _generate_blade()
	if err != OK:
		printerr("Wardrobe: ", error_string(err))
		quit(1)
		return
	print("Character atlas: ", atlas.get_size(), " (", COLUMNS * ROWS, " frames + normal/material maps)")
	quit()


static func _pack_normal(n: Vector3) -> Color:
	var u := n.normalized()
	return Color(u.x * 0.5 + 0.5, u.y * 0.5 + 0.5, u.z * 0.5 + 0.5, 1.0)


static func _material_for(symbol: String, kind: String, local_y: int) -> Color:
	# R = roughness, G = metallic, B = extra interior rim weight, A = self-emission
	var rough := 0.86
	var metal := 0.0
	var rim_bias := 0.0
	var emission := 0.0
	match symbol:
		"y", "g":
			rough = 0.26
			metal = 0.68
			rim_bias = 0.15
		"m":
			if kind == "staff" and local_y <= 14:
				rough = 0.14
				metal = 0.12
				emission = 0.85
			else:
				rough = 0.22
				metal = 0.72
				rim_bias = 0.15
		"o":
			rough = 0.14
			metal = 0.05
			emission = 1.0 if kind == "staff" else 0.0
		"b", "d":
			rough = 0.62
		"h", "j", "u":
			rough = 0.66
		_:
			rough = 0.86
	if kind == "hat" and (symbol == "p" or symbol == "v") and local_y >= 10 and local_y <= 17:
		rim_bias = maxf(rim_bias, 0.22)
	if kind == "staff" and local_y <= 15 and symbol in ["y", "g"]:
		emission = maxf(emission, 0.16)
	return Color(rough, metal, rim_bias, emission)


static func _row_span(row: String) -> Vector2:
	var left := -1
	var right := -1
	for x in row.length():
		if row.substr(x, 1) != ".":
			if left < 0:
				left = x
			right = x
	if left < 0:
		return Vector2(0.0, 1.0)
	return Vector2((left + right) * 0.5, maxf(1.0, (right - left) * 0.5 + 0.5))


static func _part_normal(kind: String, symbol: String, x: int, y: int, rows: Array, facing: int) -> Vector3:
	var h := maxf(1.0, float(rows.size() - 1))
	var span := _row_span(rows[y])
	var u := clampf((float(x) - span.x) / span.y, -1.0, 1.0)
	var v := clampf(1.0 - 2.0 * float(y) / h, -1.0, 1.0)
	match kind:
		"hat_lining":
			return Vector3(u * 0.35, -0.58, 0.74)
		"hat":
			if y >= 14 and symbol == "a":
				return Vector3(u * 0.32, -0.52, 0.78)
			if y >= 12 and x >= 22:
				return Vector3(0.28 + u * 0.22, 0.58, 0.74)
			if y >= 12 and x <= 10:
				return Vector3(-0.38, 0.42, 0.82)
			if symbol in ["r", "s", "t", "y", "m"]:
				return Vector3(u * 0.55, 0.12, 0.86)
			return Vector3(u * 0.78, 0.28 + (1.0 - absf(u)) * 0.22, maxf(0.28, 1.0 - absf(u) * 0.55))
		"head":
			var cx := span.x
			if facing == 2:
				cx = span.x + 1.8
			var hu := clampf((float(x) - cx) / maxf(4.0, span.y), -1.0, 1.0)
			if facing != 1 and symbol in ["n", "f", "x", "e", "r", "s"] and y >= 7:
				# 臉部保持柔和微球面，避免卡通 Q 版臉出現生硬暗斑。
				return Vector3(hu * 0.36, v * 0.2, 0.91)
			var boost := 0.16 if symbol == "u" else 0.0
			return Vector3(hu * 0.74, v * 0.52 + boost, maxf(0.32, 1.0 - absf(hu) * 0.48))
		"robe":
			var ny := lerpf(0.38, -0.14, float(y) / h)
			return Vector3(u * 0.76, ny, maxf(0.36, 1.0 - absf(u) * 0.48))
		"sleeve":
			return Vector3(u * 0.68, v * 0.32, 0.68)
		"grip":
			return Vector3(u * 0.56, v * 0.44, 0.72)
		"boot":
			return Vector3(u * 0.62, 0.26, 0.74)
		"staff":
			if y <= 14:
				var cu := clampf((float(x) - 6.0) / 5.5, -1.0, 1.0)
				var cv := clampf((8.5 - float(y)) / 7.0, -1.0, 1.0)
				return Vector3(cu * 0.74, cv * 0.58, 0.55)
			return Vector3(u * 0.72, 0.15, 0.68)
		_:
			return Vector3(0.0, 0.0, 1.0)


static func _stamp_maps(albedo: Image, normal: Image, material: Image, rows: Array, origin: Vector2i,
		mirrored: bool, kind: String, facing: int, face_mask: Dictionary,
		tail_row := -1, tail_shift := Vector2i.ZERO, head_part := "") -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var symbol := row.substr(x, 1)
			if symbol == ".":
				continue
			if not head_part.is_empty():
				var skin := facing != 1 and symbol in ["n", "f", "x", "e", "r", "s"]
				if skin != (head_part == "face"):
					continue
				if head_part == "braids":
					symbol = {"h": "d", "j": "b", "u": "g"}.get(symbol, symbol)
				elif head_part == "pony":
					symbol = {"h": "g", "j": "y", "u": "m"}.get(symbol, symbol)
			var shift := tail_shift if tail_row >= 0 and y >= tail_row else Vector2i.ZERO
			var px := origin.x + x + shift.x
			var py := origin.y + y + shift.y
			if mirrored:
				px = W - 1 - px
			albedo.set_pixel(px, py, PALETTE[symbol])
			var n := _part_normal(kind, symbol, x, y, rows, facing)
			if mirrored:
				n.x = -n.x
			normal.set_pixel(px, py, _pack_normal(n))
			material.set_pixel(px, py, _material_for(symbol, kind, y))
			if kind == "head" and facing != 1 and symbol in ["n", "f", "x", "e", "r", "s"] and y >= 7:
				face_mask[Vector2i(px, py)] = true


## 依實際合成輪廓標記外緣 1–2 px 的輪廓光權重（B 通道），臉部刻意壓低避免洗掉五官。
static func _apply_rim_mask(material: Image, silhouette: Image, face_mask: Dictionary) -> Image:
	var out: Image = material.duplicate()
	var dirs4 := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for y in H:
		for x in W:
			if silhouette.get_pixel(x, y).a < 0.5:
				continue
			var edge1 := false
			var edge2 := false
			for d: Vector2i in dirs4:
				var p1 := Vector2i(x, y) + d
				if not Rect2i(0, 0, W, H).has_point(p1) or silhouette.get_pixelv(p1).a < 0.5:
					edge1 = true
					break
			if not edge1:
				for dy in range(-2, 3):
					for dx in range(-2, 3):
						if absi(dx) + absi(dy) != 2:
							continue
						var p2 := Vector2i(x + dx, y + dy)
						if not Rect2i(0, 0, W, H).has_point(p2) or silhouette.get_pixelv(p2).a < 0.5:
							edge2 = true
							break
					if edge2:
						break
			var m := out.get_pixel(x, y)
			var rim := 1.0 if edge1 else (0.42 if edge2 else m.b)
			if face_mask.has(Vector2i(x, y)):
				rim = minf(rim, 0.14)
			out.set_pixel(x, y, Color(m.r, m.g, rim, m.a))
	return out


static func _stamp(img: Image, rows: Array, origin: Vector2i, mirrored: bool,
		tail_row := -1, tail_shift := Vector2i.ZERO) -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var symbol := row.substr(x, 1)
			if symbol == ".":
				continue
			var shift := tail_shift if tail_row >= 0 and y >= tail_row else Vector2i.ZERO
			var px := origin.x + x + shift.x
			if mirrored:
				px = W - 1 - px
			img.set_pixel(px, origin.y + y + shift.y, PALETTE[symbol])


# 上衣與雙靴可單獨替換。衣襬跟著骨架擺動，靴底高度沿用原版。
const JACKET := [
	[".....dyyygd", "...ddbbmybbgd", "..gygddbddgygd", "..bygbbydbbybd", "..bygdbydbbybd",
	 "..ddddgygddddd", "..syysdddsyyss", "dgttsdgggdssgd", ".ddd..ddd..dd"],
	[".....dyyygd", "...dggbbbggd", "..dyygggggyygd", "..bggbbybbbgbd", "..dbbbygybbbdd",
	 "..ddddgygddddd", "..ssggdddggssd", ".dsstgggggtsssd", "..ddgyyyyygddd"],
	["......dyygd", "....dgggbbyyd", "...dggbbbgdss", "...dbbggbbgys", "...dbbdbbbbgyd",
	 "...dbbdddddggd", "..dbggbbddssyd", "..dyybggsssgyd", "...ddggyyyydd"],
]
const MANTLE := [
	[".....irrrrgggrrrri", "...irrstttymytsrssri", "..irstttssgygssssrrri", ".isttssrrrrrrssssssri",
	 ".irsrrggg....rggggrsi", "irsggyy.......ryyggsi", "igyyrr.........rrsygi", "irrrr............rrgi", ".ir...............ri"],
	["....irrrssssssrrri", "...irrsttttttttssrri", "..istttssssssssssstri", ".isssssrrrgryrrrssssi",
	 ".issssrrrgyyygrrssssi", ".isrsrrrrrgygrrrrsrsi", "irssrrrrrrrgrrrrrrssri", "irsssrrrrrrrrrrrrssssi",
	 ".iygggggssssssgggggyi", "..irrrrgyyyyyygrrrri"],
	["....irrrssssssrrri", "...irrssttttttttsyi", "..irsttttsssssssgmy", ".istttsssssssggyyri",
	 ".issssrrrsggyyri", ".issrrrsgyyri", "irrrssgyri", "irssgyri", "irgyri", ".irrrr"],
]
# 影武者。下巴覆布與兜帽同層，眼睛仍由臉部眨眼格控制。帽冠下折，左右不同寬。
const COWL_TOP := [
	".........kkkkkk",
	".......kkjjjjjjkkk",
	"......kjjuuuuuuujjkk",
	".....kjhjuuuuuuuuuujkk",
	".....khhjjjuuuuuuuuujjkk",
	"....khhhjjjjjuuuuuuuuujjk",
	"....khhjjjjjjjuuuuuuuuujjk",
	"...khhjjjjjjjjjuuuuuuuujjjk",
	"...khjjjjjjjjjjuuuuuuuujjjhk",
	"..khhjjjjjjjjuuuuuuuuuujjhhk",
	"..khjjjjjjjuuuuuuuuuuuuujjhhk",
	".khhjjjjjuuuuuuuuuujjjjjuujjhk",
	".khjjjjuuuuuuuuujjjjjhhjjuujhk",
	".khjjuuuuuuujjjjjhhhkkkhhjjjjhk",
	"khhjuuuuuujjjhhhkkkkrrrkhhjjjhk",
]
const COWL_FRONT := [
	"khhjuuuujjhhkkkkrrsstttsrkhjjjhk",
	"khhjuujjhkkrrsssttttttssrrkhjjhk",
	"khhjujhkrstttttsssggyyggsrkkhhjk",
	"khhjjkrstsssggggyynnmmnygggggkkk",
	"khhjkrssggyyynnffffnnnnnnyggybkk",
	"khjkrsgynnnffxekkkkexfnnnnfekhk",
	"khjkrgynfxekhhhhhhhhkexfnnfhjhk",
	"khkrsynfekhjjjjjhhhhhhkexnfhjhk",
	".khsgnfekjjjjjj........hkfxhjhk",
	".khgyfxkhjjhj...........hkhhjk",
	".khgyxkhhhjj.............hhjhk",
	"..kgyxkhhhjj........k....hhjhk",
	"..kgygkhhjjj.......kjk..hhjhk",
	"...kmygkhjhhkkkkkjjuujjjjhhk",
	"....kgyyyghhhjjjjjjhhhhhhhk",
	".....khhhgggghhhhhhjjjjjjk",
	".......khhggjkrrsssttssrk",
	".........kkkrrsttssssrk",
]
const COWL_SIDE := [
	"khhjuuuujjhhkkkkrrsstttsrkkjjjhk",
	"khhjuujjhkkrrsssttttttssrrrkkjjhk",
	"khhjujhkrstttttssssssrrgggssrkijhk",
	"khhjjkrstsssrrrggggyyyyynyyyyggshhk",
	"khhjkrssrrrggyyynnmmmmnnnnnnnnnyggk",
	"khjkrssrrggynnnnnnffxxxxxfffnnnnnnyk",
	"khjkrssrgyynnffxxekkkkkkkkeexffnnfxk",
	"khkrsrrgynffxekhhhhjjjjjjhhhkexfxk",
	".khsrrgyxekhhjjjjjjhhhhhjjjjjhekk",
	".khyrgyxkhhjjjjjjjjhhhhj...kk",
	".khgygxkhhhjjgmygjhhhhj....k",
	"..kmygkhhhjjgyjjjjhhhhj....k",
	"..kgygkhhjjjgyghjjhhhhjk....k",
	"...khggkhjjjjgggyjjjjjjkkkkkk",
	"....khggkhhhjjjjjhhhjjuujjjk",
	".....khgggggggghhhhhhhhjjhk",
	".......kkhgdjjjkrrssstttsk",
	".........kkkkkrrsttsssrk",
]
const COWL_BACK := [
	"khhjuuuujjhhkkkkrrsstttsrkhjjhk",
	"khhjuujjhkkrrsssttttttssrrkhjhk",
	"khhjujhkrstttttssssssrrgggsskhk",
	"khhjjkrstsssrrrggggyyyyyyyyygk",
	"khhjkrssrrrggyyynnmmmmnnnnnngk",
	"khjkrssrrggynnnnnnffxxxxxxfyhk",
	"khjkrssrgyynnffxxehhhhhhhhkkhk",
	"khkrsrrgynffxehjjjjjjjjhjjhhhk",
	".khsrrgyxehjjjyggjjjjhhjjhhhk",
	".khyrgyxkhhjgmyjjjjhhhjjhhhk",
	"..kgygxkhhhgyggjjjjhhhjjhhhk",
	"..kgygkhhjjgyhgjjjjjjjjjjhhk",
	"...khgghhjhhgygghhhjjjhhhk",
	"....khgghjjhhgggggyghhhk",
	".....khggggghhhhhhhhhhk",
	"......kkhhhhhhhhhhhhkk",
	"........kkrrsstttsskk",
	"..........krrsssrkk",
]
const NIGHTCOAT := [
	["..kkrrsttttssrk", ".kjuygrrssssgyk", ".kujgjugygyuujk", ".kjjjjygjgjjuk", ".kjugbujjgybjkk",
	 ".kddgggddgggdk", ".krrsttygrrssrk", "kjxffkjjjkffxxk", ".kxxk.kkk.kxxk"],
	["..kkrrstttssrrk", ".kjurrssssrrgyk", ".kujgygjjjgjuuk", ".kjjjjggggjjjk", ".kjugjgyggjukk",
	 ".kddgggddgggdk", ".krrssyggrrssrk", "kjxxffjjjjffxxk", ".kxxfkkkkkfxxk"],
	["..kkrrsttttssrk", ".kjuygrrssssgyk", ".kujygjjjjgyguk", ".kjjjjgygjjuk", ".kjugbujjgbyjk",
	 ".kddgggddgggdk", ".krrsttygrrssrk", "kjxffkjjjkffxxk", ".kxxk.kkk.kxxk"],
]
const HOOD := [
	".............iiiiiii",
	"..........iiissstttsi",
	"........iirrrsstttttsi",
	"......iirrrssstttttttsi",
	".....irrrssssttttsssttsii",
	"....irrrrssstttsssssrrstsi",
	"...irrrrsstttssssrrrryysssi",
	"..irrrrssttsssrrrrggymygssi",
	"..irrrsstsssrrrgggyygggyysi",
	".irrrsstssrrgggyyrrriiiiigygi",
	".irrrssssrggyyriii.......irgi",
	"irrrssssggyrii............iri",
	"irrrsssgyri...............rri",
	"irrrssgyri.................ri",
	"irrrssgri..................ri",
	"irrrsgry...................ri",
	"irrrsgri..................rri",
	"irrrsgri..................rri",
	"irrrrsri..................rri",
	".irrrsgi..................ri",
	".irrrrgy..................ri",
	"..irrrrgi................ri",
	"...irrrrggi.............ri",
	"....irrrrsgi...........ri",
	"......irrrssi.........ri",
	"........irrrri",
]
const HOOD_BACK := [
	"irrrsssttttttttttttttsssssri",
	"irrssssttttsssssssssssssssri",
	"irrssssssssssssssssssssrrrri",
	"irrrssssssssssssssssssrrrrri",
	"irrrrssssssrrrrssssssrrrrrri",
	"irrrrrsssrrrrrrrrsssrrrrrrri",
	".irrrrrrrrrgyygrrrrrrrrrrri",
	".irrrrrrrrgyggyggrrrrrrrrri",
	"..irrrrrrgygrrrgygrrrrrrri",
	"..irrrrrrrgyrrrygrrrrrrri",
	"...irrrrrrrgyyygrrrrrrri",
	"....irrrrrrrrgrrrrrrrri",
	"......iirrrrrrrrrrrii",
	"........iirrrrrrrii",
	"..........iirrrri",
	"............iri",
]


static func _blank() -> Dictionary:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var nrm := Image.create_empty(W, H, false, Image.FORMAT_RGB8)
	var mat := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	nrm.fill(Color(0.5, 0.5, 1.0))
	mat.fill(Color(0.86, 0.0, 0.0, 0.0))
	return {"albedo": img, "normal": nrm, "material": mat, "face_mask": {}}


static func _paint_part(maps: Dictionary, part: String, facing: int, column: int, rolling := false) -> void:
	var img: Image = maps.albedo
	var nrm: Image = maps.normal
	var mat: Image = maps.material
	var mask: Dictionary = maps.face_mask
	var back := facing == CharacterAnimation.Facing.BACK
	var side := facing == CharacterAnimation.Facing.SIDE
	var p := CharacterAnimation.roll_pose(column) if rolling else CharacterAnimation.pose(facing, column)
	var grip := Vector2i(p.main_hand - Vector2(1.5, 2.5))
	var sway := Vector2i(p.hem, 0)
	match part:
		"boots_leather", "boots_trim":
			var boot: Array = BACK_BOOT if back else BOOT
			if part == "boots_trim":
				boot = ["gyyg", "rvvr", "satg", "irri"]
			for foot: Vector2i in [p.far_foot, p.near_foot]:
				for y in range(p.shoulder.y + 5, foot.y + 1):
					_stamp_maps(img, nrm, mat, ["rrs" if part == "boots_trim" else "ddd"],
						Vector2i(foot.x + 1, y), back, "boot", facing, mask)
				_stamp_maps(img, nrm, mat, boot, foot, back, "boot", facing, mask)
		"sleeve_bare", "sleeve_cuffs":
			var rows: Array = FAR_SLEEVE if part == "sleeve_bare" else ["avv", "vpva", "gyyg", "dbbd", ".dd"]
			_stamp_maps(img, nrm, mat, rows, p.off_hand - Vector2i(2, 3), back, "sleeve", facing, mask)
		"robe", "jacket":
			# 袖口跟掌心，肩部跟軀幹。留重疊區避免跑步延遲拉斷。
			_stamp_maps(img, nrm, mat, ["aavva", "avvva", "avvva", ".avva"], grip + Vector2i(4, 0), back, "sleeve", facing, mask)
			_stamp_maps(img, nrm, mat, ["avvva", "avvva", ".vvva"], p.shoulder, back, "sleeve", facing, mask)
			_stamp_maps(img, nrm, mat, ["aaaa", "avva", "avva"], p.shoulder + Vector2i(9, -1), back, "robe", facing, mask)
			var robe: Array = JACKET[facing] if part == "jacket" else [FRONT_ROBE, BACK_ROBE, SIDE_ROBE][facing]
			_stamp_maps(img, nrm, mat, robe, p.shoulder + Vector2i.LEFT, back, "robe", facing, mask, 6, sway)
		"nightcoat":
			# 高領、護肩跟隨肩膀，腰帶下方的分片衣襬延遲一格。
			_stamp_maps(img, nrm, mat, ["kjjjk", "juuuj", "jgggj", "kjjjk"], grip + Vector2i(4, 0), back, "sleeve", facing, mask)
			_stamp_maps(img, nrm, mat, ["..kggggk", ".kguuuugk", "kguujjjuk", "kjjjgggjk", ".kkkkkkk"],
					p.shoulder - Vector2i(4, 1), back, "sleeve", facing, mask)
			_stamp_maps(img, nrm, mat, NIGHTCOAT[facing], p.shoulder + Vector2i.LEFT, back, "robe", facing, mask, 6, sway)
		"mantle":
			_stamp_maps(img, nrm, mat, MANTLE[facing], p.back - Vector2i(10, 1), back, "robe", facing, mask, 6, sway)
		"lining":
			_stamp_maps(img, nrm, mat, HAT_LINING, p.hat + Vector2i(0, 16), back, "hat_lining", facing, mask)
		"face", "bob", "braids", "pony":
			var head: Array = [FRONT_HEAD, BACK_HEAD, SIDE_HEAD][facing]
			_stamp_maps(img, nrm, mat, head, p.head, back, "head", facing, mask, 15, -sway, part)
			if part == "face" and column == CharacterAnimation.BLINK_FRAME and not back:
				# 眨眼只改顏色，不在眼皮製造法線噪點。
				if side:
					_stamp(img, ["nnn", "err", "nnn"], p.head + Vector2i(19, 10), false)
				else:
					_stamp(img, ["nn", "er", "nn"], p.head + Vector2i(12, 10), false)
					_stamp(img, ["n", "r", "n"], p.head + Vector2i(18, 10), false)
			if part == "braids":
				for left in [true, false]:
					if side and not left:
						continue
					var base := p.head + Vector2i(-1 if left else 20, 11)
					# 鬢髮壓住辮根，內襯延伸到肩和袖口，避免轉身時接縫露出背景。
					var lining := ["d", "d", "d", "d", "dddddd", "dbbbbd", "ddbbbd", "dbbbdd",
						"dddbdd", ".ddddddd", "...ddddd", "...ddddd"] if left else ["ddd", "ddd", "dddd", "dddd", "ddbd", "dbbd"]
					_stamp_maps(img, nrm, mat, lining, base + (Vector2i.ZERO if left else Vector2i(-2, 4)), back, "head", facing, mask)
					_stamp_maps(img, nrm, mat, [".dbbd", "dbgbd", "dbgbd", ".dgbd", ".dbyd",
						".dbgd", ".dgdbd", "..dgd", "..dbd", "..syt", "..rtr", "..dbd", "...d"],
						base, back, "head", facing, mask, 7, -sway)
				if not back:
					_stamp_maps(img, nrm, mat, ["gbggbd", "bgbbd", "bbbd", "bbd", "bd", "d"],
						p.head + Vector2i(10 if not side else 16, 4), false, "head", facing, mask)
			elif part == "pony":
				var base := p.head + (Vector2i(7, 3) if back else Vector2i(-5, 2))
				if not back:
					_stamp_maps(img, nrm, mat, ["bggggg", "bgyggg", "ggggg", "ggggb", "gggb", "ggb", "gb", "b"],
						p.head + Vector2i(1, 13), false, "head", facing, mask)
				_stamp_maps(img, nrm, mat, ["...irrrri", "..istyttsi", "..igyyyggi", ".igymyygi", ".iymygggi",
					"igymyyggi", "igmyyyggi", "igyygyygi", "iyyggyygi", "iyggyygi", "iggyyygi",
					"iggyygi", ".igyygi", ".igggi", "..iggi", "...igi", "....gg", ".....g"],
					base, back, "head", facing, mask, 12, -sway)
				# 束髮結從法杖後露出，走路時跟髮根，髮尾再慢半步。
				_stamp_maps(img, nrm, mat, [".rr.....rr", ".strr.rrts", ".sttsygtsr", "..rsyyssr", ".rtt..str", ".rs....sr"],
					base + Vector2i(1, -2), back, "head", facing, mask)
				if not back:
					_stamp_maps(img, nrm, mat, ["ymmyyg", "yyyggb", "yyggb", "yggb", "ggb", "gb", "b"],
						p.head + Vector2i(13 if not side else 16, 2), false, "head", facing, mask)
		"pointed":
			_stamp_maps(img, nrm, mat, HAT, p.hat, back, "hat", facing, mask)
			if back:
				_stamp_maps(img, nrm, mat, ["...v", "..vvs", ".svvss", "ssssss", "ssssss", ".rrr"],
					p.hat + Vector2i(13, 10), true, "hat", facing, mask)
		"cowl":
			var skirt: Array = [COWL_FRONT, COWL_BACK, COWL_SIDE][facing]
			_stamp_maps(img, nrm, mat, COWL_TOP + skirt, p.head - Vector2i(4, 15), back, "robe", facing, mask)
		"hood":
			var origin := p.head - Vector2i(3, 9)
			_stamp_maps(img, nrm, mat, HOOD, origin, back, "robe", facing, mask)
			if back:
				_stamp_maps(img, nrm, mat, HOOD_BACK, origin + Vector2i(0, 10), true, "robe", facing, mask)
		"hand_bare", "hand_cuffs":
			var hand: Array = GRIP if part == "hand_bare" else ["....ddbb", "kbgkyggd", "kbbkybd",
				"kddkybb", "...kyyg", "....ddd"]
			_stamp_maps(img, nrm, mat, hand, grip, back, "grip", facing, mask)
		_:
			assert(false, "Unknown wardrobe piece " + part)


static func draw_body_maps(facing: int, pose: int, wearing_hat := true) -> Dictionary:
	var maps := _blank()
	var look := PaperDoll.DEFAULT.duplicate()
	if not wearing_hat:
		look.hat = "none"
	for part in PaperDoll.body_layers(look):
		_paint_part(maps, part, facing, pose)
	return maps


static func draw_body_frame(facing: int, pose: int, wearing_hat := true) -> Image:
	return draw_body_maps(facing, pose, wearing_hat)["albedo"]


static func draw_hand_maps(facing: int, pose: int) -> Dictionary:
	var maps := _blank()
	_paint_part(maps, "hand_bare", facing, pose)
	return maps


static func draw_hand_frame(facing: int, pose: int) -> Image:
	return draw_hand_maps(facing, pose)["albedo"]


static func draw_weapon_maps(facing := 0, pose := 0) -> Dictionary:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var nrm := Image.create_empty(W, H, false, Image.FORMAT_RGB8)
	var mat := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	nrm.fill(Color(0.5, 0.5, 1.0))
	mat.fill(Color(0.86, 0.0, 0.0, 0.0))
	_stamp_maps(img, nrm, mat, STAFF, Vector2i(8, 7) + CharacterAnimation.staff_offset(pose), facing == 1, "staff", facing, {})
	return {"albedo": img, "normal": nrm, "material": mat}


static func draw_weapon_frame(facing := 0, pose := 0) -> Image:
	return draw_weapon_maps(facing, pose)["albedo"]


# 合成只供靜態參考與預覽；遊戲使用身體、可替換武器、握手三個獨立圖層。
static func draw_frame(facing: int, pose: int, wearing_hat := true) -> Image:
	var img := draw_body_frame(facing, pose, wearing_hat)
	var region := Rect2i(0, 0, W, H)
	img.blend_rect(draw_weapon_frame(facing, pose), region, Vector2i.ZERO)
	img.blend_rect(draw_hand_frame(facing, pose), region, Vector2i.ZERO)
	return img

# 產生可獨立替換的紙娃娃部件。法線與材質也要用顏色層的遮罩合成。
# 以角色原生像素製作衣料小樣。馬尾取側面，披肩取有刺繡的背面，卸下用空衣架。
static func _swatch(slot: String, id: String) -> PackedByteArray:
	var maps := _blank()
	var image: Image = maps.albedo
	if id in ["none", "bare"]:
		_stamp(image, ["......bbbd", ".....b...b", "........gb", ".......bb",
			"......bgb", "....bb...bb", "..bb.......bb", "bg...........gb", "bdddddddddddddb"],
			Vector2i.ZERO, false)
	else:
		var row := CharacterAnimation.Facing.FRONT
		if id == "pony":
			row = CharacterAnimation.Facing.SIDE
		elif id in ["mantle", "hood"]:
			row = CharacterAnimation.Facing.BACK
		var part: String = {"boots": "boots_", "gloves": "hand_"}.get(slot, "") + id
		_paint_part(maps, part, row, 0)
		if slot == "hair":
			_paint_part(maps, "face", row, 0)
	var sample := image.get_region(image.get_used_rect())
	var size := sample.get_size()
	var zoom := minf(5.0, 48.0 / maxi(size.x, size.y))
	sample.resize(roundi(size.x * zoom), roundi(size.y * zoom), Image.INTERPOLATE_NEAREST)
	var tile := Image.create_empty(48, 48, false, Image.FORMAT_RGBA8)
	tile.blit_rect(sample, Rect2i(Vector2i.ZERO, sample.get_size()), (tile.get_size() - sample.get_size()) / 2)
	return tile.save_png_to_buffer()


## 翻滾的九格側身姿勢。原生像素反向取樣避免破洞，法線也跟著肩線轉向。
static func _roll_strip(part: String) -> PackedByteArray:
	var size := PaperDoll.ROLL_SIZE
	var strip := Image.create_empty(size.x * 3, size.y, false, Image.FORMAT_RGBA8)
	for frame in CharacterAnimation.ROLL_ANGLES.size():
		var maps := _blank()
		_paint_part(maps, part, CharacterAnimation.Facing.SIDE, frame, true)
		var rim := _apply_rim_mask(maps.material, maps.albedo, maps.face_mask)
		var angle := deg_to_rad(CharacterAnimation.ROLL_ANGLES[frame])
		for y in H:
			for x in W:
				var src := Vector2i(((Vector2(x, y) - Vector2(28, 24)).rotated(-angle) + Vector2(31, 26)).round())
				if not Rect2i(0, 0, W, H).has_point(src) or maps.albedo.get_pixelv(src).a < 0.5:
					continue
				var n: Color = maps.normal.get_pixelv(src)
				var xy := Vector2(n.r - 0.5, n.g - 0.5).rotated(-angle)
				var at := frame * W + x
				strip.set_pixel(at, y, maps.albedo.get_pixelv(src))
				strip.set_pixel(at + size.x, y, Color(xy.x + 0.5, xy.y + 0.5, n.b))
				strip.set_pixel(at + size.x * 2, y, rim.get_pixelv(src))
	return strip.save_png_to_buffer()


static func _generate_wardrobe() -> Error:
	var library := PaperDoll.new()
	var size := PaperDoll.SIZE
	for part in PaperDoll.all_layers():
		var strip := Image.create_empty(size.x * 3, size.y, false, Image.FORMAT_RGBA8)
		for row in ROWS:
			for column in COLUMNS:
				var maps := _blank()
				_paint_part(maps, part, row, column)
				var region := Rect2i(0, 0, W, H)
				var origin := Vector2i(column * W, row * H)
				var rim := _apply_rim_mask(maps.material, maps.albedo, maps.face_mask)
				maps.normal.convert(Image.FORMAT_RGBA8)
				strip.blit_rect(maps.albedo, region, origin)
				strip.blit_rect(maps.normal, region, origin + Vector2i(size.x, 0))
				strip.blit_rect(rim, region, origin + Vector2i(size.x * 2, 0))
		library.layers[part] = strip.save_png_to_buffer()
		library.rolls[part] = _roll_strip(part)
	library.rolls["hand_bare"] = _roll_strip("hand_bare")
	for slot in PaperDoll.SLOTS:
		for id in PaperDoll.SLOTS[slot]:
			library.swatches[slot + "_" + id] = _swatch(slot, id)
	return ResourceSaver.save(library, PaperDoll.PATH)


## 物理職業的琥珀短刃。沿用 B 版色票和掌心，三張貼圖一起存進外觀資源。
static func _generate_blade() -> Error:
	var rows := [
		".i", ".imi", ".imyi", ".immyi", "..immyi", "..immygi",
		"...immyi", "...immygi", "...immygi", "....immygi",
		"....immygi", "....immygi", ".....immygi", ".....immygi",
		"....i.imygi..i", "....iyimgi..iyi", "....igyoiyymgi",
		".....igmtyggi", "......iyogi", ".......igi", ".......idi",
		".......ibi", ".......idi", ".......ibi", ".......idi",
		"......iygi", "......igyi", ".......ii",
	]
	var maps := _blank()
	_stamp_maps(maps.albedo, maps.normal, maps.material, rows, Vector2i(12, 16),
		false, "blade", 0, {})
	var blade := WeaponVisual.new()
	blade.grip_pixel = CharacterAnimation.GRIP
	blade.texture = ImageTexture.create_from_image(maps.albedo)
	blade.normal_texture = ImageTexture.create_from_image(maps.normal)
	blade.material_texture = ImageTexture.create_from_image(_apply_rim_mask(maps.material, maps.albedo, {}))
	return ResourceSaver.save(blade, "res://assets/weapons/amber_blade.res", ResourceSaver.FLAG_COMPRESS)
