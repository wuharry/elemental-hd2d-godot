extends TownPieces
## 藥劑屋。黃銅釜與草藥架固定不動，藥液、結晶和植株各自跟隨施法狀態。

const Station := preload("res://src/world/shop_station.gd")
const ELIXIRS := [Color("#2cc7b3"), Color("#9477d8"), Color("#4bb7ec"), Color("#ec809d")]
const COPPER := Color("#c47742")
const BRASS := Color("#e6b464")
const ENAMEL := Color("#305366")
const FOLIAGE := [Color("#257464"), Color("#428555"), Color("#91b953")]


static func _brew(mode: String) -> Node3D:
	var root := Node3D.new()
	var colors := {"tonic": Color("#9b5bf4"), "boiling": Color("#ff6328"),
		"bloom": Color("#5ce596"), "frozen": Color("#80dfff")}
	var liquid := Mats.altar_energy(colors[mode], 0.36)
	# 四道交錯液面接到八角鍋緣。微錯層避免重疊閃爍。
	for i in 4:
		Build.box(root, Vector3(1.59, 0.05, 0.66), Vector3(0, 1.28 + i * 0.002, 0), liquid, Vector3(0, i * 45, 0))
	match mode:
		"boiling", "tonic":
			var hot := mode == "boiling"
			var mist := AmbientLife.smoke(Vector3(0, 1.38, -0.04))
			mist.amount = 11 if hot else 7
			mist.lifetime = 2.2 if hot else 1.25
			mist.process_material.scale_min = 0.17
			mist.process_material.scale_max = 0.46 if hot else 0.21
			root.add_child(mist)
			var bubbles := AmbientLife.smoke(Vector3(0, 1.3, 0))
			bubbles.amount = 19 if hot else 9
			bubbles.lifetime = 0.97 if hot else 1.24
			bubbles.preprocess = bubbles.lifetime
			var foam := bubbles.process_material as ParticleProcessMaterial
			foam.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			foam.emission_box_extents = Vector3(0.45, 0.013, 0.45)
			foam.initial_velocity_min = 0.36
			foam.initial_velocity_max = 0.91 if hot else 0.52
			foam.gravity = Vector3(0, -0.48, 0)
			var bead := bubbles.draw_pass_1 as BoxMesh
			bead.size = Vector3.ONE * (0.11 if hot else 0.078)
			bead.material = Mats.emissive(Color("#ffce65") if hot else Color("#d9b5ff"), 0.92)
			root.add_child(bubbles)
			if hot:
				var heat: Dictionary = TimeOfDay.PRESETS.hearth
				Build.warm_light(root, Vector3(0, 1.8, 0.32), heat.energy, heat.range)
				for x: float in [-0.37, 0.37]:
					root.add_child(AmbientLife.fire(Vector3(x, 1.31, 0)))
		"bloom":
			var bouquet := Node3D.new()
			bouquet.name = "Sprout"
			root.add_child(bouquet)
			for i in 5:
				var arm := Node3D.new()
				arm.rotation.y = TAU * i / 5
				bouquet.add_child(arm)
				var h := 0.81 + i % 3 * 0.26
				Build.box(arm, Vector3(0.084, h, 0.09), Vector3(0, 1.27 + h * 0.5, 0.22),
					paint(Color("#438357")), Vector3(17, 0, 0))
				Build.box(arm, Vector3(0.23, 0.1, 0.52), Vector3(0, 1.39 + h * 0.42, 0.48),
					cloth(Color("#8ee954")), Vector3(-28, 0, 0))
				var bud := Vector3(0, 1.27 + h * 0.97, 0.22 + h * 0.14)
				for yaw: float in [0, 90]:
					Build.box(arm, Vector3(0.44, 0.12, 0.19), bud, Mats.emissive(Color("#f07aaa"), 0.92), Vector3(0, yaw, 0))
				Build.box(arm, Vector3.ONE * 0.17, bud + Vector3.UP * 0.09, Mats.emissive(Color("#ffe77a"), 1.3))
		"frozen":
			var cluster := SetPieces.crystals(120, Color("#71d5ff"), 1.08)
			cluster.name = "Sprout"
			cluster.position.y = 1.15
			root.add_child(cluster)
			for i in 6:
				Build.prism(root, Vector3(0.17, 0.31 + i % 3 * 0.14, 0.12), Vector3((i - 2.5) * 0.19, 1.16, 0.98),
					Mats.tri("ice"), Vector3(0, 20, 180))
	return root


## 花和冰由鍋內升出，保持葉片與冰稜的原生像素比例。被下一種元素打斷時停止動畫。
static func _rise(mode: String, station: ShopStation) -> void:
	var previous: Tween = station.get_meta("rise") if station.has_meta("rise") else null
	if previous and previous.is_valid():
		previous.kill()
	if mode != "bloom" and mode != "frozen":
		return
	var sprout := station.get_node(mode + "/Sprout") as Node3D
	var flower := mode == "bloom"
	var end_y := 0.0 if flower else 1.15
	sprout.position.y = end_y - (0.96 if flower else 0.67)
	var rise := sprout.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	rise.tween_property(sprout, "position:y", end_y, 0.49 if flower else 0.27)
	station.set_meta("rise", rise)


static func cauldron() -> Node3D:
	var root := Node3D.new()
	var copper := Mats.tri("snow", Color("#cc7139"), 0.34, 0.8)
	var trim := Mats.tri("snow", Color("#ecb765"), 0.33, 0.8)
	var iron := Mats.metal(Color("#554154"))
	for i in 8:
		var wall := Node3D.new()
		wall.rotation.y = i * PI * 0.25
		root.add_child(wall)
		# 地磚鑲入兩圈銅線，菱形銷對準鍋腹的八個鉚釘。
		for d: float in [1.22, 1.35]:
			Build.box(wall, Vector3(d * 0.81, 0.019, 0.041), Vector3(0, 0.018, d), trim)
		Build.box(wall, Vector3(0.17, 0.028, 0.17), Vector3(0, 0.027, 1.284), trim, Vector3(0, 45, 0))
		Build.box(wall, Vector3(0.096, 0.024, 0.096), Vector3(0, 0.04, 1.284), paint(ELIXIRS[i % 4]), Vector3(0, 45, 0))
		if i % 2:
			Build.box(wall, Vector3(0.18, 0.59, 0.19), Vector3(0, 0.27, 0.8), iron, Vector3(-18, 0, 0))
			Build.box(wall, Vector3(0.23, 0.12, 0.25), Vector3(0, 0.07, 0.86), trim)
		Build.box(wall, Vector3(0.71, 0.53, 0.25), Vector3(0, 0.69, 0.71), copper, Vector3(23, 0, 0))
		Build.box(wall, Vector3(0.84, 0.41, 0.27), Vector3(0, 1.05, 0.83), copper)
		Build.box(wall, Vector3(0.85, 0.2, 0.21), Vector3(0, 1.04, 0.89), iron)
		Build.box(wall, Vector3(0.17, 0.17, 0.09), Vector3(0, 1.04, 1.01), trim, Vector3(0, 0, 45))
		Build.box(wall, Vector3(0.84, 0.13, 0.21), Vector3(0, 1.31, 0.88), trim)
	for side: int in [-1, 1]:
		var x := side * 1.08
		Build.box(root, Vector3(0.35, 0.16, 0.12), Vector3(x, 1.17, 0), iron)
		Build.box(root, Vector3(0.12, 0.14, 0.58), Vector3(x * 1.12, 1.17, 0), trim)
	Build.box(root, Vector3(1.13, 0.22, 1.13), Vector3(0, 0.44, 0), iron)
	Build.box(root, Vector3(1.13, 0.13, 1.13), Vector3(0, 0.11, 0), Mats.altar_energy(Color("#ff731e"), 1.6))
	var embers := AmbientLife.fire(Vector3(0, 0.21, 0.47))
	embers.lifetime = 0.27
	root.add_child(embers)
	var lamp: Dictionary = TimeOfDay.PRESETS.inn_door
	Build.warm_light(root, Vector3(0, 0.33, 0.97), lamp.energy, lamp.range)
	var body := Build.collider(root, Vector3(1.94, 1.4, 1.94), Vector3(0, 0.7, 0))
	var station := Station.attach(root, body, "cauldron", Vector3(0, 1.08, 0.12), 0.96, {
		Elements.Type.WATER: "bloom", Elements.Type.ICE: "frozen",
		Elements.Type.FIRE: "boiling", Elements.Type.LIGHTNING: "tonic"}, "tonic")
	for mode in ["tonic", "bloom", "frozen", "boiling"]:
		var brew := _brew(mode)
		brew.name = mode
		station.add_variant(mode, brew)
	station.changed.connect(_rise.bind(station))
	return root


## 藥櫃把矮圓肚、細頸瓶與貼紙藥罐交錯陳列。每排留空一至兩格，打斷整列光點。
static func elixir_case(key: int) -> Node3D:
	var root := Node3D.new()
	var frame := _wood(Color("#886150"))
	var brass := Mats.metal(GOLD)
	var rng := _rng(key, 529)
	Build.box(root, Vector3(3.05, 2.71, 0.09), Vector3(0, 1.36, -0.41), paint(Color("#2e2636")))
	Build.box(root, Vector3(3.05, 0.61, 0.87), Vector3(0, 0.31, 0), frame)
	for i in range(-2, 3):
		Build.box(root, Vector3(0.51, 0.46, 0.061), Vector3(i * 0.57, 0.34, 0.451), _wood())
		Build.box(root, Vector3(0.13, 0.08, 0.067), Vector3(i * 0.57, 0.35, 0.5), brass)
	for x: float in [-1.48, 1.48]:
		Build.box(root, Vector3(0.14, 2.81, 0.88), Vector3(x, 1.405, 0), frame)
	for row in 4:
		var y := 0.66 + row * 0.69
		Build.box(root, Vector3(3.24, 0.1, 0.93), Vector3(0, y, 0), frame)
		Build.box(root, Vector3(3.26, 0.034, 0.06), Vector3(0, y, 0.48), brass)
		if row == 3:
			continue
		for i in 8:
			if rng.randf() < 0.16:
				continue
			var x := (i - 3.5) * 0.35
			var wide := i % 3 == row
			var h := rng.randf_range(0.16, 0.3)
			var d := 0.265 if wide else 0.177
			var c: Color = ELIXIRS[rng.randi_range(0, ELIXIRS.size() - 1)]
			var potion := Mats.emissive(c, 0.47) if wide else paint(c)
			var p := Vector3(x, y + 0.05, rng.randf_range(0.02, 0.17))
			Build.box(root, Vector3(d, h, d), p + Vector3.UP * h * 0.5, potion)
			Build.box(root, Vector3(0.1, 0.11, 0.1), p + Vector3.UP * (h + 0.055), potion)
			Build.box(root, Vector3(0.14, 0.075, 0.14), p + Vector3.UP * (h + 0.14), brass)
			if not wide:
				Build.box(root, Vector3(d, 0.085, d + 0.02), p + Vector3.UP * h * 0.5, paint(CREAM))
	Build.collider(root, Vector3(3.13, 2.78, 0.92), Vector3(0, 1.39, 0))
	return root


static func drying_rack() -> Node3D:
	var root := Node3D.new()
	Build.box(root, Vector3(2.04, 0.12, 0.12), Vector3.ZERO, _wood(WOOD_DARK))
	for x: float in [-0.91, 0.91]:
		Build.box(root, Vector3(0.11, 0.15, 0.56), Vector3(x, 0, -0.21), _wood())
	for i in range(-1, 2):
		var h := 0.26 if i % 2 else 0.45
		var p := Vector3(i * 0.62, -h, 0)
		Build.box(root, Vector3(0.04, h, 0.04), p * Vector3(1, 0.5, 1), paint(GOLD))
		for j in range(-1, 2):
			var color := Color("#379969") if j else Color("#a1b858")
			Build.box(root, Vector3(0.15, 0.56, 0.23), p + Vector3(j * 0.12, -0.29, 0),
				cloth(color), Vector3(12, 0, j * 21))
			Build.box(root, Vector3(0.15, 0.18, 0.17), p + Vector3(j * 0.17, -0.55, -0.04),
				cloth(Color("#ac6da1") if i % 2 else Color("#ecad45")))
		Build.box(root, Vector3(0.21, 0.11, 0.23), p + Vector3.DOWN * 0.065, paint(GOLD))
	return root


## 銅管沿著方折的路徑連接兩只蒸餾瓶，每個彎頭套一圈黃銅接頭。
static func _pipe(root: Node3D, path: Array[Vector3], d: float) -> void:
	var copper := paint(COPPER)
	var sleeve := paint(BRASS)
	for i in path.size():
		Build.box(root, Vector3.ONE * d * 1.38, path[i], sleeve)
		if i:
			var delta := path[i] - path[i - 1]
			Build.box(root, delta.abs().max(Vector3.ONE * d), path[i] - delta * 0.5, copper)


static func _flask(root: Node3D, base: Vector3, size: float, color: Color) -> void:
	var glaze := Mats.emissive(color, 0.34)
	var band := Mats.metal(BRASS)
	for i in 4:
		var rot := Vector3(0, i * 45, 0)
		Build.box(root, Vector3(0.86, 0.71, 0.36) * size, base + Vector3.UP * 0.48 * size, glaze, rot)
		for y: float in [0.12, 0.84]:
			Build.box(root, Vector3(0.92, 0.1, 0.39) * size, base + Vector3.UP * y * size, band, rot)
	Build.box(root, Vector3(0.6, 0.09, 0.6) * size, base + Vector3.UP * 0.045 * size, paint(ENAMEL))
	Build.box(root, Vector3(0.57, 0.17, 0.57) * size, base + Vector3.UP * 0.94 * size, glaze)
	Build.box(root, Vector3(0.27, 0.31, 0.27) * size, base + Vector3.UP * 1.17 * size, glaze)
	Build.box(root, Vector3(0.4, 0.1, 0.4) * size, base + Vector3.UP * 1.32 * size, band)
	Build.box(root, Vector3(0.08, 0.35, 0.05) * size, base + Vector3(0.097, 0.51, 0.432) * size, paint(CREAM))


## 東側蒸餾檯。與原室內吧台共用佔地，左瓶受熱，藥液經冷凝管沿右邊滴入試劑瓶。
static func still() -> Node3D:
	var root := Node3D.new()
	var frame := _wood(Color("#73514c"))
	var trim := Mats.metal(BRASS)
	var iron := Mats.metal(IRON)
	Build.collider(root, Vector3(3.3, 1.6, 1.7), Vector3(0, 0.8, -0.45))
	Build.box(root, Vector3(3.18, 0.88, 1.51), Vector3(0, 0.44, -0.45), frame)
	Build.box(root, Vector3(3.32, 0.11, 1.67), Vector3(0, 0.91, -0.45), Mats.tri("stone_wall", Color("#95ad9c")))
	Build.box(root, Vector3(3.29, 0.049, 0.051), Vector3(0, 0.88, 0.4), trim)
	for i in 4:
		for j in 2:
			var p := Vector3((i - 1.5) * 0.755, 0.25 + 0.37 * j, 0.33)
			Build.box(root, Vector3(0.68, 0.31, 0.074), p, paint(ENAMEL))
			Build.box(root, Vector3(0.22, 0.083, 0.072), p + Vector3(0, 0, 0.058), trim)
	var burner := Vector3(-0.94, 0.96, -0.55)
	Build.box(root, Vector3(0.96, 0.29, 0.88), burner + Vector3.UP * 0.145, iron)
	Build.box(root, Vector3(0.63, 0.13, 0.044), burner + Vector3(0, 0.14, 0.44), Mats.emissive(Color("#f67938"), 1.7))
	for i in range(-2, 3):
		Build.box(root, Vector3(0.049, 0.19, 0.067), burner + Vector3(0.116 * i, 0.14, 0.46), iron)
	_flask(root, burner + Vector3.UP * 0.29, 0.93, Color("#328c88"))
	_pipe(root, [Vector3(-0.94, 2.51, -0.55), Vector3(-0.94, 3.03, -0.55),
		Vector3(0.52, 3.03, -0.55), Vector3(0.52, 2.67, -0.55)], 0.106)
	var condenser := Vector3(0.52, 0.96, -0.55)
	Build.box(root, Vector3(0.31, 1.74, 0.31), condenser + Vector3.UP * 0.87, paint(ENAMEL))
	for i in 5:
		var ring := condenser + Vector3.UP * (0.74 + i * 0.2)
		for axis in 4:
			Build.box(root, Vector3(0.65, 0.108, 0.28), ring, paint(COPPER), Vector3(0, axis * 45, 0))
	_pipe(root, [Vector3(0.52, 1.7, -0.55), Vector3(-0.17, 1.7, -0.55),
		Vector3(-0.17, 1.7, 0.064), Vector3(-0.17, 1.56, 0.064)], 0.071)
	_flask(root, Vector3(-0.17, 0.965, 0.064), 0.26, ELIXIRS[0])
	_flask(root, Vector3(-0.67, 0.965, 0.18), 0.21, ELIXIRS[1])
	_flask(root, Vector3(0.27, 0.965, 0.12), 0.27, ELIXIRS[2])
	# 採樣瓶插在有分隔的木座，離開點火處。
	for i in 3:
		var p := Vector3(0.79 + i * 0.25, 0.965, -0.04)
		_flask(root, p, 0.23, ELIXIRS[i + 1])
	Build.box(root, Vector3(0.87, 0.13, 0.065), Vector3(1.04, 1.039, 0.13), frame)
	Build.box(root, Vector3(0.87, 0.13, 0.065), Vector3(1.04, 1.039, -0.21), frame)
	for i in 4:
		Build.box(root, Vector3(0.035, 0.14, 0.33), Vector3(0.665 + i * 0.25, 1.04, -0.04), frame)
	var drip := AmbientLife.smoke(Vector3(-0.17, 1.56, 0.064))
	drip.amount = 1
	drip.lifetime = 0.71
	drip.preprocess = 0.68
	var drop := drip.process_material as ParticleProcessMaterial
	drop.initial_velocity_min = 0.0
	drop.initial_velocity_max = 0.0
	drop.gravity = Vector3(0, -1.07, 0)
	var bead := drip.draw_pass_1 as BoxMesh
	bead.size = Vector3(0.059, 0.088, 0.059)
	bead.material = Mats.emissive(ELIXIRS[0], 0.94)
	root.add_child(drip)
	var lamp: Dictionary = TimeOfDay.PRESETS.inn_door
	Build.warm_light(root, burner + Vector3(0, 0.38, 0.69), lamp.energy, lamp.range)
	return root


## 西邊抄方與研磨桌，燈罩和燈腳一體。沿原書桌的座位區縮短檯面，留書架取書空間。
static func mortar_desk() -> Node3D:
	var root := Node3D.new()
	var pine := _wood(Color("#b48d69"))
	var oak := _wood(WOOD_DARK)
	var pottery := paint(Color("#92b9a3"))
	Build.collider(root, Vector3(3.4, 1.0, 1.7), Vector3(0, 0.5, 0))
	Build.box(root, Vector3(2.99, 0.13, 1.06), Vector3(0, 0.82, 0.13), pine)
	for x: float in [-1.21, 1.21]:
		Build.box(root, Vector3(0.27, 0.76, 0.85), Vector3(x, 0.38, 0.13), oak)
	Build.box(root, Vector3(2.64, 0.19, 0.089), Vector3(0, 0.62, 0.62), oak)
	Build.box(root, Vector3(0.74, 0.088, 0.43), Vector3(0, 0.45, -0.58), pine)
	for x: float in [-0.23, 0.23]:
		Build.box(root, Vector3(0.08, 0.46, 0.33), Vector3(x, 0.23, -0.58), oak)
	var tome := TrainingProps.book()
	tome.position = Vector3(0.01, 0.915, -0.04)
	tome.rotation_degrees.y = 9
	root.add_child(tome)
	# 壓花紙、研缽與傾斜的杵。
	for i in 3:
		Build.box(root, Vector3(0.49, 0.018, 0.33), Vector3(-0.43, 0.896 + i * 0.018, 0.39),
			paint(Color("#c5aa85") if i % 2 else CREAM), Vector3(0, i * 6, 0))
	var bowl := Vector3(-0.99, 0.885, 0.084)
	Build.box(root, Vector3(0.34, 0.12, 0.34), bowl + Vector3.UP * 0.06, pottery)
	Build.box(root, Vector3(0.46, 0.18, 0.46), bowl + Vector3.UP * 0.19, pottery)
	Build.box(root, Vector3(0.52, 0.09, 0.52), bowl + Vector3.UP * 0.304, paint(ENAMEL))
	Build.box(root, Vector3(0.41, 0.032, 0.42), bowl + Vector3.UP * 0.341, paint(FOLIAGE[0]))
	Build.box(root, Vector3(0.12, 0.62, 0.13), bowl + Vector3(-0.104, 0.51, 0), pottery, Vector3(0, 0, 34))
	for i in 7:
		Build.box(root, Vector3(0.19, 0.045, 0.11), bowl + Vector3(0.03, 0.36 + i * 0.012, 0.07), paint(FOLIAGE[i % 3]),
			Vector3(0, i * 27, i * 5))
	for i in 2:
		_flask(root, Vector3(0.56 + i * 0.37, 0.885, -0.18), 0.29, ELIXIRS[i])
	var lamp := seed_lantern(0.83)
	lamp.position = Vector3(1.08, 1.27, 0.31)
	root.add_child(lamp)
	Build.box(root, Vector3(0.43, 0.12, 0.43), Vector3(1.08, 0.945, 0.31), Mats.metal(BRASS))
	return root


## 礦石裝入銅框並固定在藥櫃上，避免阻塞牆角的取物走道。
static func specimen(key: int, color: Color) -> Node3D:
	var root := Node3D.new()
	Build.box(root, Vector3(0.87, 0.12, 0.84), Vector3(0, 0.06, 0), paint(ENAMEL))
	var crystal := SetPieces.crystals(key, color, 0.56)
	crystal.position.y = 0.11
	root.add_child(crystal)
	for i in 4:
		var leg := Node3D.new()
		leg.rotation.y = i * PI * 0.5
		root.add_child(leg)
		Build.box(leg, Vector3(0.056, 0.91, 0.056), Vector3(0.35, 0.55, 0.35), paint(BRASS))
		Build.box(leg, Vector3(0.79, 0.044, 0.046), Vector3(0, 0.37, 0.354), paint(BRASS))
	Build.box(root, Vector3(0.85, 0.09, 0.84), Vector3(0, 1.03, 0), paint(ENAMEL))
	Build.prism(root, Vector3(0.89, 0.19, 0.89), Vector3(0, 1.165, 0), Mats.tri("roof", Color("#6cb9af")))
	return root


## 高處倒垂的藤葉分長短與向光面，避免一整片葉牆遮住櫥櫃。
static func hanging_garden(key: int, height: float) -> Node3D:
	var root := Node3D.new()
	var rng := _rng(key, 901)
	var clay := paint(Color("#ac643f"))
	Build.box(root, Vector3(0.15, 0.17, 0.81), Vector3(0, 0.059, -0.33), _wood(WOOD_DARK))
	Build.box(root, Vector3(0.086, 0.52, 0.089), Vector3(0, -0.14, -0.49), _wood(), Vector3(50, 0, 0))
	Build.box(root, Vector3(0.49, 0.29, 0.49), Vector3(0, -height, 0), clay)
	Build.box(root, Vector3(0.58, 0.09, 0.58), Vector3(0, -height + 0.14, 0), paint(BRASS))
	Build.box(root, Vector3(0.14, 0.09, 0.14), Vector3.ZERO, Mats.metal(BRASS))
	for side: int in [-1, 1]:
		var length := Vector2(height, 0.25).length()
		Build.box(root, Vector3(0.036, length, 0.036), Vector3(side * 0.125, -0.5 * height, 0),
			paint(BRASS), Vector3(0, 0, side * rad_to_deg(atan2(0.25, height))))
	for i in 6:
		var branch := Node3D.new()
		root.add_child(branch)
		branch.position.y = -height + 0.161
		branch.rotation.y = i * TAU / 6
		Build.box(branch, Vector3(0.18, 0.12, 0.57), Vector3(0, 0.06, 0.16), cloth(FOLIAGE[i % 3]), Vector3(-18, 0, 0))
		var length := rng.randi_range(2, 7)
		Build.box(branch, Vector3(0.04, length * 0.13, 0.04), Vector3(0, 0.08 - length * 0.065, 0.36),
			cloth(FOLIAGE[0], 0.013))
		for j in length:
			var sign_x := 1 if j % 2 else -1
			var p := Vector3(sign_x * 0.075, 0.081 - j * 0.13, 0.36 + rng.randf_range(0.0, 0.031))
			Build.box(branch, Vector3(0.22 - j * 0.012, 0.15, 0.12), p, cloth(FOLIAGE[(j + i) % 3]),
				Vector3(8, i * 5, -sign_x * 37))
			if j == 1 and i % 2:
				Build.box(branch, Vector3.ONE * 0.146, p + Vector3(0, 0, 0.061), cloth(Color("#dd86b0")))
	return root


## 西牆的壓花標本。攤開的葉子、花序與手寫橫線用同一張羊皮紙的比例。
static func herbarium(key: int) -> Node3D:
	var root := Node3D.new()
	var rng := _rng(key, 217)
	Build.box(root, Vector3(1.51, 1.72, 0.089), Vector3.ZERO, _wood())
	Build.box(root, Vector3(1.34, 1.55, 0.026), Vector3(0, 0, 0.06), paint(Color("#dfbd89")))
	for i in range(-1, 2):
		var stalk := Node3D.new()
		root.add_child(stalk)
		stalk.position = Vector3(i * 0.19, -0.04, 0.09)
		stalk.rotation_degrees.z = -i * 23
		var h := rng.randf_range(0.56, 0.81)
		Build.box(stalk, Vector3(0.032, h, 0.018), Vector3(0, 0, 0), paint(FOLIAGE[0]))
		for j in 4:
			var side := 1 if j % 2 else -1
			Build.box(stalk, Vector3(0.18, 0.093, 0.031), Vector3(side * 0.078, j * 0.117 - 0.17, 0.021),
				paint(FOLIAGE[j % 2]), Vector3(0, 0, side * 38))
		Build.box(stalk, Vector3(0.149, 0.17, 0.02), Vector3(0, h * 0.5, 0.02),
			paint(Color("#884366") if i else Color("#cd5a31")), Vector3(0, 0, 32))
	for i in 3:
		Build.box(root, Vector3(0.81 - i * 0.13, 0.026, 0.014), Vector3(-0.11, -0.48 - i * 0.081, 0.089), paint(WOOD_DARK))
	return root


static func herb_litter() -> Node3D:
	var root := Node3D.new()
	var rng := _rng(20, 821)
	for p: Vector2 in [Vector2(-3.71, -3.12), Vector2(-4.12, -0.58), Vector2(3.92, 2.99), Vector2(3.1, 0.79)]:
		for i in 18:
			var size := rng.randf_range(0.064, 0.165)
			var at := Vector3(p.x + rng.randfn(0, 0.43), 0.02 + i * 0.0003, p.y + rng.randfn(0, 0.27))
			var color: Color = FOLIAGE[i % 3] if i % 4 else Color("#c97196")
			Build.box(root, Vector3(size, 0.022, size * 0.48), at, paint(color), Vector3(0, rng.randf() * 180, 0))
	return root
