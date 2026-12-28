extends TownPieces
## 水巷染坊的木輪、晾架和染織工具。屋外的菱形防染紋延伸到室內布面。

const Station := preload("res://src/world/shop_station.gd")
const INDIGO := Color("#2257ae")
const MADDER := Color("#c0324f")
const SAFFRON := Color("#f4a528")
const TEAL := Color("#17898e")
const BRONZE := Color("#ce8843")
const PATINA := Color("#41736d")
const DYES := {"clean": CREAM, "red": MADDER, "gold": SAFFRON, "indigo": INDIGO}


static func channel_trim() -> Node3D:
	var root := Node3D.new()
	# 溝沿是一排排耐水花磚。兩側銅扣沿著步道一路通到下游攔柵。
	for side: int in [-1, 1]:
		for i in 19:
			var pos := Vector3(-5 + side * 1.34, 0.029, (i - 9) * 0.5)
			Build.box(root, Vector3(0.39, 0.046, 0.46), pos, paint(PATINA if i % 2 else Color("#235460")))
			Build.box(root, Vector3(0.17, 0.02, 0.17), pos + Vector3.UP * 0.03, paint(SANDSTONE), Vector3(0, 45, 0))
	for i in 8:
		Build.box(root, Vector3(0.08, 0.15, 0.67), Vector3(-5.88 + i * 0.25, -0.03, 4.51), Mats.metal(BRONZE))
	for z: float in [4.18, 4.78]:
		Build.box(root, Vector3(2.1, 0.09, 0.09), Vector3(-5, 0.06, z), _wood())
	return root


static func wheel() -> Node3D:
	var root := Node3D.new()
	var bronze := Mats.metal(Color("#cf8441"))
	var timber := _wood(WOOD_DARK)
	var rotor := mill_rotor(false, 1.42)
	rotor.position.y = 1.08
	rotor.rotation_degrees.y = 77
	root.add_child(rotor)
	var pump := _pump(rotor.get_child(0))
	pump.position = Vector3(1, 0, -0.76)
	root.add_child(pump)
	Build.box(root, Vector3(2.65, 0.2, 0.2), Vector3(0, 1.08, 0), bronze, Vector3(0, -13, 0))
	for side: int in [-1, 1]:
		var x := side * 1.17
		Build.box(root, Vector3(0.27, 1.43, 0.28), Vector3(x, 0.7, x * 0.23), timber)
		Build.box(root, Vector3(0.35, 0.17, 0.35), Vector3(x, 1.32, x * 0.23), bronze)
		Build.box(root, Vector3(0.16, 0.1, 9.6), Vector3(side * 1.03, 0.05, 2), timber)
		for i in 8:
			Build.box(root, Vector3(0.2, 0.12, 0.08), Vector3(side * 1.03, 0.06, -2.2 + i * 1.2), bronze)
	Build.collider(root, Vector3(0.32, 1.53, 0.32), Vector3(1.17, 0.76, 0.27))
	# 花燈懸在輪緣前方，水車轉動時銅條會輪流反光。
	Build.box(root, Vector3(1.85, 0.14, 0.14), Vector3(-1.02, 3.7, 1.47), timber)
	Build.box(root, Vector3(0.05, 0.55, 0.05), Vector3(-0.23, 3.42, 1.47), bronze)
	var lamp := seed_lantern(0.93, true)
	lamp.position = Vector3(-0.23, 2.84, 1.47)
	root.add_child(lamp)
	return root


## 水輪帶動齒鼓，水沿包銅木管越過走道，從染架左邊的鶴嘴落下。
static func _pump(axle: Node3D) -> Node3D:
	var root := Node3D.new()
	var bronze := Mats.metal(BRONZE)
	var green := Mats.metal(PATINA)
	var pivot := Node3D.new()
	# 齒鼓及水車共用實體轉軸。靠水側的泵殼以彎管接上豎管，下口浸入水中。
	pivot.position.y = 0.92
	axle.add_child(pivot)
	for i in 12:
		var arm := Node3D.new()
		arm.rotation.y = TAU * i / 12
		pivot.add_child(arm)
		Build.box(arm, Vector3(0.21, 0.16, 0.31), Vector3(0.54, 0, 0), bronze)
		Build.box(arm, Vector3(0.102, 0.19, 0.102), Vector3(0.54, 0, 0), paint(GOLD), Vector3(0, 45, 0))
		if i % 2 == 0:
			Build.box(arm, Vector3(0.54, 0.13, 0.13), Vector3(0.27, 0, 0), _wood())
	Build.box(pivot, Vector3(0.32, 0.28, 0.32), Vector3.ZERO, green)
	Build.box(pivot, Vector3(0.19, 0.32, 0.19), Vector3.ZERO, paint(GOLD))
	Build.box(root, Vector3(0.34, 0.68, 0.69), Vector3(-0.27, 1.08, 0.93), green, Vector3(0, -13, 0))
	Build.box(root, Vector3(0.24, 0.24, 0.78), Vector3(-0.22, 1.08, 0.4), bronze)
	Build.box(root, Vector3(0.29, 4.63, 0.29), Vector3(-0.22, 1.59, 0), green)
	Build.box(root, Vector3(3.21, 0.23, 0.23), Vector3(1.24, 3.82, 0), green)
	for x: float in [-0.22, 0.35, 1.64, 2.74]:
		Build.box(root, Vector3(0.15, 0.32, 0.32), Vector3(x, 3.82, 0), bronze)
		if x > 0.0 and x < 2.0:
			Build.box(root, Vector3(0.08, 0.42, 0.08), Vector3(x, 4.04, 0), _wood())
	for i in 5:
		Build.box(root, Vector3(0.35, 0.12, 0.35), Vector3(-0.22, 0.32 + i * 0.8, 0), bronze)
	Build.box(root, Vector3(0.18, 0.18, 0.89), Vector3(2.74, 3.82, 0.37), green)
	Build.box(root, Vector3(0.19, 1.08, 0.19), Vector3(2.74, 3.4, 0.72), bronze)
	Build.box(root, Vector3(0.21, 0.37, 0.21), Vector3(2.74, 2.74, 0.72), green)
	Build.box(root, Vector3(0.52, 0.15, 0.15), Vector3(2.91, 2.63, 0.72), bronze)
	var drip := AmbientLife.drips(Vector3(3.12, 2.56, 0.72), Vector3(0.03, 0, 0.03))
	drip.lifetime = 0.54
	drip.amount = 4
	root.add_child(drip)
	return root


static func candle_guard(seed_value: int) -> Node3D:
	var root := SetPieces.candles(seed_value)
	var copper := Mats.metal(BRONZE)
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			Build.box(root, Vector3(0.045, 0.62, 0.045), Vector3(side * 0.38, 0.31, end * 0.28), copper)
		Build.box(root, Vector3(0.79, 0.035, 0.03), Vector3(0, 0.18, side * 0.28), copper)
	Build.box(root, Vector3(0.84, 0.07, 0.64), Vector3(0, 0.63, 0), copper)
	Build.prism(root, Vector3(0.62, 0.18, 0.78), Vector3(0, 0.74, 0), paint(PATINA), Vector3(0, 90, 0))
	return root


## 室內較無風。讓布面和防染紋同幅微動，避免薄薄的菱紋飄進布面裡。
static func drying_rack() -> Node3D:
	var rack := dye_rack(0, false)
	for part in rack.get_children():
		if part is MeshInstance3D and part.material_override is ShaderMaterial:
			var fabric: ShaderMaterial = part.material_override
			if fabric.get_meta("foliage_tex", "") == "snow":
				part.material_override = cloth(fabric.get_shader_parameter("tint"), 0.004)
	var brass := Mats.metal(BRONZE)
	# 一排小銅夾。長短不一的染樣下方還有小樣方片，師傅用來比對染液。
	Build.box(rack, Vector3(4.76, 0.13, 0.5), Vector3(0, 0.55, 0), _wood())
	for i in 5:
		var x := (i - 2) * 0.88
		for side: int in [-1, 1]:
			Build.box(rack, Vector3(0.085, 0.26, 0.29), Vector3(x + side * 0.29, 3.13, 0.015), brass)
		var hem := 1.72 - 0.19 * (i % 4)
		for j in 4:
			Build.box(rack, Vector3(0.09, 0.09, 0.035), Vector3(x + (j - 1.5) * 0.16, hem, 0.12), cloth(CREAM, 0.004), Vector3(0, 0, 45))
		for j in 2 + i % 2:
			var colour: Color = [INDIGO, MADDER, TEAL, Color("#71346a"), SAFFRON][i]
			Build.box(rack, Vector3(0.73, 0.11, 0.47), Vector3(x, 0.675 + j * 0.115, 0), paint(colour.lightened(j * 0.14)), Vector3(0, j * 3, 0))
	return rack


## 水滴從三幅短布底緣落回木槽，花燈接在屋外掛燈的同一款銅托上。
static func rinsing_rail() -> Node3D:
	var root := Node3D.new()
	var beam := _wood()
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.14, 3.03, 0.14), Vector3(side * 1.11, 1.51, 0), beam)
	Build.box(root, Vector3(2.55, 0.14, 0.14), Vector3(0, 2.9, 0), beam)
	Build.collider(root, Vector3(0.23, 3.0, 0.23), Vector3(1.11, 1.5, 0))
	var dyes := [INDIGO, MADDER, TEAL]
	for i in dyes.size():
		var x := (i - 1) * 0.62
		Build.box(root, Vector3(0.55, 1.47, 0.06), Vector3(x, 2.19, 0.09), cloth(dyes[i]))
		Build.box(root, Vector3(0.55, 0.09, 0.07), Vector3(x, 1.61, 0.1), cloth(CREAM))
		Build.box(root, Vector3(0.23, 0.23, 0.07), Vector3(x, 2.26, 0.1), cloth(CREAM), Vector3(0, 0, 45))
	Build.box(root, Vector3(0.12, 0.1, 0.85), Vector3(1.11, 2.95, 0.38), beam)
	Build.box(root, Vector3(0.05, 0.4, 0.05), Vector3(1.11, 2.75, 0.75), Mats.metal(GOLD))
	var lamp := seed_lantern(0.78, true)
	lamp.position = Vector3(1.11, 2.3, 0.75)
	root.add_child(lamp)
	return root


## 染料換色時將浸過染液的布從槽中捲起。連續施法只播放最近的一次上捲。
class DipCloth extends Node3D:
	var roll: Tween

	func lift(_mode: String) -> void:
		if not is_visible_in_tree():
			return
		if roll:
			roll.kill()
		position.y = -0.76
		roll = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		roll.tween_property(self, "position:y", 0.0, 0.46)


class Reel extends Node3D:
	var wind: Tween

	func turn(_mode: String) -> void:
		if wind:
			wind.kill()
		wind = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		wind.tween_property(self, "rotation:z", rotation.z + TAU, 0.46)


static func vat() -> Node3D:
	var root := Node3D.new()
	var brass := Mats.metal(GOLD)
	var post := _wood(WOOD_DARK)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(2.84, 0.94, 0.12), Vector3(0, 0.47, side * 0.69), _wood())
		Build.box(root, Vector3(0.15, 0.94, 1.27), Vector3(side * 1.34, 0.47, 0), _wood())
		Build.box(root, Vector3(0.17, 3.35, 0.17), Vector3(side * 1.39, 1.68, -0.37), post)
		Build.box(root, Vector3(0.24, 0.18, 0.24), Vector3(side * 1.39, 3.28, -0.37), brass)
		for y: float in [0.18, 0.86]:
			Build.box(root, Vector3(2.91, 0.088, 0.065), Vector3(0, y, side * 0.76), brass)
			Build.box(root, Vector3(0.075, 0.088, 1.55), Vector3(side * 1.42, y, 0), brass)
		for i in 3:
			Build.box(root, Vector3(0.085, 0.98, 0.09), Vector3(side * (0.26 + i * 0.51), 0.49, 0.755), post)
		var hanging := hanging_banner(INDIGO if side < 0 else MADDER, 1.42, 0.44)
		hanging.position = Vector3(side * 1.0, 3.11, -0.32)
		root.add_child(hanging)
	Build.box(root, Vector3(3.32, 0.17, 0.18), Vector3(0, 3.1, -0.37), post)
	# 捲軸、雙軸承、銅包邊。缸沿留下上批顏色的濺漬，捲布時會濺起新色。
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.16, 0.13, 1.51), Vector3(side * 1.34, 0.99, 0), _wood())
		Build.box(root, Vector3(2.87, 0.11, 0.15), Vector3(0, 0.99, side * 0.69), _wood())
		Build.box(root, Vector3(0.16, 0.38, 0.38), Vector3(side * 0.74, 3.13, -0.23), brass, Vector3(45, 0, 0))
		for i in 3:
			Build.box(root, Vector3(0.068, 0.068, 0.04), Vector3(side * (0.26 + i * 0.51), 0.85, 0.81), paint(GOLD))
	Build.box(root, Vector3(1.36, 0.27, 0.27), Vector3(0, 3.14, -0.23), paint(CREAM), Vector3(45, 0, 0))
	for i in 21:
		var x := sin(i * 14.7) * 1.19
		var h := 0.06 + (i % 6) * 0.04
		var stain := paint([MADDER, TEAL, SAFFRON, INDIGO][i % 4])
		Build.box(root, Vector3(0.036 + i % 3 * 0.025, h, 0.034), Vector3(x, 1.03 - h * 0.5, 0.77), stain)
		if i % 3 == 0:
			Build.box(root, Vector3(h, 0.016, h * 0.76), Vector3(x * 1.2, 0.018, 0.94 + h), stain, Vector3(0, i * 17, 0))
	var body := Build.collider(root, Vector3(2.95, 1.65, 1.58), Vector3(0, 0.82, 0))
	var station := Station.attach(root, body, "vat", Vector3(0, 0.93, 0.24), 1.45, {
		Elements.Type.WATER: "clean", Elements.Type.FIRE: "red",
		Elements.Type.ICE: "indigo", Elements.Type.LIGHTNING: "gold",
	}, "clean")
	# 右柱上的手搖柄以皮帶帶動捲布軸，與布面同步轉完一圈。
	for x: float in [1.28, 1.5]:
		Build.box(root, Vector3(0.042, 1.61, 0.044), Vector3(x, 2.33, -0.21), _wood())
	for y: float in [1.55, 3.1]:
		Build.box(root, Vector3(0.25, 0.25, 0.18), Vector3(1.39, y, -0.2), brass, Vector3(0, 0, 45))
	var reel := Reel.new()
	reel.position = Vector3(1.39, 1.55, -0.07)
	station.add_child(reel)
	Build.box(reel, Vector3(0.12, 0.41, 0.134), Vector3(0, -0.15, 0), paint(GOLD))
	Build.box(reel, Vector3(0.129, 0.13, 0.42), Vector3(0, -0.3, 0.15), post)
	Build.box(reel, Vector3(0.14, 0.14, 0.07), Vector3(0, -0.3, 0.35), paint(GOLD))
	station.changed.connect(reel.turn)
	for mode: String in DYES:
		var bath := Node3D.new()
		var hue: Color = DYES[mode]
		var liquid := TEAL if mode == "clean" else hue
		Build.box(bath, Vector3(2.58, 0.08, 1.29), Vector3(0, 0.79, 0), Mats.tri("snow", liquid.darkened(0.17), 0.23))
		Build.box(bath, Vector3(1.31, 0.92, 0.07), Vector3(0, 2.7, -0.31), cloth(hue, 0.012))
		var panel := _dyed_fabric(mode, hue)
		bath.add_child(panel)
		station.add_variant(mode, bath)
		station.changed.connect(panel.lift)
	var droplets := AmbientLife.splash(Vector3(0, 0.9, 0.32), 1.68)
	droplets.emitting = false
	droplets.one_shot = true
	droplets.preprocess = 0
	droplets.amount = 22
	droplets.explosiveness = 0.92
	root.add_child(droplets)
	station.changed.connect(func(mode: String) -> void:
		var spray := droplets.process_material as ParticleProcessMaterial
		spray.color = Color.WHITE if mode == "clean" else (DYES[mode] as Color).lightened(0.24)
		droplets.restart())
	return root


## 洗白時留青菱紋。火、雷、冰各有獨立的防染紋，從遠處也可看形狀分辨。
static func _dyed_fabric(mode: String, hue: Color) -> DipCloth:
	var root := DipCloth.new()
	var trim := cloth(INDIGO if mode in ["clean", "gold"] else CREAM, 0.012)
	Build.box(root, Vector3(1.31, 2.46, 0.07), Vector3(0, 1.95, -0.25), cloth(hue, 0.012))
	for y: float in [1.27, 2.89]:
		Build.box(root, Vector3(1.31, 0.063, 0.08), Vector3(0, y, -0.24), trim)
	match mode:
		"red":
			Build.prism(root, Vector3(0.82, 0.88, 0.07), Vector3(0.04, 2.08, -0.18), trim, Vector3(0, 0, -12))
			Build.prism(root, Vector3(0.39, 0.57, 0.07), Vector3(-0.29, 1.98, -0.18), trim, Vector3(0, 0, 26))
			Build.prism(root, Vector3(0.43, 0.51, 0.06), Vector3(0, 1.8, -0.12), cloth(SAFFRON))
		"gold":
			for side: int in [-1, 1]:
				Build.box(root, Vector3(0.21, 0.62, 0.06), Vector3(0, 2.08 + side * 0.24, -0.18), trim, Vector3(0, 0, -31))
			Build.box(root, Vector3(0.54, 0.16, 0.06), Vector3(0, 2.08, -0.17), trim)
		"indigo":
			for i in 3:
				Build.box(root, Vector3(0.125, 1.08, 0.07), Vector3(0, 2.08, -0.18), trim, Vector3(0, 0, 60 * i))
			Build.box(root, Vector3(0.31, 0.31, 0.06), Vector3(0, 2.08, -0.12), cloth(Color("#67e4ef")), Vector3(0, 0, 45))
		_:
			Build.box(root, Vector3(0.68, 0.68, 0.07), Vector3(0, 2.08, -0.18), trim, Vector3(0, 0, 45))
			Build.box(root, Vector3(0.41, 0.41, 0.06), Vector3(0, 2.08, -0.12), cloth(CREAM), Vector3(0, 0, 45))
	return root


## 靛、茜、黃三口調色盆各有蘸料棒。臺背放前一批留樣和乾燥顏料。
static func mixing_table() -> Node3D:
	var root := Node3D.new()
	var rail := _wood(WOOD_DARK)
	var brass := Mats.metal(BRONZE)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.16, 2.18, 0.18), Vector3(side * 1.42, 1.09, -0.58), rail)
		Build.box(root, Vector3(0.24, 0.19, 1.5), Vector3(side * 1.42, 0.1, 0), rail)
		Build.box(root, Vector3(0.2, 0.87, 0.2), Vector3(side * 1.42, 0.44, 0.57), _wood())
	Build.box(root, Vector3(3.23, 0.14, 1.44), Vector3(0, 0.73, 0), _wood())
	Build.box(root, Vector3(3.18, 0.12, 0.47), Vector3(0, 1.9, -0.58), _wood())
	Build.box(root, Vector3(2.86, 0.56, 0.17), Vector3(0, 0.4, 0.47), rail)
	for i in 3:
		var x := float(i - 1)
		var tone: Color = [INDIGO, MADDER, SAFFRON][i]
		Build.box(root, Vector3(0.9, 0.43, 0.06), Vector3(x, 0.42, 0.58), _wood())
		Build.box(root, Vector3(0.23, 0.07, 0.12), Vector3(x, 0.43, 0.64), brass)
		var pos := Vector3(x, 0.82, 0.14)
		for j in 8:
			var a := j * PI / 4
			var rim := Vector3(sin(a), 0, cos(a)) * 0.41 + pos
			var rot := Vector3(0, 45 * j, 0)
			Build.box(root, Vector3(0.37, 0.49, 0.065), rim + Vector3.UP * 0.23, paint(PATINA), rot)
			for y: float in [0.06, 0.465]:
				Build.box(root, Vector3(0.38, 0.07, 0.085), rim + Vector3.UP * y, brass, rot)
		for j in 4:
			Build.box(root, Vector3(0.77, 0.08, 0.44), pos + Vector3.UP * (0.39 - j * 0.002), paint(tone), Vector3(0, 45 * j, 0))
		Build.box(root, Vector3(0.061, 0.88, 0.07), pos + Vector3(0.27 * x, 0.62, 0.02), _wood(), Vector3(-15, 0, -21 * x))
		for j in 3:
			_jar(root, Vector3(x + (j - 1) * 0.31, 1.96, -0.54), tone.lightened(j * 0.16), 0.27 + 0.07 * ((j + i) % 3))
	Build.collider(root, Vector3(3, 1.8, 1.37), Vector3(0, 0.9, 0))
	return root


static func _jar(root: Node3D, p: Vector3, color: Color, height: float) -> void:
	Build.box(root, Vector3(0.26, height, 0.24), p + Vector3.UP * height * 0.5, paint(color))
	Build.box(root, Vector3(0.15, 0.11, 0.15), p + Vector3.UP * (height + 0.05), paint(color))
	Build.box(root, Vector3(0.18, 0.068, 0.18), p + Vector3.UP * (height + 0.121), _wood())
	Build.box(root, Vector3(0.27, 0.036, 0.25), p + Vector3.UP * height, paint(SANDSTONE))
	Build.box(root, Vector3(0.16, 0.11, 0.02), p + Vector3(0, height * 0.45, 0.13), paint(CREAM))
	Build.box(root, Vector3(0.102, 0.023, 0.02), p + Vector3(0, height * 0.45, 0.145), paint(color))


static func stock() -> Node3D:
	var root := Node3D.new()
	Build.box(root, Vector3(1.26, 0.09, 0.58), Vector3.ZERO, _wood())
	for i in 4:
		_jar(root, Vector3((i - 1.5) * 0.295, 0.045, 0), [MADDER, TEAL, INDIGO, SAFFRON][i], 0.36 + 0.14 * (i % 3))
	return root


static func bolts() -> Node3D:
	var root := Node3D.new()
	Build.box(root, Vector3(2.22, 0.4, 1.07), Vector3(0, 0.2, 0), _wood())
	var dyes := [TEAL, CREAM, MADDER, SAFFRON, INDIGO]
	for i in 5:
		var x := (i - 2) * 0.39
		var h := 0.7 + (i * 3 % 5) * 0.13
		Build.box(root, Vector3(0.36, h, 0.44), Vector3(x, 0.33 + h * 0.5, 0), paint(dyes[i]))
		Build.box(root, Vector3(0.19, 0.06, 0.23), Vector3(x, h + 0.33, 0), _wood(WOOD_DARK))
		Build.box(root, Vector3(0.38, 0.08, 0.46), Vector3(x, 0.53 + h * 0.39, 0), paint(GOLD))
	Build.collider(root, Vector3(2.24, 1.45, 1.07), Vector3(0, 0.73, 0))
	return root
