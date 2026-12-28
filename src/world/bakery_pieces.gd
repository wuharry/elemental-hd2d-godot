extends TownPieces
## 窯口的麵糰和貨架上的成品沿用同一種麥穗割紋。靜態店裝由場景合批。

const Station := preload("res://src/world/shop_station.gd")
const LINEN := Color("#ffe8bd")
const CHECK := Color("#b44338")
const HONEY := Color("#eea645")
const JAM := Color("#992c43")
const GLAZE := Color("#3f8278")


static func _loaf(root: Node3D, pos: Vector3, baked: bool) -> void:
	var crust := paint(Color("#e28536") if baked else LINEN)
	Build.box(root, Vector3(0.59, 0.115, 0.36), pos + Vector3.UP * 0.058, crust)
	if baked:
		Build.box(root, Vector3(0.53, 0.15, 0.32), pos + Vector3.UP * 0.185, crust)
		Build.box(root, Vector3(0.44, 0.055, 0.24), pos + Vector3.UP * 0.28, paint(Color("#b95019")))
		for i in range(-1, 2):
			Build.box(root, Vector3(0.061, 0.045, 0.21), pos + Vector3(i * 0.134, 0.306, 0),
				paint(Color("#ffdb78")), Vector3(0, 21, 0))


static func _batch_of_bread(baked: bool) -> Node3D:
	var root := Node3D.new()
	var tray := Node3D.new()
	tray.name = "Tray"
	root.add_child(tray)
	Build.box(tray, Vector3(2.17, 0.07, 0.65), Vector3(0, 0.964, 0.9), Mats.metal(IRON))
	Build.box(tray, Vector3(2.17, 0.09, 0.06), Vector3(0, 0.979, 1.22), Mats.metal(GOLD))
	Build.box(tray, Vector3(0.64, 0.08, 0.14), Vector3(0, 0.96, 1.3), _wood(WOOD_DARK))
	for i in range(-1, 2):
		_loaf(tray, Vector3(i * 0.69, 0.999, 0.899), baked)
	if baked:
		var heat: Dictionary = TimeOfDay.PRESETS.hearth
		Build.warm_light(root, Vector3(0, 1.45, 0.68), heat.energy, heat.range)
		Build.box(root, Vector3(1.72, 0.09, 0.56), Vector3(0, 1.04, 0.18), Mats.altar_energy(Color("#ff6822"), 1.6))
		for x: float in [-0.51, 0.51]:
			root.add_child(AmbientLife.fire(Vector3(x, 1.08, 0.19)))
			var steam := AmbientLife.smoke(Vector3(x, 1.27, 1.02))
			steam.amount = 4
			steam.lifetime = 1.42
			steam.process_material.scale_min = 0.14
			steam.process_material.scale_max = 0.31
			tray.add_child(steam)
		var plume := AmbientLife.smoke(Vector3(0, 4.79, -0.43))
		plume.amount = 6
		plume.lifetime = 2.67
		plume.preprocess = 0
		plume.process_material.scale_min = 0.28
		plume.process_material.scale_max = 0.52
		root.add_child(plume)
	else:
		tray.position.z = -0.09
	return root


## 鐵盤隨生熟兩種外觀切換。熱盤由爐膛送出，澆水後縮回石檯。
static func _slide(mode: String, baked: Node3D, dough: Node3D) -> void:
	var hot := mode == "baked"
	var tray := baked if hot else dough
	var previous: Tween = tray.get_meta("slide") if tray.has_meta("slide") else null
	if previous and previous.is_valid():
		previous.kill()
	tray.position.z = -0.42 if hot else 0.12
	var slide := tray.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	slide.tween_property(tray, "position:z", 0.12 if hot else -0.09, 0.56)
	tray.set_meta("slide", slide)


static func oven() -> Node3D:
	var root := Node3D.new()
	var brick := Mats.tri("brick", Color("#ff8663"))
	var ash := Mats.tri("stone_wall", Color("#503847"))
	var stone := Mats.tri("roof", Color("#f4c18a"))
	var brass := Mats.metal(GOLD)
	Build.box(root, Vector3(3.63, 0.22, 1.99), Vector3(0, 0.11, 0), stone)
	Build.box(root, Vector3(3.34, 1.91, 0.32), Vector3(0, 1.15, -0.75), ash)
	for side: int in [-1, 1]:
		var x := side * 1.38
		Build.box(root, Vector3(0.57, 1.68, 1.65), Vector3(x, 1.04, 0.1), brick)
		Build.box(root, Vector3(0.65, 0.14, 1.81), Vector3(x, 1.76, 0.11), stone)
		Build.box(root, Vector3(0.66, 0.29, 1.75), Vector3(side * 1.23, 1.94, 0.1), brick)
		for i in 3:
			Build.box(root, Vector3(0.36, 0.39, 0.25), Vector3(side * (0.34 + i * 0.34), 2.2 - i * i * 0.09, 0.98),
				stone, Vector3(0, 0, -side * (10 + i * 14)))
		Build.box(root, Vector3(0.32, 0.63, 0.11), Vector3(x, 1.31, 0.95), Mats.metal(IRON))
		for y: float in [1.08, 1.55]:
			Build.box(root, Vector3(0.09, 0.09, 0.08), Vector3(x, y, 1.04), brass, Vector3(0, 0, 45))
	# 下層柴龕、上層焦黑烤盤，前緣伸出窯外讓麵糰的高度變化可見。
	for row in 2:
		for i in 6 - row:
			var p := Vector3((i - 2.5 + row * 0.5) * 0.33, 0.35 + row * 0.26, 0.28)
			Build.box(root, Vector3(0.28, 0.25, 0.93), p, Mats.tri("bark"))
			Build.box(root, Vector3(0.2, 0.16, 0.04), p + Vector3(0, 0, 0.46), paint(Color("#c6935d")))
	Build.box(root, Vector3(3.59, 0.16, 2.11), Vector3(0, 0.85, 0.15), stone)
	Build.box(root, Vector3(2.26, 0.048, 1.01), Vector3(0, 0.955, -0.13), Mats.metal(IRON))
	Build.box(root, Vector3(3.13, 0.32, 1.89), Vector3(0, 2.22, 0.04), brick)
	Build.box(root, Vector3(0.43, 0.56, 0.32), Vector3(0, 2.2, 1.045), stone)
	Build.box(root, Vector3(0.21, 0.21, 0.06), Vector3(0, 2.19, 1.22), brass, Vector3(0, 0, 45))
	for i in 4:
		Build.box(root, Vector3(2.91 - i * 0.48, 0.22, 1.72 - i * 0.23),
			Vector3(0, 2.48 + 0.22 * i, -0.05 - 0.095 * i), brick)
	# 剖面屋頂上留煙道。煙帽以四根角鐵架高，煙從兩側排出。
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.18, 1.02, 0.86), Vector3(side * 0.405, 3.72, -0.43), brick)
		Build.box(root, Vector3(0.64, 1.02, 0.18), Vector3(0, 3.72, -0.43 + side * 0.34), brick)
		Build.box(root, Vector3(0.28, 0.15, 1.08), Vector3(side * 0.455, 4.23, -0.43), stone)
		Build.box(root, Vector3(0.64, 0.15, 0.28), Vector3(0, 4.23, -0.43 + side * 0.4), stone)
		for end: int in [-1, 1]:
			Build.box(root, Vector3(0.079, 0.36, 0.079), Vector3(side * 0.446, 4.47, -0.43 + end * 0.36),
				Mats.metal(IRON))
	Build.prism(root, Vector3(1.34, 0.29, 1.18), Vector3(0, 4.76, -0.43), Mats.tri("roof", Color("#915038")))
	Build.box(root, Vector3(1.03, 0.53, 0.13), Vector3(0, 3.59, 0.04), paint(GLAZE))
	_wheat_crest(root, Vector3(0, 3.57, 0.14))
	for i in 3:
		var z := 0.85 - i * 0.21
		Build.box(root, Vector3(2.97 - i * 0.44, 0.063, 0.11), Vector3(0, 2.56 + i * 0.22, z), brass)
	var body := Build.collider(root, Vector3(3.45, 2.38, 2.12), Vector3(0, 1.19, 0.08))
	var station := Station.attach(root, body, "oven", Vector3(0, 1.06, 0.93), 1.22,
		{Elements.Type.FIRE: "baked", Elements.Type.WATER: "dough"}, "dough")
	var dough := _batch_of_bread(false)
	var baked := _batch_of_bread(true)
	station.add_variant("dough", dough)
	station.add_variant("baked", baked)
	station.changed.connect(_slide.bind(baked.get_node("Tray"), dough.get_node("Tray")))
	return root


## 麥束紮成一捆展示。庫存袋用厚棉布封口，與案上使用的麵粉分開。
static func flour_sack(wheat: bool) -> Node3D:
	var root := Node3D.new()
	var sack := paint(Color("#d4a565"))
	Build.box(root, Vector3(0.65, 0.49, 0.58), Vector3(0, 0.245, 0), sack)
	Build.box(root, Vector3(0.56, 0.17, 0.48), Vector3(0, 0.55, 0), sack)
	Build.box(root, Vector3(0.59, 0.06, 0.51), Vector3(0, 0.57, 0), paint(CHECK))
	Build.box(root, Vector3(0.68, 0.13, 0.61), Vector3(0, 0.68, 0), sack)
	Build.box(root, Vector3(0.52, 0.12, 0.45), Vector3(0, 0.72, 0), paint(LINEN))
	if not wheat:
		Build.box(root, Vector3(0.59, 0.07, 0.54), Vector3(0, 0.77, 0), paint(CHECK))
		Build.box(root, Vector3(0.15, 0.028, 0.53), Vector3(0, 0.806, 0), paint(LINEN))
	Build.collider(root, Vector3(0.65, 0.81, 0.61), Vector3(0, 0.405, 0))
	if wheat:
		for i in range(-3, 4):
			var stalk := Node3D.new()
			stalk.position = Vector3(i * 0.047, 0.74, (i % 3) * 0.08)
			stalk.rotation_degrees = Vector3(i * 4, 0, -i * 6)
			root.add_child(stalk)
			var h := 0.71 + 0.09 * (i % 3)
			Build.box(stalk, Vector3(0.044, h, 0.045), Vector3.UP * h * 0.5, paint(Color("#c78229")))
			for j in 4:
				Build.box(stalk, Vector3(0.083, 0.16, 0.075), Vector3(0, h - j * 0.092, 0),
					paint(GOLD if j % 2 else Color("#ffdf79")), Vector3(0, 0, 30 if j % 2 else -30))
	return root


## 柴架旁是加蓋的水甕和長柄勺，與入口的存糧分區。
static func crock() -> Node3D:
	var root := Node3D.new()
	var glaze := paint(GLAZE)
	Build.collider(root, Vector3(0.65, 0.81, 0.61), Vector3(0, 0.405, 0))
	Build.box(root, Vector3(0.47, 0.69, 0.47), Vector3.UP * 0.345, glaze)
	for i in 4:
		var rot := Vector3(0, i * 45, 0)
		Build.box(root, Vector3(0.62, 0.46, 0.26), Vector3.UP * 0.34, glaze, rot)
		Build.box(root, Vector3(0.64, 0.07, 0.27), Vector3.UP * 0.22, paint(LINEN), rot)
		Build.box(root, Vector3(0.61, 0.09, 0.26), Vector3.UP * 0.68, _wood(), rot)
	Build.box(root, Vector3(0.085, 0.067, 0.72), Vector3(0, 0.756, 0.03), _wood(WOOD_DARK))
	Build.box(root, Vector3(0.21, 0.1, 0.18), Vector3(0, 0.779, -0.18), Mats.metal(HONEY))
	return root


static func bread_case() -> Node3D:
	var root := Node3D.new()
	var oak := _wood()
	Build.box(root, Vector3(3.26, 2.46, 0.13), Vector3(0, 1.23, -0.38), _wood(WOOD_DARK))
	for x: float in [-1.61, 1.61]:
		Build.box(root, Vector3(0.14, 2.54, 0.86), Vector3(x, 1.27, 0), oak)
	for row in 4:
		var h := 0.31 + row * 0.71
		Build.box(root, Vector3(3.51, 0.11, 0.97), Vector3(0, h, 0), oak)
		if row != 3:
			for i in 4:
				if i == row:
					continue
				var p := Vector3((i - 1.5) * 0.75, h + 0.055, 0.14)
				if row == 1:
					_berry_tart(root, p)
				elif row == 0 and i % 2:
					_preserves(root, p, CHECK if i == 1 else GLAZE)
				else:
					_loaf(root, p, true)
			Build.box(root, Vector3(3.25, 0.08, 0.065), Vector3(0, h + 0.14, 0.4), paint(Color("#ce985d")))
	for side: int in [-1, 1]:
		_baguettes(root, Vector3(1.1 * side, 2.5, 0.03))
		var lamp := seed_lantern(0.64)
		lamp.position = Vector3(side * 1.61, 2.22, 0.79)
		root.add_child(lamp)
		Build.box(root, Vector3(0.09, 0.084, 0.49), Vector3(side * 1.61, 2.44, 0.61), Mats.metal(GOLD))
	Build.box(root, Vector3(1.27, 0.58, 0.14), Vector3(0, 2.8, 0.24), _wood(WOOD_DARK))
	_wheat_crest(root, Vector3(0, 2.8, 0.32))
	Build.collider(root, Vector3(3.44, 2.5, 0.91), Vector3(0, 1.25, 0))
	return root


## 工作檯分揉麵側與售貨側。紅白織布從檯面垂到正面。
static func counter(prep: bool) -> Node3D:
	var root := Node3D.new()
	Build.box(root, Vector3(3.26, 0.83, 0.98), Vector3(0, 0.415, 0), _wood())
	Build.box(root, Vector3(3.5, 0.11, 1.14), Vector3(0, 0.875, 0), _wood(Color("#d99154")))
	Build.collider(root, Vector3(3.4, 1.12, 1.08), Vector3(0, 0.56, 0))
	for i in range(-4, 5):
		var c := paint(CHECK if i % 2 else LINEN)
		Build.box(root, Vector3(0.155, 0.02, 1.16), Vector3(i * 0.155, 0.943, 0), c)
		Build.box(root, Vector3(0.155, 0.53, 0.03), Vector3(i * 0.155, 0.68, 0.58), c)
	if prep:
		_preserves(root, Vector3(1.44, 0.93, -0.26), JAM)
		_preserves(root, Vector3(1.21, 0.93, 0.16), GLAZE)
		# 檯的一端留給蛋盤和牛奶壺，另一端放餡料。
		Build.box(root, Vector3(0.53, 0.115, 0.38), Vector3(-1.32, 0.987, 0.21), _wood())
		for i in 6:
			var p := Vector3(-1.47 + i % 3 * 0.15, 1.084, 0.13 if i < 3 else 0.29)
			Build.box(root, Vector3(0.135, 0.143, 0.13), p, paint(LINEN))
			Build.box(root, Vector3(0.102, 0.059, 0.1), p + Vector3.UP * 0.091, paint(LINEN))
		Build.box(root, Vector3(0.25, 0.33, 0.27), Vector3(-1.31, 1.095, -0.23), paint(CREAM))
		Build.box(root, Vector3(0.18, 0.12, 0.18), Vector3(-1.31, 1.31, -0.23), paint(CREAM))
		Build.box(root, Vector3(0.202, 0.05, 0.2), Vector3(-1.31, 1.395, -0.23), paint(GLAZE))
		var rng := _rng(42, 16)
		for i in 24:
			var p := Vector3(rng.randf_range(-1.1, 1.03), 0.955, rng.randf_range(-0.41, 0.45))
			Build.box(root, Vector3(0.059, 0.016, 0.067), p, paint(CREAM))
		for i in range(-1, 2):
			_loaf(root, Vector3(i * 0.67, 0.95, 0.13), false)
		Build.box(root, Vector3(1.17, 0.061, 0.061), Vector3(0, 1.031, -0.24), _wood(WOOD_DARK))
		Build.box(root, Vector3(0.73, 0.16, 0.16), Vector3(0, 1.031, -0.24), _wood(Color("#e6b44c")))
	else:
		for side: int in [-1, 1]:
			Build.box(root, Vector3(0.5, 0.48, 0.06), Vector3(1.14 * side, 0.43, 0.51), _wood(WOOD_DARK))
			Build.box(root, Vector3(0.24, 0.24, 0.05), Vector3(1.14 * side, 0.43, 0.56), paint(HONEY), Vector3(0, 0, 45))
		for x: float in [-0.72, 0.72]:
			Build.box(root, Vector3(1.38, 0.17, 0.83), Vector3(x, 1.04, 0), _wood(Color("#e99548")))
			for z: float in [-0.4, 0.4]:
				Build.box(root, Vector3(1.42, 0.09, 0.07), Vector3(x, 1.15, z), paint(Color("#d9a34b")))
			for i in 4:
				var p := Vector3(x + (i % 2 - 0.5) * 0.65, 1.125, 0.19 if i < 2 else -0.19)
				if x > 0:
					_berry_tart(root, p)
				else:
					_loaf(root, p, true)
	return root


static func _wheat_crest(root: Node3D, p: Vector3) -> void:
	for i in range(-1, 2):
		var ear := Node3D.new()
		ear.position = p + Vector3(i * 0.24, -0.02, 0)
		ear.rotation_degrees.z = -i * 26
		root.add_child(ear)
		Build.box(ear, Vector3(0.044, 0.33, 0.045), Vector3(0, -0.06, 0), paint(HONEY))
		for j in 4:
			var side := 1 if j % 2 else -1
			Build.box(ear, Vector3(0.076, 0.15, 0.065), Vector3(side * 0.049, -0.04 + j * 0.07, 0.018),
				paint(GOLD if j % 2 else LINEN), Vector3(0, 0, -34 * side))


static func _berry_tart(root: Node3D, p: Vector3) -> void:
	Build.box(root, Vector3(0.48, 0.14, 0.34), p + Vector3.UP * 0.07, paint(HONEY))
	Build.box(root, Vector3(0.53, 0.08, 0.38), p + Vector3.UP * 0.16, paint(CREAM))
	Build.box(root, Vector3(0.45, 0.05, 0.31), p + Vector3.UP * 0.219, paint(JAM))
	for i in range(-1, 2):
		var berry := p + Vector3(i * 0.13, 0.28, 0.044 if i else -0.04)
		Build.box(root, Vector3.ONE * 0.112, berry, paint(Color("#f34540")), Vector3(0, i * 29, 0))
	Build.box(root, Vector3(0.16, 0.04, 0.09), p + Vector3(0.1, 0.34, -0.06), paint(GLAZE), Vector3(0, -16, 25))


static func _preserves(root: Node3D, p: Vector3, lid: Color) -> void:
	Build.box(root, Vector3(0.29, 0.32, 0.29), p + Vector3.UP * 0.16, paint(Color("#a94d24") if lid == GLAZE else JAM))
	Build.box(root, Vector3(0.24, 0.14, 0.3), p + Vector3.UP * 0.15, paint(LINEN))
	Build.box(root, Vector3(0.34, 0.06, 0.34), p + Vector3.UP * 0.32, paint(lid), Vector3(0, 25, 0))
	Build.box(root, Vector3(0.24, 0.06, 0.24), p + Vector3.UP * 0.38, paint(lid))
	Build.box(root, Vector3(0.27, 0.03, 0.27), p + Vector3.UP * 0.365, paint(GOLD))


static func _baguettes(root: Node3D, p: Vector3) -> void:
	for i in 4:
		Build.box(root, Vector3(0.54 + i * 0.028, 0.102, 0.49 + i * 0.027), p + Vector3.UP * (0.05 + i * 0.095),
			paint(Color("#b75f28") if i % 2 else Color("#cc8947")))
	for i in range(-1, 2):
		var loaf := Node3D.new()
		loaf.position = p + Vector3(i * 0.21, 0.54 if i else 0.67, i * 0.08)
		loaf.rotation_degrees.z = -i * 17
		root.add_child(loaf)
		Build.box(loaf, Vector3(0.17, 0.76, 0.18), Vector3.ZERO, paint(HONEY))
		Build.box(loaf, Vector3(0.126, 0.079, 0.14), Vector3.UP * 0.4, paint(HONEY))
		for j in 3:
			Build.box(loaf, Vector3(0.127, 0.032, 0.03), Vector3(0, 0.04 + j * 0.116, 0.089), paint(LINEN), Vector3(0, 0, 19))


## 料理牆。最上排是封好的果醬和麵粉罐，麵粉篩、銅鍋、木鏟垂在案板上方。
static func pantry() -> Node3D:
	var root := Node3D.new()
	var pine := _wood(Color("#bd8253"))
	var copper := Mats.metal(Color("#e28649"))
	var oak := _wood(WOOD_DARK)
	var iron := Mats.metal(IRON)
	Build.box(root, Vector3(5.5, 0.13, 0.57), Vector3(0, 2.53, 0.22), pine)
	Build.box(root, Vector3(5.48, 0.052, 0.06), Vector3(0, 2.51, 0.52), paint(GOLD))
	Build.box(root, Vector3(5.25, 0.093, 0.09), Vector3(0, 2.31, 0.39), iron)
	for x: float in [-2.49, 0, 2.49]:
		Build.box(root, Vector3(0.14, 0.55, 0.15), Vector3(x, 2.19, 0.12), oak)
		Build.box(root, Vector3(0.1, 0.57, 0.09), Vector3(x, 2.26, 0.26), pine, Vector3(42, 0, 0))
	for i in range(-2, 3):
		for j in 2:
			var p := Vector3(i * 1.04 + j * 0.41 - 0.21, 2.595, 0.24)
			if i % 2:
				_preserves(root, p, CHECK if j else GLAZE)
			else:
				var h := 0.37 if j else 0.53
				Build.box(root, Vector3(0.33, h, 0.34), p + Vector3.UP * h * 0.5, paint(LINEN))
				Build.box(root, Vector3(0.39, 0.068, 0.38), p + Vector3.UP * h, paint(GLAZE))
				Build.box(root, Vector3(0.14, 0.095, 0.14), p + Vector3.UP * (h + 0.07), copper)
				Build.box(root, Vector3(0.35, 0.055, 0.35), p + Vector3.UP * 0.125, paint(GLAZE))
	for i in range(-3, 4):
		var tool := Node3D.new()
		tool.position = Vector3(i * 0.69, 2.31, 0.45)
		tool.rotation_degrees.z = i * 2.5
		root.add_child(tool)
		Build.box(tool, Vector3(0.079, 0.48, 0.08), Vector3(0, -0.21, 0), oak)
		Build.box(tool, Vector3.ONE * 0.105, Vector3(0, 0, 0.034), Mats.metal(GOLD))
		if i % 3:
			var rim := 0.64 if i % 2 else 0.45
			var mat := copper if i % 2 else iron
			for tilt in [0, 45, 90, 135]:
				Build.box(tool, Vector3(rim, rim * 0.42, 0.14), Vector3(0, -0.59, 0), mat, Vector3(0, 0, tilt))
			Build.box(tool, Vector3.ONE * 0.26, Vector3(0, -0.59, 0), mat, Vector3(0, 0, 45))
		else:
			Build.box(tool, Vector3(0.39, 0.65, 0.084), Vector3(0, -0.72, 0), pine)
			Build.box(tool, Vector3(0.43, 0.074, 0.11), Vector3(0, -0.54, 0), oak)
	return root


## 入庫的小包麥粒。每包紮口，放在箱子上防潮。
static func order_box() -> Node3D:
	var root := Node3D.new()
	for x: float in [-0.16, 0.16]:
		Build.box(root, Vector3(0.29, 0.39, 0.37), Vector3(x, 0.195, 0), paint(LINEN))
		Build.box(root, Vector3(0.19, 0.098, 0.23), Vector3(x, 0.42, 0), paint(GLAZE))
		Build.box(root, Vector3(0.28, 0.085, 0.35), Vector3(x, 0.5, 0), paint(LINEN))
	return root


## 保留原餐桌與雙長凳佔地。點心盤貼著桌面，客人可從兩端進入座位。
static func breakfast() -> Node3D:
	var root := long_table(2.41, 113, false)
	Build.box(root, Vector3(1.14, 0.056, 0.69), Vector3(-0.52, 0.728, 0), _wood())
	_berry_tart(root, Vector3(-0.76, 0.756, 0.06))
	_preserves(root, Vector3(-0.21, 0.756, -0.09), GLAZE)
	for z: float in [-0.19, 0.19]:
		Build.box(root, Vector3(0.195, 0.178, 0.19), Vector3(0.31, 0.789, z), paint(LINEN))
		Build.box(root, Vector3(0.145, 0.017, 0.141), Vector3(0.31, 0.877, z), paint(WOOD_DARK))
		Build.box(root, Vector3(0.091, 0.083, 0.051), Vector3(0.44, 0.8, z), paint(LINEN))
	var lamp := seed_lantern(0.71)
	lamp.position = Vector3(0.88, 1.06, 0)
	root.add_child(lamp)
	Build.box(root, Vector3(0.45, 0.117, 0.45), Vector3(0.88, 0.758, 0), Mats.metal(GOLD))
	return root


static func wall_lamp() -> Node3D:
	var lamp := seed_lantern(0.71)
	Build.box(lamp, Vector3(0.095, 0.1, 0.68), Vector3(0, 0.257, -0.29), Mats.metal(GOLD))
	Build.box(lamp, Vector3(0.21, 0.38, 0.09), Vector3(0, 0.23, -0.55), _wood(WOOD_DARK))
	return lamp


## 西北牆掛木鏟。麵包從窯口取出，回掛前清乾淨。
static func peel_rack() -> Node3D:
	var root := Node3D.new()
	var pine := _wood(Color("#e9b970"))
	Build.box(root, Vector3(1.57, 0.17, 0.139), Vector3.ZERO, _wood())
	for i in range(-1, 2):
		var x := i * 0.47
		Build.box(root, Vector3(0.084, 1.02, 0.075), Vector3(x, -0.44, 0.09), pine)
		Build.box(root, Vector3(0.35, 0.56, 0.055), Vector3(x, -1.18, 0.09), pine)
		Build.box(root, Vector3(0.38, 0.04, 0.08), Vector3(x, -0.99, 0.09), _wood())
		Build.box(root, Vector3(0.12, 0.129, 0.14), Vector3(x, 0, 0.12), Mats.metal(GOLD))
	return root


## 白粉只在備料動線上，鞋跟和鞋尖斷開，靠近窯口逐漸變淡。
static func flour_marks() -> Node3D:
	var root := Node3D.new()
	var rng := _rng(44, 23)
	var powder := paint(Color("#ddb98f"))
	var grain := paint(Color("#b78140"))
	for p: Vector2 in [Vector2(-4.1, 0.36), Vector2(-3.91, 2.9), Vector2(3.84, -0.61)]:
		for i in 18:
			var d := Vector2(rng.randfn(0, 0.39), rng.randfn(0, 0.25))
			var size := rng.randf_range(0.032, 0.115) / (1.0 + d.length() * 2.1)
			Build.box(root, Vector3(size, 0.012, size * 1.52), Vector3(p.x + d.x, 0.011 + i * 0.0002, p.y + d.y),
				powder if p.x < 0 and i % 4 else grain, Vector3(0, rng.randf_range(-65, 65), 0))
	for i in 8:
		var foot := Node3D.new()
		root.add_child(foot)
		foot.position = Vector3(-4.02 + i * 0.164 + (0.16 if i % 2 else -0.14), 0.015, 1.87 - i * 0.49)
		foot.rotation_degrees.y = -16 if i % 2 else -32
		var mark := paint(Color("#b78a65") if i < 5 else Color("#94724c"))
		Build.box(foot, Vector3(0.129, 0.011, 0.125), Vector3(0, 0, -0.056), mark)
		Build.box(foot, Vector3(0.105, 0.011, 0.059), Vector3(0, 0, 0.081), mark)
	return root
