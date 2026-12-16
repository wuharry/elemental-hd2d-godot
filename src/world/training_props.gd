class_name TrainingProps
extends RefCounted
## 可重用的訓練場擺件；不含法術規則。
const BROKER := {"hair": "pony", "hat": "hood", "outfit": "robe", "cape": "mantle", "gloves": "cuffs", "boots": "trim"}


static func workshop() -> Node3D:
	var n := Node3D.new()
	n.name = "MageWorkbench"
	var wood := Mats.tri("planks", Color("#a17c56"))
	Build.box(n, Vector3(1.7, 0.16, 0.85), Vector3(0, 0.83, 0), wood)
	for x: float in [-0.65, 0.65]:
		for z: float in [-0.28, 0.28]:
			Build.box(n, Vector3(0.14, 0.8, 0.14), Vector3(x, 0.4, z), wood)
	Build.collider(n, Vector3(1.7, 0.9, 0.85), Vector3(0, 0.45, 0))
	var open_book := book()
	open_book.position = Vector3(-0.36, 0.91, 0)
	open_book.rotation_degrees.y = -12
	n.add_child(open_book)
	for i in 3:
		Build.box(n, Vector3(0.12, 0.18 + i * 0.06, 0.12), Vector3(0.25 + i * 0.22, 1.0, 0),
			Mats.altar_energy([Color("#7ad8eb"), Color("#c797e8"), Color("#ffbb68")][i], 1.2))
	return n


static func book() -> Node3D:
	var n := Node3D.new()
	n.name = "Spellbook"
	var cover := Mats.flat(Color("#385b87"))
	var paper := Mats.flat(Color("#ece2c7"))
	for side: int in [-1, 1]:
		Build.box(n, Vector3(0.29, 0.045, 0.40), Vector3(side * 0.145, 0, 0), cover, Vector3(0, 0, side * 8))
		Build.box(n, Vector3(0.25, 0.035, 0.35), Vector3(side * 0.14, 0.04, 0), paper, Vector3(0, 0, side * 8))
		for line in 3:
			Build.box(n, Vector3(0.15, 0.012, 0.018), Vector3(side * 0.14, 0.065, -0.09 + line * 0.07), cover)
	return n


static func lectern() -> Node3D:
	var n := Node3D.new()
	n.name = "RainLectern"
	var stone := Mats.tri("stone_wall", Color("#b1b7a5"))
	Build.box(n, Vector3(0.6, 0.16, 0.5), Vector3(0, 0.08, 0), stone)
	Build.box(n, Vector3(0.2, 0.7, 0.2), Vector3(0, 0.45, 0), stone)
	Build.box(n, Vector3(0.7, 0.08, 0.54), Vector3(0, 0.8, 0), stone)
	var spellbook := book()
	spellbook.position.y = 0.87
	n.add_child(spellbook)
	return n


## 森林工坊的影行者佈置。岩龕嵌銅、兩側燈籠與帶紅線的情報桌，正面留出互動站位。
static func court() -> Node3D:
	var n := Node3D.new()
	n.name = "ShadowCourt"
	var rock := Mats.tri("stone_wall", Color("#5b6178"))
	var iron := Mats.flat(Color("#252339"), 0.64)
	var trim := Mats.flat(Color("#bb8144"), 0.48)
	var wood := Mats.tri("planks", Color("#75443a"))
	var red := Mats.flat(Color("#9a2a39"))
	var parchment := Mats.flat(Color("#d1b37c"))
	for i in range(-3, 4):
		var h := 2.64 - absf(i) * 0.23
		Build.box(n, Vector3(0.58, h, 0.48), Vector3(i * 0.58, h * 0.5, -0.98), rock)
		Build.box(n, Vector3(0.60, 0.10, 0.50), Vector3(i * 0.58, h, -0.98), iron)
	Build.collider(n, Vector3(4.06, 2.2, 0.48), Vector3(0, 1.1, -0.98))
	Build.box(n, Vector3(2.82, 1.75, 0.1), Vector3(0, 1.24, -0.69), iron)
	for sign_x: int in [-1, 1]:
		var x := sign_x * 1.54
		Build.box(n, Vector3(0.14, 2.21, 0.13), Vector3(x, 1.10, -0.62), trim)
		Build.box(n, Vector3(0.4, 1.4, 0.08), Vector3(x * 0.74, 1.22, -0.59), red)
		Build.box(n, Vector3(0.17, 0.87, 0.1), Vector3(sign_x * 0.29, 1.81, -0.56), trim, Vector3(0, 0, sign_x * -45))
		Build.box(n, Vector3(0.30, 0.48, 0.30), Vector3(x, 1.55, -0.32), Mats.lamp_glow())
		for dy: float in [-0.25, 0.25]:
			Build.box(n, Vector3(0.40, 0.08, 0.4), Vector3(x, 1.55 + dy, -0.32), iron)
		Build.warm_light(n, Vector3(x, 1.68, -0.06), 1.5, 4.6)
	Build.box(n, Vector3(2.38, 0.72, 0.57), Vector3(0, 0.36, 0.51), wood)
	Build.box(n, Vector3(2.52, 0.10, 0.74), Vector3(0, 0.77, 0.51), iron)
	Build.collider(n, Vector3(2.52, 0.82, 0.74), Vector3(0, 0.41, 0.51))
	for x: float in [-1.08, -0.88, 0.88, 1.08]:
		Build.box(n, Vector3(0.05, 0.70, 0.05), Vector3(x, 0.36, 0.8), trim)
	Build.box(n, Vector3(1.1, 0.024, 0.51), Vector3(0, 0.84, 0.51), parchment)
	Build.box(n, Vector3(0.75, 0.024, 0.04), Vector3(0, 0.859, 0.51), red, Vector3(0, 22, 0))
	for i in 3:
		Build.box(n, Vector3(0.12, 0.14 + i * 0.045, 0.12), Vector3(0.64 + i * 0.18, 0.91, 0.43), trim)
	var merchant := Sprite3D.new()
	merchant.name = "Broker"
	merchant.texture = Player.WARDROBE.textures(BROKER).body[0]
	merchant.hframes = Player.ATLAS_COLUMNS
	merchant.vframes = Player.ATLAS_ROWS
	merchant.pixel_size = Player.PIXEL
	merchant.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	merchant.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	merchant.modulate = Color("#baa6d6")
	merchant.position = Vector3(-0.2, 1.22, -0.17)
	n.add_child(merchant)
	return n
