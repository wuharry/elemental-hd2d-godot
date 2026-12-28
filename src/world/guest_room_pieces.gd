extends TownPieces
## 旅店二樓客房。床頭在 -Z，寢具與木框的尺寸跟房型，站點留在床側和床尾。

const Inn := preload("res://src/world/tavern_pieces.gd")
const TEAL: Color = Inn.ROOM_COLORS[0]
const RUSSET: Color = Inn.ROOM_COLORS[1]
const AMBER: Color = Inn.ROOM_COLORS[2]
const WALNUT := Color("#805137")
const LINEN := Color("#ffebcd")
const HONEY := Color("#dab06b")
const INDIGO := Color("#373950")
const PLUM := Color("#762e43")
## 把旅人星、山峰和商旅百合從地毯織到床腳；合併同一行連續織線。
const PATTERNS := {
	TEAL: ["...x...", "...x...", "..xxx..", "xxx.xxx", "..xxx..", "...x...", "...x..."],
	RUSSET: ["...x...", "..xxx..", "..x.x..", ".xxxxx.", ".x...x.", "xx.x.xx", "xxxxxxx"],
	AMBER: ["...x...", "..xxx..", "x.xxx.x", "xx.x.xx", ".xxxxx.", "...x...", "..xxx.."],
}


static func _embroidery(root: Node3D, dye: Color, p: Vector3, step: float, thread: Color) -> void:
	var pattern: Array = PATTERNS[dye]
	for row in pattern.size():
		var line: String = pattern[row]
		var x := line.find("x")
		while x >= 0:
			var end := (line + ".").find(".", x)
			var center := Vector3((x + end - 7) * 0.5, 0, row - 3) * step
			Build.box(root, Vector3((end - x) * step, 0.008, step), p + center, paint(thread))
			x = line.find("x", end)


static func bed(dye: Color) -> Node3D:
	var root := Node3D.new()
	var suite := dye == AMBER
	var width := 2.42 if suite else 1.65
	var accent := PLUM if suite else INDIGO
	var fabric := paint(dye)
	var stitch := paint(HONEY)
	var frame := _wood(WALNUT)
	Build.collider(root, Vector3(width + 0.08, 1.06, 2.91), Vector3(0, 0.53, 0))
	Build.box(root, Vector3(width, 0.22, 2.81), Vector3(0, 0.39, 0), frame)
	Build.box(root, Vector3(width - 0.08, 0.22, 2.65), Vector3(0, 0.61, 0), paint(LINEN))
	Build.box(root, Vector3(width + 0.025, 0.145, 1.89), Vector3(0, 0.772, 0.35), fabric)
	Build.box(root, Vector3(width + 0.04, 0.089, 0.21), Vector3(0, 0.856, -0.529), paint(LINEN))
	Build.box(root, Vector3(width + 0.04, 0.03, 0.65), Vector3(0, 0.854, 0.74), paint(accent))
	_embroidery(root, dye, Vector3(0, 0.87, 0.74), 0.073, LINEN)
	Build.box(root, Vector3(width, 1.09, 0.13), Vector3(0, 0.91, -1.35), frame)
	Build.box(root, Vector3(width, 0.39, 0.13), Vector3(0, 0.6, 1.35), frame)
	Build.box(root, Vector3(width - 0.22, 0.46, 0.079), Vector3(0, 1.16, -1.29), paint(accent))
	Build.box(root, Vector3(width, 0.086, 0.18), Vector3(0, 1.46, -1.35), _wood())
	Build.box(root, Vector3(width - 0.22, 0.047, 0.18), Vector3(0, 0.785, 1.35), stitch)
	for i in range(-2, 3):
		Build.box(root, Vector3(0.08, 0.08, 0.034), Vector3(i * width * 0.15, 1.17, -1.24), stitch, Vector3(0, 0, 45))
	for side: int in [-1, 1]:
		# 被面垂在兩邊，腳端織帶連著穗子。
		var x := (width * 0.5 + 0.003) * side
		Build.box(root, Vector3(0.05, 0.37, 1.83), Vector3(x, 0.646, 0.34), fabric)
		Build.box(root, Vector3(0.06, 0.42, 0.642), Vector3(x, 0.639, 0.74), paint(accent))
		for j in range(-2, 3):
			Build.box(root, Vector3(0.054, 0.095, 0.045), Vector3(x, 0.393, 0.74 + j * 0.11), stitch)
		Build.box(root, Vector3(width + 0.051, 0.014, 0.034), Vector3(0, 0.872, 0.74 + side * 0.284), stitch)
		for i in [0.19, 0.34]:
			Build.box(root, Vector3(0.052, 0.009, 0.69), Vector3(side * (width * 0.5 - i), 0.845, -0.028), stitch)
		Build.box(root, Vector3(0.142, 0.148, 0.132), Vector3(side * width * 0.28, 0.584, 1.42), stitch, Vector3(0, 0, 45))
		for end: int in [-1, 1]:
			var h := (3.22 if suite else 1.58) if end < 0 else 0.89
			var p := Vector3((width * 0.5 - 0.06) * side, 0, 1.35 * end)
			Build.box(root, Vector3(0.19, h, 0.19), p + Vector3.UP * h * 0.5, frame)
			Build.box(root, Vector3(0.21, 0.084, 0.21), p + Vector3.UP * h, stitch)
			Build.box(root, Vector3(0.225, 0.065, 0.225), p + Vector3.UP * (h - 0.14), _wood())
	for i in (2 if suite else 1):
		var x := 0.51 * (2 * i - 1) if suite else 0.0
		var pillow := Node3D.new()
		pillow.position = Vector3(x, 0.821, -0.94)
		pillow.rotation_degrees.y = i * 5 - 3
		root.add_child(pillow)
		Build.box(pillow, Vector3(0.94, 0.22, 0.52), Vector3.ZERO, paint(LINEN))
		Build.box(pillow, Vector3(0.8, 0.064, 0.42), Vector3.UP * 0.123, paint(LINEN))
		for end: int in [-1, 1]:
			Build.box(pillow, Vector3(0.043, 0.235, 0.53), Vector3(0.433 * end, 0, 0), fabric)
	if suite:
		_canopy(root, width)
	return root


static func _canopy(root: Node3D, width: float) -> void:
	var valance := paint(PLUM)
	var trim := paint(HONEY)
	# 連到床頭板的軟包靠背，金扣只在枕頭上方。
	Build.box(root, Vector3(width - 0.24, 1.27, 0.123), Vector3(0, 2.093, -1.35), _wood(WALNUT))
	Build.box(root, Vector3(width - 0.37, 1.17, 0.063), Vector3(0, 2.091, -1.27), valance)
	for i in range(-2, 3):
		for j in 3:
			var p := Vector3(i * 0.382, 1.678 + j * 0.328 + 0.139 * (i % 2), -1.229)
			Build.box(root, Vector3(0.076, 0.079, 0.044), p, trim, Vector3(0, 0, 45))
	Build.box(root, Vector3(width, 0.09, 0.74), Vector3(0, 3.03, -1.03), valance)
	Build.box(root, Vector3(width + 0.18, 0.13, 0.15), Vector3(0, 3.11, -0.67), _wood())
	for side: int in [-1, 1]:
		var x := side * (width * 0.5 - 0.06)
		Build.box(root, Vector3(0.15, 0.12, 0.87), Vector3(x, 3.11, -1.03), _wood())
		Build.box(root, Vector3(0.082, 0.75, 0.091), Vector3(x, 2.85, -1.05), _wood(), Vector3(45, 0, 0))
		for i in range(-1, 2):
			var hue := PLUM if i == 0 else PLUM.lightened(0.1)
			var p := Vector3(x + 0.055 * i, 2.28, -0.97 + i * 0.097)
			Build.box(root, Vector3(0.124, 1.48, 0.29), p, cloth(hue, 0.015), Vector3(-7, 0, 0))
		Build.box(root, Vector3(0.31, 0.081, 0.55), Vector3(x, 1.86, -0.91), trim)
		Build.box(root, Vector3(0.18, 0.18, 0.14), Vector3(x, 1.85, -0.63), trim, Vector3(0, 0, 45))
	for i in range(-5, 6):
		var drop := 0.34 - absf(i) * 0.032
		Build.box(root, Vector3(0.22, drop, 0.085), Vector3(0.22 * i, 3.06 - drop * 0.5, -0.66), valance)
		Build.box(root, Vector3(0.22, 0.051, 0.095), Vector3(0.22 * i, 3.06 - drop, -0.66), trim)


static func nightstand(dye: Color) -> Node3D:
	var root := Node3D.new()
	Build.collider(root, Vector3(0.83, 0.84, 0.84), Vector3(0, 0.42, 0))
	Build.box(root, Vector3(0.72, 0.75, 0.71), Vector3(0, 0.375, 0), _wood(WALNUT))
	Build.box(root, Vector3(0.82, 0.095, 0.81), Vector3(0, 0.791, 0), _wood())
	for h: float in [0.27, 0.57]:
		Build.box(root, Vector3(0.62, 0.25, 0.046), Vector3(0, h, 0.36), paint(dye))
		Build.box(root, Vector3(0.14, 0.06, 0.071), Vector3(0, h, 0.4), Mats.metal(HONEY))
	_lamp(root, Vector3(0, 0.84, 0))
	return root


static func _lamp(root: Node3D, at: Vector3) -> void:
	var lamp := seed_lantern(0.77)
	lamp.position = at + Vector3.UP * 0.362
	root.add_child(lamp)
	var brass := Mats.metal(HONEY)
	Build.box(root, Vector3(0.43, 0.112, 0.43), at + Vector3.UP * 0.056, brass)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.029, 0.133, 0.038), at + Vector3(0.079 * side, 0.697, 0), brass)
	Build.box(root, Vector3(0.182, 0.036, 0.039), at + Vector3.UP * 0.757, brass)


static func rug(dye: Color, width: float, length: float) -> Node3D:
	var root := Node3D.new()
	var border := PLUM if dye == AMBER else INDIGO
	Build.box(root, Vector3(width, 0.022, length), Vector3.UP * 0.022, paint(border))
	Build.box(root, Vector3(width - 0.49, 0.011, length - 0.49), Vector3.UP * 0.036, paint(dye.darkened(0.35)))
	for side: int in [-1, 1]:
		for edge: float in [0.064, 0.227]:
			Build.box(root, Vector3(width - 2 * edge, 0.014, 0.032), Vector3(0, 0.037, (length * 0.5 - edge) * side), paint(HONEY))
			Build.box(root, Vector3(0.032, 0.014, length - 2 * edge - 0.032), Vector3((width * 0.5 - edge) * side, 0.037, 0), paint(HONEY))
		for i in range(-10, 11):
			var fringe := Vector3((width - 0.26) * 0.05 * i, 0.023, (length * 0.5 + 0.048) * side)
			Build.box(root, Vector3(0.063, 0.016, 0.118), fringe, paint(HONEY if i % 2 else LINEN))
		for i in range(-8, 9):
			var p := Vector3(side * (width * 0.5 - 0.147), 0.037, (length - 0.34) * i / 16)
			Build.box(root, Vector3(0.074, 0.01, 0.074), p, paint(HONEY if i % 2 else dye), Vector3(0, 45, 0))
		_embroidery(root, dye, Vector3(0, 0.043, side * (length * 0.5 - 0.67)), 0.084, HONEY)
		for end: int in [-1, 1]:
			for i in 4:
				var p := Vector3(side * (width * 0.5 - 0.42 - i * 0.15), 0.042, end * (length * 0.5 - 0.84 + i * 0.138))
				Build.box(root, Vector3(0.11, 0.012, 0.11), p, paint(dye if i % 2 else HONEY), Vector3(0, 45, 0))
	return root


## 同一套榫接桌腳。椅背在 +Z，座位朝桌沿，家具只擋自己的佔地。
static func _table(width: float, depth: float, height: float) -> Node3D:
	var root := Node3D.new()
	var frame := _wood(WALNUT)
	Build.collider(root, Vector3(width, height, depth), Vector3.UP * height * 0.5)
	Build.box(root, Vector3(width, 0.11, depth), Vector3.UP * (height - 0.055), _wood(Color("#bc8356")))
	Build.box(root, Vector3(width - 0.118, 0.12, depth - 0.135), Vector3.UP * (height - 0.17), frame)
	for side: int in [-1, 1]:
		var x := side * (width * 0.5 - 0.12)
		for end: int in [-1, 1]:
			var p := Vector3(x, 0, end * (depth * 0.5 - 0.12))
			Build.box(root, Vector3(0.102, height - 0.09, 0.103), p + Vector3.UP * (height - 0.09) * 0.5, frame)
			Build.box(root, Vector3(0.142, 0.092, 0.14), p + Vector3.UP * 0.046, _wood())
		Build.box(root, Vector3(0.058, 0.08, depth - 0.24), Vector3(x, 0.237, 0), frame)
	return root


static func _chair(root: Node3D, dye: Color, z: float) -> void:
	var chair := _table(0.73, 0.65, 0.43)
	chair.position.z = z
	chair.rotation_degrees.y = 180 if z < 0 else 0
	root.add_child(chair)
	var wood := _wood(WALNUT)
	Build.box(chair, Vector3(0.66, 0.09, 0.54), Vector3(0, 0.469, -0.034), paint(dye))
	for side: int in [-1, 1]:
		var x := side * 0.264
		Build.box(chair, Vector3(0.086, 0.68, 0.094), Vector3(x, 0.756, 0.267), wood)
		Build.box(chair, Vector3(0.113, 0.068, 0.115), Vector3(x, 1.094, 0.267), paint(HONEY))
	Build.box(chair, Vector3(0.588, 0.28, 0.085), Vector3(0, 0.907, 0.267), wood)
	Build.box(chair, Vector3(0.442, 0.19, 0.103), Vector3(0, 0.91, 0.266), paint(dye))
	Build.box(chair, Vector3(0.112, 0.112, 0.118), Vector3(0, 0.91, 0.266), paint(HONEY), Vector3(0, 0, 45))


## 單間的旅誌信封、山行隊的路線圖、商人的帳本與銅幣各有各的位置。
static func writing_desk(dye: Color) -> Node3D:
	var compact := dye == AMBER
	var root := _table(1.69 if compact else 2.36, 0.98, 0.81)
	_chair(root, dye, 0.946)
	_lamp(root, Vector3(-0.565 if compact else -0.826, 0.81, -0.104))
	if dye == RUSSET:
		Build.box(root, Vector3(1.06, 0.035, 0.733), Vector3(0.103, 0.828, -0.012), paint(LINEN))
		for i in 7:
			var p := Vector3(-0.25 + i * 0.119, 0.852, sin(i * 1.12) * 0.087 - 0.015)
			Build.box(root, Vector3(0.092, 0.012, 0.064), p, paint(TEAL), Vector3(0, 15, 0))
		for i in 3:
			Build.box(root, Vector3(0.093, 0.026, 0.111), Vector3(i * 0.224 - 0.22, 0.85, -0.238),
				paint(RUSSET), Vector3(0, 45, 0))
		for side: int in [-1, 1]:
			Build.box(root, Vector3(0.073, 0.064, 0.79), Vector3(0.105 + side * 0.518, 0.854, 0), paint(HONEY))
	else:
		var open_book := TrainingProps.book()
		open_book.position = Vector3(0.024, 0.844, 0.107)
		open_book.rotation_degrees.y = -7
		root.add_child(open_book)
		if compact:
			for i in 4:
				var h := i * 0.041
				Build.box(root, Vector3(0.145, 0.04, 0.145), Vector3(0.534, 0.831 + h, 0.213),
					paint(HONEY if i % 2 else GOLD), Vector3(0, i * 45, 0))
		else:
			for i in 3:
				Build.box(root, Vector3(0.39, 0.017, 0.243), Vector3(0.726, 0.82 + i * 0.017, 0.213),
					paint(LINEN if i % 2 else SAND_TRIM), Vector3(0, 21 - i * 13, 0))
			Build.box(root, Vector3(0.093, 0.026, 0.094), Vector3(0.73, 0.876, 0.207), paint(PLUM), Vector3(0, 35, 0))
	var ink := Vector3(0.519 if compact else 0.872, 0.81, -0.173)
	Build.box(root, Vector3(0.189, 0.139, 0.191), ink + Vector3.UP * 0.07, paint(INDIGO))
	Build.box(root, Vector3(0.131, 0.05, 0.13), ink + Vector3.UP * 0.15, paint(HONEY))
	Build.box(root, Vector3(0.038, 0.441, 0.036), ink + Vector3(0.068, 0.317, 0), paint(WOOD), Vector3(0, 0, -24))
	Build.box(root, Vector3(0.111, 0.28, 0.052), ink + Vector3(0.139, 0.516, 0), paint(CREAM), Vector3(0, 0, -24))
	return root


## 兩張靠背椅面對面。瓷壺嘴朝桌心，杯子各在坐席正前方。
static func tea_table() -> Node3D:
	var root := _table(1.59, 1.03, 0.76)
	for side: int in [-1, 1]:
		_chair(root, PLUM, side * 1.018)
		var at := Vector3(0.012, 0.76, side * 0.293)
		Build.box(root, Vector3(0.346, 0.024, 0.313), at + Vector3.UP * 0.013, paint(PLUM))
		Build.box(root, Vector3(0.189, 0.139, 0.181), at + Vector3.UP * 0.093, paint(CREAM))
		Build.box(root, Vector3(0.15, 0.021, 0.14), at + Vector3.UP * 0.159, paint(WOOD_DARK))
		Build.box(root, Vector3(0.084, 0.073, 0.054), at + Vector3(0.126 * side, 0.09, 0), Mats.metal(HONEY))
	var pot := Vector3(-0.462, 0.76, 0.018)
	Build.box(root, Vector3(0.34, 0.24, 0.31), pot + Vector3.UP * 0.12, paint(CREAM))
	Build.box(root, Vector3(0.28, 0.066, 0.271), pot + Vector3.UP * 0.267, paint(TEAL))
	Build.box(root, Vector3.ONE * 0.076, pot + Vector3.UP * 0.336, paint(HONEY))
	Build.box(root, Vector3(0.109, 0.252, 0.094), pot + Vector3(0.213, 0.185, 0), paint(CREAM), Vector3(0, 0, -44))
	for y: float in [0.06, 0.195]:
		Build.box(root, Vector3(0.134, 0.046, 0.045), pot + Vector3(-0.221, y, 0), paint(TEAL))
	Build.box(root, Vector3(0.048, 0.166, 0.046), pot + Vector3(-0.267, 0.13, 0), paint(TEAL))
	var steam := AmbientLife.smoke(pot + Vector3(0.287, 0.289, 0))
	steam.amount = 4
	steam.preprocess = 1.19
	steam.lifetime = 1.19
	(steam.draw_pass_1 as BoxMesh).size = Vector3.ONE * 0.053
	root.add_child(steam)
	_lamp(root, Vector3(0.503, 0.76, 0))
	return root


## 雙扇衣櫃。滑門下留引槽，收納抽屜朝室內。
static func wardrobe(dye: Color) -> Node3D:
	var root := Node3D.new()
	var frame := _wood(WALNUT)
	var edge := _wood(Color("#c69158"))
	var brass := Mats.metal(HONEY)
	Build.collider(root, Vector3(1.58, 2.22, 0.73), Vector3(0, 1.11, 0))
	Build.box(root, Vector3(1.47, 2.14, 0.61), Vector3(0, 1.07, -0.04), frame)
	for y: float in [0.086, 0.57, 2.149]:
		Build.box(root, Vector3(1.58, 0.114, 0.73), Vector3(0, y, 0), edge)
	for side: int in [-1, 1]:
		var x := 0.344 * side
		Build.box(root, Vector3(0.66, 1.42, 0.067), Vector3(x, 1.36, 0.28), _wood())
		Build.box(root, Vector3(0.52, 1.25, 0.036), Vector3(x, 1.36, 0.323), paint(dye.darkened(0.48)))
		Build.box(root, Vector3(0.245, 0.245, 0.024), Vector3(x, 1.55, 0.351), paint(HONEY), Vector3(0, 0, 45))
		Build.box(root, Vector3(0.12, 0.12, 0.03), Vector3(x, 1.55, 0.368), paint(dye), Vector3(0, 0, 45))
		Build.box(root, Vector3(0.058, 0.22, 0.061), Vector3(side * 0.122, 1.211, 0.367), brass)
		Build.box(root, Vector3(0.654, 0.32, 0.084), Vector3(x, 0.326, 0.284), _wood())
		Build.box(root, Vector3(0.17, 0.064, 0.067), Vector3(x, 0.327, 0.355), brass)
	return root


## 旅人將背袋與靴子擱在兩層長凳。山行雙床各有一個放行李的地方。
static func luggage(dye: Color) -> Node3D:
	var root := _table(1.36, 0.69, 0.52)
	var bag := Inn.baggage(dye)
	bag.position = Vector3(0, 0.52, 0)
	root.add_child(bag)
	Build.box(root, Vector3(1.14, 0.06, 0.57), Vector3(0, 0.08, 0), _wood())
	for side: int in [-1, 1]:
		var at := Vector3(0.149 * side, 0.11, 0.014)
		Build.box(root, Vector3(0.209, 0.111, 0.356), at + Vector3.UP * 0.055, paint(WOOD_DARK))
		Build.box(root, Vector3(0.188, 0.19, 0.21), at + Vector3(0, 0.134, -0.074), paint(WALNUT))
		Build.box(root, Vector3(0.21, 0.042, 0.225), at + Vector3(0, 0.228, -0.074), paint(HONEY))
	return root


## 皮箱只在鎖孔處留扣件，不把花盆或擺設放在要翻開的箱蓋上。
static func strongbox(dye: Color) -> Node3D:
	var root := Node3D.new()
	var leather := paint(dye.darkened(0.37))
	var brass := Mats.metal(HONEY)
	Build.collider(root, Vector3(1.31, 0.75, 0.78), Vector3(0, 0.375, 0))
	Build.box(root, Vector3(1.26, 0.46, 0.695), Vector3(0, 0.23, 0), leather)
	Build.box(root, Vector3(1.29, 0.084, 0.74), Vector3(0, 0.48, 0), _wood())
	Build.box(root, Vector3(1.26, 0.19, 0.683), Vector3(0, 0.61, 0), leather)
	for side: int in [-1, 1]:
		var x := side * 0.414
		Build.box(root, Vector3(0.098, 0.724, 0.749), Vector3(x, 0.362, 0), paint(INDIGO))
		for y: float in [0.091, 0.594]:
			Build.box(root, Vector3(0.073, 0.073, 0.047), Vector3(x, y, 0.381), brass)
	Build.box(root, Vector3(0.24, 0.243, 0.079), Vector3(0, 0.461, 0.375), brass)
	Build.box(root, Vector3(0.068, 0.12, 0.032), Vector3(0, 0.46, 0.419), paint(IRON))
	return root


## 下雨後把斗篷掛在壁鉤上，手杖扣在木環裡，靠近門口換裝。
static func coat_rack(dye: Color) -> Node3D:
	var root := Node3D.new()
	var pine := _wood()
	var brass := Mats.metal(HONEY)
	Build.box(root, Vector3(1.56, 0.166, 0.21), Vector3(0, 1.89, -0.143), pine)
	Build.box(root, Vector3(1.59, 0.093, 0.47), Vector3(0, 2.11, -0.062), pine)
	# 帽子及摺好的圍巾放在壁掛層架，濕披風在下方單獨晾乾。
	var hat := Vector3(-0.308, 2.157, -0.031)
	Build.box(root, Vector3(0.64, 0.057, 0.48), hat + Vector3.UP * 0.028, paint(HONEY))
	Build.box(root, Vector3(0.43, 0.229, 0.36), hat + Vector3.UP * 0.166, paint(HONEY))
	Build.box(root, Vector3(0.445, 0.066, 0.37), hat + Vector3.UP * 0.099, paint(dye))
	for i in 3:
		Build.box(root, Vector3(0.42, 0.081, 0.35), Vector3(0.39, 2.196 + 0.081 * i, -0.038),
			paint(LINEN if i % 2 else dye), Vector3(0, i * 5, 0))
	for x: float in [-0.622, -0.175, 0.27, 0.654]:
		Build.box(root, Vector3(0.071, 0.088, 0.163), Vector3(x, 1.88, -0.016), brass)
		Build.box(root, Vector3(0.081, 0.125, 0.072), Vector3(x, 1.927, 0.051), brass)
	for i in range(-1, 2):
		var fabric := cloth(dye.darkened(0.14 if i else 0.0), 0.014)
		Build.box(root, Vector3(0.255, 1.127, 0.094), Vector3(-0.175 + i * 0.156, 1.224, i * 0.061),
			fabric, Vector3(0, 0, i * 11))
	Build.box(root, Vector3(0.36, 0.238, 0.179), Vector3(-0.175, 1.759, 0.03), cloth(dye, 0.014))
	Build.box(root, Vector3(0.115, 0.115, 0.069), Vector3(-0.175, 1.69, 0.136), brass, Vector3(0, 0, 45))
	for side: int in [-1, 1]:
		var x := side * 0.639
		Build.box(root, Vector3(0.072, 1.663, 0.073), Vector3(x, 0.855, 0.041), pine)
		Build.box(root, Vector3(0.22, 0.092, 0.109), Vector3(x, 1.68, 0.041), paint(WOOD_DARK))
		Build.box(root, Vector3(0.19, 0.106, 0.33), Vector3(x, 0.927, -0.057), brass)
		Build.box(root, Vector3(0.084, 0.123, 0.086), Vector3(x, 0.062, 0.041), brass)
		Build.box(root, Vector3(0.074, 2.109, 0.11), Vector3(x, 1.047, -0.188), _wood(WALNUT))
	Build.box(root, Vector3(1.57, 0.091, 0.386), Vector3(0, 0.045, -0.037), _wood(WALNUT))
	Build.collider(root, Vector3(1.57, 1.91, 0.42), Vector3(0, 0.955, -0.031))
	return root


## 盥洗架上方的小木架由兩隻斜撐固定，乾燥的肥皂包與浴油離開濺水處。
static func bath_shelf(dye: Color) -> Node3D:
	var root := Node3D.new()
	Build.box(root, Vector3(1.46, 0.081, 0.43), Vector3.ZERO, _wood())
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.077, 0.42, 0.077), Vector3(0.59 * side, -0.162, -0.041), _wood(WALNUT), Vector3(44, 0, 0))
	for i in 2:
		var p := Vector3(0.113 + 0.064 * i, 0.093 + 0.102 * i, 0)
		Build.box(root, Vector3(0.31, 0.102, 0.241), p, paint(LINEN if i else HONEY))
		Build.box(root, Vector3(0.067, 0.104, 0.25), p, paint(dye))
	var jade := paint(Color("#549789"))
	Build.box(root, Vector3(0.18, 0.251, 0.185), Vector3(0.534, 0.166, -0.013), jade)
	Build.box(root, Vector3(0.117, 0.108, 0.12), Vector3(0.534, 0.337, -0.013), jade)
	Build.box(root, Vector3(0.137, 0.052, 0.136), Vector3(0.534, 0.407, -0.013), paint(HONEY))
	Build.box(root, Vector3(0.188, 0.078, 0.197), Vector3(0.534, 0.166, -0.013), paint(LINEN))
	var lamp := seed_lantern(0.59)
	lamp.position = Vector3(-0.394, 0.335, 0)
	root.add_child(lamp)
	Build.box(root, Vector3(0.317, 0.105, 0.351), Vector3(-0.394, 0.092, 0), Mats.metal(HONEY))
	return root


## 客人換靴時坐的矮凳。薄毯搭在其中一側，另一側留下坐席。
static func rest_bench(dye: Color, length: float) -> Node3D:
	var root := bench(length)
	var x := length * 0.25
	var fabric := paint(dye)
	Build.box(root, Vector3(0.52, 0.061, 0.41), Vector3(x, 0.483, 0.039), fabric)
	Build.box(root, Vector3(0.52, 0.279, 0.045), Vector3(x, 0.364, 0.236), fabric)
	Build.box(root, Vector3(0.52, 0.421, 0.041), Vector3(x, 0.675, -0.14), fabric)
	Build.box(root, Vector3(0.52, 0.046, 0.14), Vector3(x, 0.89, -0.191), fabric)
	Build.box(root, Vector3(0.52, 0.222, 0.041), Vector3(x, 0.773, -0.248), fabric)
	for y: float in [0.286, 0.739, 0.819]:
		Build.box(root, Vector3(0.526, 0.042, 0.051), Vector3(x, y, 0.239 if y < 0.4 else -0.135), paint(HONEY))
	for i in range(-3, 4):
		Build.box(root, Vector3(0.033, 0.07, 0.035), Vector3(x + i * 0.075, 0.201, 0.236), paint(CREAM))
	return root


## 三層木雕沿畫框向前錯開。西房一葉帆，中房遠峰，東房金色晨光。
static func landscape(dye: Color, reverse := false) -> Node3D:
	var root := Node3D.new()
	var wood := _wood(WALNUT)
	var sign_x := -1 if reverse else 1
	Build.box(root, Vector3(1.61, 1.061, 0.107), Vector3.ZERO, wood)
	Build.box(root, Vector3(1.48, 0.93, 0.035), Vector3(0, 0, 0.061), paint(HONEY))
	var sky := Color("#b87c5e") if reverse or dye == AMBER else Color("#648499")
	Build.box(root, Vector3(1.418, 0.855, 0.026), Vector3(0, 0, 0.083), paint(sky))
	Build.box(root, Vector3(0.19, 0.191, 0.023), Vector3(-0.413 * sign_x, 0.219, 0.103), paint(LINEN), Vector3(0, 0, 45))
	for i in 3:
		var h := 0.57 if i == 1 else 0.36
		var p := Vector3((i - 1) * 0.347 * sign_x, -0.224 + h * 0.5, 0.126 + i * 0.017)
		Build.prism(root, Vector3(0.697, h, 0.019), p, paint(INDIGO if i == 1 else TEAL))
		Build.prism(root, Vector3(0.212, h * 0.305, 0.02), p + Vector3(0, h * 0.349, 0.013), paint(LINEN))
	Build.box(root, Vector3(1.413, 0.241, 0.036), Vector3(0, -0.298, 0.174), paint(dye.darkened(0.43)))
	if dye == TEAL:
		Build.box(root, Vector3(0.43, 0.081, 0.047), Vector3(0.196, -0.214, 0.194), paint(WALNUT))
		Build.prism(root, Vector3(0.29, 0.355, 0.041), Vector3(0.196, -0.024, 0.202), paint(LINEN))
	for i in 4:
		Build.box(root, Vector3(0.19, 0.026, 0.027), Vector3(i * 0.33 - 0.51, -0.344 + i % 2 * 0.069, 0.196), paint(HONEY))
	return root
