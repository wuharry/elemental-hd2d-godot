extends TownPieces
## 店屋的剖面。從木楣往外接鄰屋的瓦頂，露出門口和較低的巷道。
## 前景只作視覺延伸，不在玩家活動區增加碰撞或可進入的假門。

const INFILL := {
	"tavern": ["log_wall", Color("#debc9c")],
	"bakery": ["brick", Color("#ffdec3")],
	"tailor": ["snow", Color("#ccacaa")],
	"apothecary": ["stone_wall", Color("#b3cfbc")],
	"dyeworks": ["planks", Color("#aab4c5")],
	"clocktower": ["brick", Color("#6c789c")],
}
const SLATE := Color("#253455")
const BLUE_STONE := Color("#687698")


static func wall(room: String, bays: int, windows: Array, cloth_tint: Color) -> Node3D:
	var guest := room in SceneDef.GUEST_ROOMS
	var spec: Array = INFILL["tavern" if guest else room]
	var tower := room == "clocktower"
	var beam := Mats.tri("stone_wall", BLUE_STONE) if tower else _wood(Color("#866449"))
	var sill := Mats.tri("stone_wall", Color("#a3a3b0")) if tower else _wood(Color("#b68455"))
	var trim := Mats.metal(Color("#b98647"))
	var infill := Mats.tri(spec[0], spec[1], 0.89, 1.12)
	var root := inn_wall(bays, windows, infill, beam)
	var span := float(bays) * 2
	# 外側短簷與簷下托木。頂部保持低矮，讓後方的煙囪和鄰屋露出來。
	Build.box(root, Vector3(span + 0.46, 0.31, 0.64), Vector3(0, 4.25, 0.01), beam)
	Build.box(root, Vector3(span + 0.53, 0.075, 0.7), Vector3(0, 4.19, 0.01), sill)
	Build.box(root, Vector3(span + 0.66, 0.24, 1.19), Vector3(0, 4.23, -0.45), Mats.tri("roof", SLATE), Vector3(-25, 0, 0))
	Build.box(root, Vector3(span + 0.68, 0.14, 0.18), Vector3(0, 4.53, 0.06), beam)
	for i in bays + 1:
		var x := i * 2.0 - bays
		Build.box(root, Vector3(0.31, 0.82, 0.49), Vector3(x, 0.43, 0), Mats.tri("stone_wall"))
		for y: float in [0.84, 2.44, 4.02]:
			Build.box(root, Vector3(0.28, 0.12, 0.49), Vector3(x, y, 0.02), trim)
		Build.box(root, Vector3(0.24, 0.33, 0.36), Vector3(x, 3.95, 0.15), beam)
		if i == bays:
			continue
		x += 1.0
		if not i in windows:
			if not tower:
				Build.box(root, Vector3(1.86, 0.55, 0.12), Vector3(x, 1.08, 0.112), beam)
				Build.box(root, Vector3(1.88, 0.072, 0.12), Vector3(x, 1.37, 0.146), sill)
			continue
		for y: float in [1.62, 3.32]:
			Build.box(root, Vector3(1.86, 0.09, 0.46), Vector3(x, y - 0.47, 0.089), sill)
			for side: int in [-1, 1]:
				Build.box(root, Vector3(0.11, 0.19, 0.17), Vector3(x + side * 0.65, y - 0.58, 0.18), beam, Vector3(32, 0, 0))
				# 星象室的望遠鏡透過完整窗格觀測，鏡軸前方不能另加直櫺。
				if not tower:
					Build.box(root, Vector3(0.044, 0.76, 0.05), Vector3(x + side * 0.41, y, 0.045), beam)
			if tower:
				continue
			if guest:
				_drapes(root, x, y, cloth_tint)
			# 布店用掛簾。烤爐旁不用布，留出完整窗洞通風。
			if room in ["tailor", "dyeworks"] and y > 3:
				Build.box(root, Vector3(1.96, 0.058, 0.055), Vector3(x, y + 0.52, 0.22), trim)
				for side: int in [-1, 1]:
					var tx := x + side * 0.72
					Build.box(root, Vector3(0.069, 0.09, 0.18), Vector3(tx, y + 0.52, 0.158), trim)
					Build.box(root, Vector3(0.29, 0.93, 0.064), Vector3(tx, y + 0.06, 0.22), cloth(cloth_tint, 0.012))
					Build.box(root, Vector3(0.3, 0.055, 0.084), Vector3(tx, y - 0.17, 0.22), paint(SANDSTONE))
	return root


## 雙側布簾在窗腰收束，留出可投光的中央窗格。
static func _drapes(root: Node3D, x: float, y: float, tint: Color) -> void:
	var pair := AmbientLife.tag(Node3D.new(), "wind")
	root.add_child(pair)
	pair.position = Vector3(x, y, 0.25)
	var brass := Mats.metal(Color("#d6a158"))
	Build.box(pair, Vector3(1.98, 0.049, 0.057), Vector3(0, 0.52, 0), brass)
	for side: int in [-1, 1]:
		Build.box(pair, Vector3(0.078, 0.09, 0.18), Vector3(side * 0.92, 0.52, -0.069), brass)
		for i in 3:
			var fold := cloth(tint.darkened(0.16 if i == 1 else 0.0), 0.014)
			var edge := Vector3(side * (0.7 + i * 0.083), -0.14, -0.04 if i == 1 else 0.0)
			Build.box(pair, Vector3(0.118, 0.68, 0.058), edge + Vector3(-0.04 * side, 0.33, 0),
				fold, Vector3(0, 0, side * 8))
			Build.box(pair, Vector3(0.113, 0.31, 0.06), edge + Vector3(-0.035 * side, -0.14, 0),
				fold, Vector3(0, 0, -side * 12))
		Build.box(pair, Vector3(0.31, 0.061, 0.084), Vector3(side * 0.772, -0.13, 0), brass)
		Build.box(pair, Vector3(0.044, 0.13, 0.044), Vector3(side * 0.68, -0.2, 0.045), paint(SANDSTONE))


static func pennant(tint: Color) -> Node3D:
	var root := hanging_banner(tint, 1.22, 0.59)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.074, 0.11, 0.28), Vector3(side * 0.31, 0, -0.042), Mats.metal(Color("#ba8043")))
	return root


static func surroundings(room: String, half: Vector2) -> Node3D:
	var root := Node3D.new()
	var tower := room == "clocktower"
	var dyer := room == "dyeworks"
	var stone := Mats.tri("stone_wall", BLUE_STONE)
	var coping := Mats.tri("flagstone", Color("#9da1ab"))
	var wood := _wood(Color("#604b43"))
	var brass := Mats.metal(Color("#c29556"))
	var h := -1.12
	# 底面在渠道底下，兩側砌到石階高度。中央不封住水車葉片與水底。
	Build.box(root, Vector3(88, 0.25, 88), Vector3(0, -11.05, 0), Mats.tri("cobble", Color("#23243b")))
	Build.box(root, Vector3(half.x * 2, 8.5, half.y * 2), Vector3(0, -6.64, 0), stone)
	for east: bool in [false, true]:
		var side := Node3D.new()
		var span := half.y if east else half.x
		side.position = Vector3(half.x, 0, 0) if east else Vector3(0, 0, half.y)
		side.rotation_degrees.y = 90.0 if east else 0.0
		root.add_child(side)
		Build.box(side, Vector3(2 * span + 0.39, 3.2, 0.28), Vector3(0, -1.81, 0.03), stone)
		for signum: int in [-1, 1]:
			var gap := 0.0 if east else 1.12
			var x := (span + gap) * 0.5 * signum
			Build.box(side, Vector3(span - gap, 0.17, 0.13), Vector3(x, 0.39, 0.172), wood if not tower else coping)
			for i in 3:
				var xx := (span - 0.04 - i * (span - gap) * 0.336) * signum
				Build.box(side, Vector3(0.22, 1.65, 0.36), Vector3(xx, -0.21, 0.16), stone if tower else wood)
				Build.box(side, Vector3(0.28, 0.12, 0.49), Vector3(xx, 0.61, 0.1), brass)
				Build.box(side, Vector3(0.22, 0.065, 0.32), Vector3(xx, 0.71, 0.1), coping)
	if room in SceneDef.GUEST_ROOMS:
		_upper_street(root, half, room)
		return root
	if tower:
		_belfry(root)
	else:
		_street(root, dyer, h)
		if room == "tavern":
			# 走上迴廊時鏡頭升高，越過第一排屋頂還看得見後巷樹梢。
			_skyline(root, Vector3(1.5, h, -18.7))
			_neighbour(root, Vector3(15.8, h, -14.9), 90)
			_neighbour(root, Vector3(-15.8, h, -14.9), 90)
	# 門柱旁沿石階收邊，出口維持與街面同一對燈和菱格踏墊。
	for i in 6:
		var top := -0.183 * i
		var step := Vector3(0, top - 0.13, half.y + 0.15 + i * 0.36)
		var depth := top - h
		Build.box(root, Vector3(2.42, depth, 0.36), Vector3(0, top - depth * 0.5, step.z), coping)
		for s: int in [-1, 1]:
			Build.box(root, Vector3(0.26, 0.54, 0.37), step + Vector3(s * 1.21, 0.12, 0), stone)
	return root


## 客房南門外延續木迴廊。越過欄杆才是樓下的石巷，從窗戶看出只見屋脊。
static func _upper_street(root: Node3D, half: Vector2, room: String) -> void:
	var dark := _wood(Color("#6a4540"))
	var wood := _wood(Color("#bd895e"))
	var brass := paint(Color("#dbac66"))
	var slate := Mats.tri("roof", Color("#384664"))
	var z := half.y + 1.38
	Build.box(root, Vector3(15.2, 0.19, 1.52), Vector3(0, -0.1, half.y + 0.72), wood)
	Build.box(root, Vector3(15.2, 0.19, 0.17), Vector3(0, -0.12, z), dark)
	for height: float in [0.1, 0.58]:
		Build.box(root, Vector3(15.2, 0.085, 0.12), Vector3(0, height, z), dark)
	for i in range(-20, 21):
		var major := i % 4 == 0
		var p := Vector3(i * 0.37, 0.3, z)
		var width := 0.138 if major else 0.07
		Build.box(root, Vector3(width, 0.73 if major else 0.52, width), p, wood)
		if major:
			Build.box(root, Vector3(0.18, 0.095, 0.18), p + Vector3.UP * 0.41, brass)
	# 東西兩側露出女兒牆下的斜簷與雨槽。
	for s: int in [-1, 1]:
		var x := s * (half.x + 0.87)
		Build.box(root, Vector3(2, 0.24, 8.86), Vector3(x, -0.48, -0.27), slate, Vector3(0, 0, -s * 24))
		Build.box(root, Vector3(0.27, 0.21, 8.9), Vector3(x + s * 0.88, -0.9, -0.27), dark)
		Build.box(root, Vector3(0.06, 0.14, 8.9), Vector3(x + s * 1.0, -0.76, -0.27), Mats.metal(IRON))
		# 下方支柱與托架落到石巷，花盆扣在欄杆外側，不占用走廊。
		for i in [2, 4, 5]:
			var post := Vector3(1.48 * i * s, 0, z)
			Build.box(root, Vector3(0.24, 3.6, 0.24), post + Vector3(0, -1.93, 0), dark)
			Build.box(root, Vector3(0.48, 0.65, 0.48), post + Vector3(0, -3.35, 0), Mats.tri("stone_wall"))
			Build.box(root, Vector3(0.19, 1.46, 0.19), post + Vector3(-0.54 * s, -0.76, 0), dark, Vector3(0, 0, s * 45))
		for i in [1, 3]:
			var box := planter(1.34, 350 + i + s * 8)
			box.position = Vector3((i + 0.5) * s * 1.48, 0.17, z + 0.26)
			root.add_child(box)
			for offset: float in [-0.46, 0.46]:
				Build.box(box, Vector3(0.07, 0.062, 0.54), Vector3(offset, -0.021, -0.08), dark)
		for y: float in [0.12, 0.58]:
			Build.box(root, Vector3(0.13, 0.1, 1.42), Vector3(s * 7.4, y, z - 0.72), dark)
		Build.box(root, Vector3(0.17, 0.84, 0.17), Vector3(s * 7.4, 0.35, z - 1.39), wood)
	var shift := (SceneDef.GUEST_ROOMS.find(room) - 1) * 2.5
	Build.box(root, Vector3(46, 0.32, 46), Vector3(0, -3.84, 0), Mats.tri("cobble", Color("#444b61")))
	for s: int in [-1, 1]:
		_neighbour(root, Vector3(11.7 * s, -3.72, -3 + shift * 0.5), -90 * s)
		_neighbour(root, Vector3(5.56 * s + shift, -3.68, -11.42 + s * 0.73), 0)
		_neighbour(root, Vector3(5.63 * s + shift, -4.52, 12.95), 180)
		_neighbour(root, Vector3(14.8 * s, -3.2, -14.1), 90)
		var crown := TreeBuilder.broadleaf(53 + s, 1.17, Color("#7a99a4"))
		root.add_child(crown)
		crown.position = Vector3(8.5 * s, -3.66, 4.35)
		_hedgerow(root, Vector3(7.7 * s, -3.66, 1.6), 7, 1.46, true)
		_hedgerow(root, Vector3(4.72 * s, -3.66, -6.4), 6, 1.54)
	_skyline(root, Vector3(shift, -3.66, -17.5))


static func _skyline(root: Node3D, center: Vector3) -> void:
	for i in range(-5, 5):
		var tree := TreeBuilder.broadleaf(271 + i, 1.45 + 0.23 * sin(i * 8.1), Color("#657695"))
		root.add_child(tree)
		tree.position = center + Vector3(i * 3.87, 0, sin(i))


## 巷道與室內相差六階。深色瓦簷和近處的葉片留在焦外，街景不越過牆頂。
static func _street(root: Node3D, dyer: bool, h: float) -> void:
	var cobble := Mats.tri("cobble", Color("#3d415e"), 0.7)
	var ledge := Mats.tri("stone_wall", Color("#8890a0"))
	var tile := Mats.tri("roof", SLATE)
	var rail := _wood(Color("#615056"))
	var alley := Rect2(-22, -24, 44, 44)
	var holes := [Rect2(-7, -5, 14, 10)]
	if dyer:
		holes.append(Rect2(-6, 5, 2, 1.85))
	for piece: Rect2 in Build.subtract_rects(alley, holes):
		var mid := piece.get_center()
		Build.box(root, Vector3(piece.size.x, 0.34, piece.size.y), Vector3(mid.x, h - 0.17, mid.y), cobble)
	# 檐下窄花台和水巷的出水暗渠。
	for s: int in [-1, 1]:
		var x := s * 4.45
		if dyer and s < 0:
			Build.box(root, Vector3(2.0, 0.16, 1.85), Vector3(-5, h - 0.63, 5.925), ledge)
			for j: int in [-1, 1]:
				Build.box(root, Vector3(0.29, 0.84, 1.85), Vector3(-5 + j, h - 0.11, 5.925), ledge)
			for i in 8:
				Build.box(root, Vector3(2.33, 0.13, 0.14), Vector3(-5, h + 0.32, 5.34 + 0.2 * i), rail)
		else:
			Build.box(root, Vector3(5.5, 0.39, 0.83), Vector3(x, h + 0.18, 5.55), ledge)
			_hedgerow(root, Vector3(x, h + 0.37, 5.53), 10, 0.61)
		for i in 6:
			Build.box(root, Vector3(0.94, 0.08, 0.23), Vector3(s * (1.76 + i), h + 0.04, 7.27), ledge)
		_neighbour(root, Vector3(s * 13.5, h, -2.9), -s * 90.0)
		_neighbour(root, Vector3(s * 5.75, h, -13.3 - 0.84 * s), 0)
		# 臨街花圃的瓦牆，後沿高於前沿，雨水往街巷流。
		Build.box(root, Vector3(5.5, 1.02, 0.58), Vector3(s * 6.34, h + 0.51, 9.39), ledge)
		Build.box(root, Vector3(5.7, 0.23, 1.1), Vector3(s * 6.34, h + 1.02, 9.39), tile, Vector3(-19, 0, 0))
		_hedgerow(root, Vector3(s * 5.88, h, 8.36), 7, 1.22)
		_hedgerow(root, Vector3(s * 5.3, h, -7.23), 9, 1.12)
		_hedgerow(root, Vector3(s * 8.0, h, -1.4), 12, 0.92, true)
		_hedgerow(root, Vector3(s * 12.35, h, -9.8), 6, 2.32)


static func _neighbour(root: Node3D, p: Vector3, yaw: float) -> void:
	var house := Node3D.new()
	root.add_child(house)
	house.position = p
	house.rotation_degrees.y = yaw
	var trim := _wood(Color("#615059"))
	var roof := Mats.tri("roof", SLATE if p.x < 0.0 else Color("#412e41"))
	Build.box(house, Vector3(10.5, 4.2, 5), Vector3(0, 2.1, 0), Mats.tri("brick", Color("#786974")))
	for x: float in [-4, -2, 0, 2, 4]:
		Build.box(house, Vector3(0.22, 4.25, 0.23), Vector3(x, 2.12, 2.5), trim)
		if x < 4 and not (x == 0 and p.x > 0):
			Build.quad(house, Vector2(0.75, 0.75), Vector3(x + 1, 3.11, 2.52), Mats.window(2 if x == -2 else 1))
			Build.box(house, Vector3(1.2, 0.15, 0.32), Vector3(x + 1, 2.64, 2.56), trim)
	Build.box(house, Vector3(10.5, 0.19, 0.31), Vector3(0, 2.06, 2.52), trim)
	Build.prism(house, Vector3(5, 1.5, 10.5), Vector3(0, 4.94, 0), trim, Vector3(0, 90, 0))
	var chimney := Vector3(2.3 if p.x < 0 else -1.2, 5.1, 1.63)
	Build.box(house, Vector3(0.72, 2.37, 0.69), chimney, Mats.tri("brick", Color("#755258")))
	Build.box(house, Vector3(0.84, 0.16, 0.82), chimney + Vector3.UP * 1.19, trim)
	Build.box(house, Vector3(0.45, 0.03, 0.44), chimney + Vector3.UP * 1.28, paint(IRON))
	for s: int in [-1, 1]:
		Build.box(house, Vector3(11, 0.26, 3.47), Vector3(0, 4.89, s * 1.47), roof, Vector3(30 * s, 0, 0))


static func _hedgerow(root: Node3D, p: Vector3, count: int, size: float, along_z := false) -> void:
	var rng := _rng(count, int(100 * p.x))
	for i in count:
		var offset := (i - (count - 1) * 0.5) * size * 0.84
		var center := p + (Vector3.BACK if along_z else Vector3.RIGHT) * offset
		var height := size * rng.randf_range(0.62, 1.34)
		for j in 2:
			var w := size * (1.0 - j * 0.32)
			var at := center + Vector3(0.08 * j, height * (0.43 + 0.38 * j), 0.03)
			var leaves := Mats.foliage(Color("#546a85") if j else Color("#465375"), 0.022)
			Build.box(root, Vector3(w, height * (0.9 - j * 0.43), w), at, leaves)
		if size < 1.0 and i % 3 != 0:
			for k in 3:
				var pos := Vector3(rng.randf_range(-0.16, 0.16), height * 1.046, rng.randf_range(-0.15, 0.15))
				Build.box(root, Vector3(0.083, 0.09, 0.096), center + pos, cloth(BLOOMS[(i + k) % 5], 0.018))


## 星象室在鐘塔上層。剖面外圈可見扶壁、向下延伸的井壁，以及通往塔梯的石廊。
static func _belfry(root: Node3D) -> void:
	var brick := Mats.tri("brick", Color("#596588"))
	var rim := Mats.tri("stone_wall", BLUE_STONE)
	var floor_mat := Mats.tri("flagstone", Color("#797da2"))
	Build.box(root, Vector3(3.14, 0.38, 7), Vector3(0, -1.3, 10.42), floor_mat)
	for s: int in [-1, 1]:
		_neighbour(root, Vector3(s * 14.5, -10.92, -5.25), -s * 90.0)
		_neighbour(root, Vector3(s * 14.5, -10.92, -16.34), -s * 90.0)
		_neighbour(root, Vector3(s * 5.7, -10.92, -19), 0)
		Build.box(root, Vector3(0.79, 8.7, 18.2), Vector3(s * 9.4, -5.24, -0.52), brick)
		Build.box(root, Vector3(1.01, 0.21, 18.2), Vector3(s * 9.4, -0.88, -0.52), rim)
		Build.box(root, Vector3(0.37, 0.75, 7), Vector3(s * 1.55, -0.91, 10.42), rim)
		Build.box(root, Vector3(0.46, 9.85, 8.77), Vector3(s * 1.31, -6.04, 9.49), brick)
		for i in 6:
			var z := -9 + 3.4 * i
			var center := Vector3(s * 9.4, -1.5, z)
			Build.box(root, Vector3(1.38, 3.7, 1.27), center, brick)
			Build.box(root, Vector3(1.7, 0.26, 1.55), center + Vector3.UP * 1.89, rim)
			Build.box(root, Vector3(1.29, 0.16, 1.14), center + Vector3.UP * 2.1, floor_mat)
		for i in 4:
			var x := (1.68 + 2.7 * i) * s
			Build.box(root, Vector3(2.69, 14.5, 1), Vector3(x, -3.75, -11), brick)
			Build.box(root, Vector3(0.64, 7.45, 1.5), Vector3(x, 0, -10.8), rim)
			Build.box(root, Vector3(1.07, 0.39, 1.8), Vector3(x, 3.8, -10.8), rim)
