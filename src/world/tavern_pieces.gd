extends TownPieces
## 旅店的炊具、旅人行李與通往客房的木梯和走廊。

const COPPER := Color("#cd7346")
const TEAL := Color("#308483")
const WINE := Color("#a03946")
const HONEY := Color("#f3bc65")
const AISLE_EXTENSION := 0.68
const GALLERY_HEIGHT := 2.585
const DOORS := [-2.09, 0.0, 2.08]
const STAIR_RUN := 3.14
const STAIR_WIDTH := 1.38
const ROOM_COLORS := [TEAL, Color("#c3503b"), Color("#e7a23a")]


## 保留旅店原有月牙，改用大廳掛旗的磚紅底與金邊。
static func street_sign() -> Node3D:
	var root := Node3D.new()
	var gold := paint(Color("#ffdc70"))
	var red := paint(Color("#982f32"))
	var oak := _wood(TIMBER)
	# 雙木托架把月牙牌架到短簷前，避開街樹的樹冠。
	for side: float in [-0.43, 0.43]:
		Build.box(root, Vector3(0.11, 0.12, 0.71), Vector3(side, 0.28, -0.355), oak)
		Build.box(root, Vector3(0.08, 0.08, 0.61), Vector3(side, 0.071, -0.416), oak, Vector3(-36, 0, 0))
	Build.box(root, Vector3(1.22, 0.91, 0.14), Vector3.ZERO, oak)
	Build.box(root, Vector3(1.14, 0.83, 0.05), Vector3(0, 0, 0.077), gold)
	Build.box(root, Vector3(1.07, 0.76, 0.04), Vector3(0, 0, 0.109), red)
	Build.box(root, Vector3(0.42, 0.42, 0.04), Vector3(-0.06, -0.014, 0.138), gold, Vector3(0, 0, 45))
	Build.box(root, Vector3(0.33, 0.33, 0.04), Vector3(0.054, 0.059, 0.166), red, Vector3(0, 0, 45))
	for p: Vector2 in [Vector2(0.2, 0.128), Vector2(0.358, -0.079)]:
		Build.box(root, Vector3(0.09, 0.09, 0.09), Vector3(p.x, p.y, 0.167), gold, Vector3(0, 0, 45))
	return root


static func _loaf(root: Node3D, at: Vector3) -> void:
	Build.box(root, Vector3(0.53, 0.049, 0.33), at + Vector3.UP * 0.025, _wood(WOOD))
	Build.box(root, Vector3(0.44, 0.15, 0.26), at + Vector3.UP * 0.123, paint(Color("#c67235")))
	Build.box(root, Vector3(0.38, 0.056, 0.21), at + Vector3.UP * 0.212, paint(HONEY))
	for i in range(-1, 2):
		Build.box(root, Vector3(0.043, 0.022, 0.18), at + Vector3(i * 0.117, 0.24, 0), paint(CREAM), Vector3(0, 22, 0))


static func _bowl(root: Node3D, at: Vector3, fruit: bool) -> void:
	Build.box(root, Vector3(0.32, 0.09, 0.31), at + Vector3.UP * 0.045, paint(TEAL))
	Build.box(root, Vector3(0.41, 0.07, 0.4), at + Vector3.UP * 0.115, paint(CREAM))
	if fruit:
		for i in 5:
			var p := at + Vector3(0.09 if i % 2 else -0.09, 0.2, 0.09 if i < 2 else -0.09)
			if i == 4:
				p = at + Vector3.UP * 0.33
			Build.box(root, Vector3.ONE * 0.148, p, paint(HONEY if i % 3 == 0 else Color("#da4033")), Vector3(0, i * 23, 0))
			Build.box(root, Vector3(0.084, 0.068, 0.038), p + Vector3(0.03, 0.09, 0), paint(Color("#589652")), Vector3(0, 0, 28))
	else:
		Build.box(root, Vector3(0.34, 0.028, 0.33), at + Vector3.UP * 0.15, paint(Color("#c15827")))
		for i in 4:
			Build.box(root, Vector3(0.071, 0.042, 0.069), at + Vector3(-0.11 + i * 0.07, 0.169, 0.068 if i % 2 else -0.07),
				paint(HONEY if i % 2 else Color("#78a74c")), Vector3(0, 23 * i, 0))
		Build.box(root, Vector3(0.036, 0.32, 0.044), at + Vector3(0.17, 0.27, 0), paint(SAND_TRIM), Vector3(0, 0, -41))


static func _napkin(root: Node3D, x: float, y: float, color: Color) -> void:
	var fabric := paint(color)
	Build.box(root, Vector3(0.68, 0.01, 0.79), Vector3(x, y + 0.005, 0), fabric)
	Build.box(root, Vector3(0.68, 0.26, 0.027), Vector3(x, y - 0.12, 0.397), fabric)
	Build.box(root, Vector3(0.68, 0.044, 0.032), Vector3(x, y - 0.183, 0.398), paint(HONEY))
	for i in 6:
		Build.box(root, Vector3(0.06, 0.087, 0.024), Vector3(x + (i - 2.5) * 0.117, y - 0.272, 0.397), fabric)


static func supper(length: float, east: bool) -> Node3D:
	var root := long_table(length, 0, false)
	# 燭台在靠牆一頭，熱湯和麵包放走道側，兩張桌同一塊織布異色相對。
	var side := -1 if east else 1
	_napkin(root, 0.53 * side, 0.7, TEAL if east else WINE)
	_bowl(root, Vector3(0.5 * side, 0.71, 0.117 * side), east)
	var bread := Node3D.new()
	bread.position = Vector3(1.02 * side, 0.7, 0.13 * side)
	bread.rotation_degrees.y = 13 * side
	root.add_child(bread)
	_loaf(bread, Vector3.ZERO)
	var candles := SetPieces.candles(17 if east else 8)
	candles.position = Vector3(-0.76 * side, 0.7, 0)
	root.add_child(candles)
	for end: int in [-1, 1]:
		var at := Vector3(0, 0.7, end * 0.19)
		Build.box(root, Vector3(0.155, 0.189, 0.158), at + Vector3.UP * 0.094, paint(COPPER))
		Build.box(root, Vector3(0.16, 0.034, 0.16), at + Vector3.UP * 0.19, paint(CREAM))
		Build.box(root, Vector3(0.084, 0.099, 0.054), at + Vector3(-side * 0.11, 0.095, 0), paint(HONEY))
		for bench_side: int in [-1, 1]:
			Build.box(root, Vector3(0.088, 0.085, 0.32), Vector3((length * 0.5 - 0.34) * end, 0.38, 0.7 * bench_side), paint(COPPER))
	return root


static func lamp_table() -> Node3D:
	var root := Node3D.new()
	var dark := _wood(WOOD_DARK)
	for x: float in [-0.28, 0.28]:
		for z: float in [-0.235, 0.235]:
			Build.box(root, Vector3(0.085, 0.51, 0.085), Vector3(x, 0.255, z), dark)
	Build.box(root, Vector3(0.76, 0.086, 0.68), Vector3(0, 0.545, 0), _wood())
	Build.collider(root, Vector3(0.76, 0.86, 0.68), Vector3(0, 0.43, 0))
	Build.box(root, Vector3(0.37, 0.082, 0.37), Vector3(0, 0.626, 0), paint(COPPER))
	var lantern := seed_lantern(0.8)
	lantern.position = Vector3(0, 0.961, 0)
	root.add_child(lantern)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.028, 0.183, 0.03), Vector3(side * 0.087, 1.34, 0), paint(HONEY))
	Build.box(root, Vector3(0.202, 0.029, 0.03), Vector3(0, 1.43, 0), paint(HONEY))
	return root


static func fireside() -> Node3D:
	var root := fireplace()
	var iron := paint(IRON)
	var copper := paint(COPPER)
	# 矮爐欄剪影。留出正中的火芯，熄火後仍可見柴火與掛鍋。
	for i in range(-3, 4):
		var x := i * 0.191
		Build.box(root, Vector3(0.036, 0.33, 0.036), Vector3(x, 0.34, 0.67), iron)
		Build.box(root, Vector3(0.07, 0.07, 0.07), Vector3(x, 0.52, 0.67), copper, Vector3(0, 0, 45))
	Build.box(root, Vector3(1.29, 0.048, 0.054), Vector3(0, 0.41, 0.67), iron)
	Build.box(root, Vector3(0.15, 0.15, 0.55), Vector3(-0.39, 1.66, 0.47), iron)
	Build.box(root, Vector3(0.044, 0.46, 0.044), Vector3(-0.39, 1.4, 0.65), iron)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.04, 0.34, 0.04), Vector3(-0.39 + side * 0.11, 1.09, 0.65), iron, Vector3(0, 0, 39 * side))
	Build.box(root, Vector3(0.39, 0.3, 0.37), Vector3(-0.39, 0.82, 0.65), copper)
	Build.box(root, Vector3(0.44, 0.063, 0.41), Vector3(-0.39, 0.97, 0.65), iron)
	Build.box(root, Vector3(0.29, 0.045, 0.28), Vector3(-0.39, 0.67, 0.65), iron)
	for side: int in [-1, 1]:
		# 爐側長柄火鉗，碗形燭座置於石台上。
		var x := 1.02 * side
		Build.box(root, Vector3(0.11, 0.17, 0.085), Vector3(x, 1.52, 0.586), copper)
		Build.box(root, Vector3(0.064, 1.08, 0.064), Vector3(x, 0.94, 0.64), iron)
		Build.box(root, Vector3(0.2, 0.21, 0.063), Vector3(x, 0.41, 0.64), iron, Vector3(0, 0, 9 * side))
		Build.box(root, Vector3(0.36, 0.07, 0.36), Vector3(x, 2.19, 0.45), copper)
		for i in range(-1, 2):
			var h := 0.33 if i == 0 else 0.19
			Build.box(root, Vector3(0.09, h, 0.088), Vector3(x + i * 0.112, 2.22 + h * 0.5, 0.45), paint(CREAM))
			Build.box(root, Vector3(0.049, 0.106, 0.05), Vector3(x + i * 0.112, 2.26 + h, 0.45), Mats.emissive(Color("#ffc060"), 4.0))
	for y: float in [3.35, 4.03]:
		Build.box(root, Vector3(1.29, 0.095, 0.85), Vector3(0, y, -0.18), copper)
	return root


static func taproom() -> Node3D:
	var root := bar_counter(true, AISLE_EXTENSION)
	var brass := paint(HONEY)
	var pale := paint(CREAM)
	_napkin(root, -0.37, 0.965, CREAM)
	_loaf(root, Vector3(-0.37, 0.976, 0.03))
	Build.box(root, Vector3(0.097, 0.09, 0.19), Vector3(-1.1, 1.19, 0.32), brass)
	Build.box(root, Vector3(0.078, 0.12, 0.08), Vector3(-1.1, 1.155, 0.406), brass)
	for i in 4:
		var x := -1.05 + i * 0.7
		Build.box(root, Vector3(0.62, 0.065, 0.05), Vector3(x, 0.19, 0.353), paint(COPPER))
		if i == 0 or i == 3:
			Build.box(root, Vector3(0.32, 0.31, 0.051), Vector3(x, 0.49, 0.35), paint(TEAL), Vector3(0, 0, 45))
			Build.box(root, Vector3(0.12, 0.12, 0.07), Vector3(x, 0.49, 0.356), brass, Vector3(0, 0, 45))
	# 與吧台酒架的兩排瓶身對齊，補上瓶頸與淺色紙標。
	var shelf_z := -0.93 - AISLE_EXTENSION
	for row in 2:
		var y := 1.33 + row * 0.45
		for i in 9:
			var x := -1.36 + i * 0.34
			var h := 0.18 + 0.06 * ((i + row) % 3)
			Build.box(root, Vector3(0.056, 0.085, 0.056), Vector3(x, y + h + 0.041, shelf_z), brass)
			Build.box(root, Vector3(0.107, 0.066, 0.106), Vector3(x, y + h * 0.4, shelf_z), pale)
	for i in 4:
		var x := -1.17 + 0.78 * i
		for turn: int in [0, 45]:
			Build.box(root, Vector3(0.254, 0.254, 0.048), Vector3(x, 1.077, shelf_z + turn * 0.0001), pale, Vector3(0, 0, turn))
		Build.box(root, Vector3(0.15, 0.15, 0.052), Vector3(x, 1.077, shelf_z + 0.012), paint(TEAL))
	return root


## 皮革提袋、黃銅扣帶與綁在袋上方的鋪蓋捲。
static func baggage(color: Color) -> Node3D:
	var root := Node3D.new()
	var strap := paint(Color("#593849"))
	var bedroll := paint(color)
	Build.box(root, Vector3(0.78, 0.54, 0.435), Vector3(0, 0.27, 0), paint(Color("#b16838")))
	Build.box(root, Vector3(0.8, 0.19, 0.48), Vector3(0, 0.454, 0), paint(Color("#d88f4b")))
	Build.box(root, Vector3(0.96, 0.27, 0.3), Vector3(0, 0.683, 0), bedroll)
	Build.box(root, Vector3(0.95, 0.25, 0.25), Vector3(0, 0.683, 0), bedroll, Vector3(45, 0, 0))
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.085, 0.73, 0.5), Vector3(side * 0.23, 0.38, 0), strap)
		Build.box(root, Vector3(0.085, 0.129, 0.35), Vector3(side * 0.23, 0.79, 0), strap)
		Build.box(root, Vector3(0.125, 0.14, 0.055), Vector3(side * 0.23, 0.34, 0.258), paint(HONEY))
		Build.box(root, Vector3(0.054, 0.063, 0.06), Vector3(side * 0.23, 0.34, 0.26), strap)
		Build.box(root, Vector3(0.026, 0.16, 0.16), Vector3(side * 0.48, 0.683, 0), paint(CREAM))
	return root


## 每個門楣與兩面踏毯都重複相同數目的金扣，深夜或看不出色相也能辨房。
static func _room_studs(root: Node3D, room: int, center: Vector3, angle: Vector3) -> void:
	var edge := paint(Color("#632d2a"))
	var gold := paint(Color("#ffdf83"))
	for i in room + 1:
		var p := center + Vector3.RIGHT * (i - room * 0.5) * 0.225
		Build.box(root, Vector3(0.151, 0.151, 0.018), p, edge, angle)
		Build.box(root, Vector3(0.116, 0.116, 0.029), p, gold, angle)


static func room_mat(room: int) -> Node3D:
	var root := Node3D.new()
	var gold := paint(Color("#ffdf83"))
	Build.box(root, Vector3(1.16, 0.018, 0.87), Vector3(0, 0.009, 0), paint(ROOM_COLORS[room]))
	for side: int in [-1, 1]:
		Build.box(root, Vector3(1.14, 0.011, 0.039), Vector3(0, 0.021, side * 0.36), gold)
		Build.box(root, Vector3(0.04, 0.011, 0.75), Vector3(side * 0.502, 0.022, 0), gold)
	_room_studs(root, room, Vector3(0, 0.025, 0.101), Vector3(-90, 45, 0))
	return root


static func _room_mark(root: Node3D, x: float, room: int) -> void:
	Build.box(root, Vector3(0.855, 0.32, 0.095), Vector3(x, 3.97, -0.332), paint(Color("#632d2a")))
	Build.box(root, Vector3(0.785, 0.266, 0.111), Vector3(x, 3.97, -0.329), paint(ROOM_COLORS[room]))
	_room_studs(root, room, Vector3(x, 3.97, -0.266), Vector3(0, 0, 45))
	var mat := room_mat(room)
	mat.position = Vector3(x, GALLERY_HEIGHT, -0.075)
	root.add_child(mat)


## 觀景廊分三間客房，房門加深門楣，拱托下面掛串香草。
static func lodging() -> Node3D:
	var root := inn_gallery(GALLERY_HEIGHT, DOORS)
	var wood := _wood(Color("#bc8551"))
	var brass := paint(HONEY)
	for i in DOORS.size():
		var x: float = DOORS[i]
		Build.box(root, Vector3(1.49, 0.106, 0.22), Vector3(x, 4.1, -0.48), wood)
		for side: int in [-1, 1]:
			Build.box(root, Vector3(0.11, 1.5, 0.19), Vector3(x + side * 0.6, 3.32, -0.48), wood)
			Build.box(root, Vector3(0.088, 0.45, 0.16), Vector3(x + side * 0.46, 3.93, -0.41), wood, Vector3(0, 0, 45 * side))
		_room_mark(root, x, i)
	var preset: Dictionary = TimeOfDay.PRESETS.inn_door
	for x: float in [-1.04, 1.04]:
		Build.box(root, Vector3(0.11, 0.13, 0.51), Vector3(x, 3.76, -0.48), wood)
		Build.box(root, Vector3(0.148, 0.24, 0.148), Vector3(x, 3.58, -0.25), Mats.lamp_glow())
		for y: float in [3.437, 3.726]:
			Build.box(root, Vector3(0.22, 0.06, 0.22), Vector3(x, y, -0.25), brass)
		Build.warm_light(root, Vector3(x, 3.57, -0.04), preset.energy, preset.range)
	Build.box(root, Vector3(5.93, 0.057, 0.059), Vector3(0, 2.47, 0.85), brass)
	for x: float in [-2.0, 0.15]:
		Build.box(root, Vector3(0.04, 0.42, 0.04), Vector3(x, 2.26, 0.79), brass)
		for i in range(-1, 2):
			var shade := Color("#85a457") if i else Color("#558753")
			Build.box(root, Vector3(0.095, 0.36, 0.136), Vector3(x + i * 0.09, 2.04, 0.79),
				paint(shade), Vector3(0, 0, 19 * i))
		Build.box(root, Vector3(0.218, 0.077, 0.17), Vector3(x, 2.175, 0.79), paint(WINE))
	return root


## 三角坡與兩側護欄共用高度線，坡下封實，不可從吧檯側面穿入。
static func _stair_body(root: Node3D, x: float, width: float, rail_height: float) -> void:
	var vertices := PackedVector3Array()
	for side: int in [-1, 1]:
		var edge := x + side * width * 0.5
		vertices.append(Vector3(edge, -0.08, 0))
		vertices.append(Vector3(edge, GALLERY_HEIGHT + rail_height, 0))
		vertices.append(Vector3(edge, rail_height, STAIR_RUN))
		vertices.append(Vector3(edge, -0.08, STAIR_RUN))
	var hull := ConvexPolygonShape3D.new()
	hull.points = vertices
	hull.margin = 0.002
	var shape := CollisionShape3D.new()
	shape.shape = hull
	var body := StaticBody3D.new()
	body.add_child(shape)
	if rail_height == 0.0:
		body.add_to_group("upper_floors")
	root.add_child(body)


## 連續斜坡供角色行走，木踏階與側梁作外觀；斜坡上端與走廊樓板平接。
static func stairs() -> Node3D:
	var root := Node3D.new()
	var dark := _wood(WOOD_DARK)
	var wood := _wood(Color("#c89a66"))
	var brass := paint(HONEY)
	var steps := 12
	var rise := GALLERY_HEIGHT / steps
	var tread := STAIR_RUN / steps
	var angle := rad_to_deg(atan2(rise, tread))
	var length := Vector2(STAIR_RUN, GALLERY_HEIGHT).length()
	_stair_body(root, 0, STAIR_WIDTH, 0)
	for i in steps:
		var level := GALLERY_HEIGHT - rise * i
		Build.box(root, Vector3(STAIR_WIDTH, 0.087, tread), Vector3(0, level - 0.0435, (i + 0.5) * tread), wood)
		Build.box(root, Vector3(STAIR_WIDTH - 0.1, rise, 0.048), Vector3(0, level - rise * 0.5, (i + 1) * tread - 0.024), dark)
		Build.box(root, Vector3(STAIR_WIDTH - 0.2, 0.033, 0.045), Vector3(0, level - 0.011, (i + 1) * tread - 0.013), brass)
	for side: int in [-1, 1]:
		var x := (STAIR_WIDTH - 0.1) * 0.5 * side
		_stair_body(root, x, 0.1, 0.69)
		for i in range(0, steps + 1, 4):
			var level := GALLERY_HEIGHT - rise * i
			Build.box(root, Vector3(0.107, 0.83, 0.107), Vector3(x, level + 0.272, i * tread), dark)
			Build.box(root, Vector3(0.15, 0.097, 0.15), Vector3(x, level + 0.731, i * tread), brass)
			if i == steps:
				Build.box(root, Vector3(0.11, 0.156, 0.11), Vector3(x, 0.85, i * tread), Mats.lamp_glow())
				Build.box(root, Vector3(0.16, 0.055, 0.16), Vector3(x, 0.946, i * tread), brass)
		Build.box(root, Vector3(0.124, 0.29, length), Vector3(x, GALLERY_HEIGHT * 0.5 - 0.1, STAIR_RUN * 0.5), dark, Vector3(angle, 0, 0))
		Build.box(root, Vector3(0.106, 0.105, length), Vector3(x, GALLERY_HEIGHT * 0.5 + 0.6, STAIR_RUN * 0.5), wood, Vector3(angle, 0, 0))
	return root


## 從梁架伸出的壁掛燭盤，視線下方留給櫃台。
static func chandelier() -> Node3D:
	var root := Node3D.new()
	var brass := paint(HONEY)
	var dark := paint(Color("#643937"))
	Build.box(root, Vector3(0.15, 0.16, 1.4), Vector3(0, 0, -0.6), _wood())
	Build.box(root, Vector3(0.11, 0.85, 0.12), Vector3(0, -0.21, -0.88), _wood(), Vector3(56, 0, 0))
	Build.box(root, Vector3(0.075, 0.54, 0.075), Vector3(0, -0.26, 0), brass)
	for i in 8:
		var arm := Node3D.new()
		root.add_child(arm)
		arm.rotation.y = i * TAU / 8
		Build.box(arm, Vector3(0.49, 0.11, 0.11), Vector3(0, -1.29, 0.54), dark)
		Build.box(arm, Vector3(0.47, 0.046, 0.12), Vector3(0, -1.25, 0.54), brass)
		if i % 2 == 0:
			Build.box(arm, Vector3(0.036, 0.94, 0.036), Vector3(0, -0.88, 0.27), brass, Vector3(-35, 0, 0))
		else:
			Build.box(arm, Vector3(0.18, 0.057, 0.19), Vector3(0, -1.21, 0.56), brass)
			Build.box(arm, Vector3(0.088, 0.23, 0.088), Vector3(0, -1.09, 0.56), paint(CREAM))
			Build.box(arm, Vector3(0.055, 0.119, 0.055), Vector3(0, -0.921, 0.56), Mats.emissive(Color("#ffc060"), 4.0))
	return root
