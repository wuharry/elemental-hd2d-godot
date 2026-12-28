extends TownPieces
## 月梭裁縫坊。織梭打緯，布上的圖形由織機本身顯示，不更改紙娃娃。
const E := Elements.Type
const PLUM := Color("#643056")
const ROSE := Color("#b84d6e")
const LINEN := Color("#fddca4")
const SILKS := [Color("#e35b68"), Color("#5951a2"), Color("#ffb739"), Color("#35bba9"), Color("#bc6499"), CREAM]
const PATTERNS := {
	"moon": ["....###..", "..###....", ".###.....", ".##....#.", ".##...###", ".##....#.", ".###.....", "..####..#", "....####."],
	"flame": ["....#....", "....##...", "..#.###..", "..#####..", ".#######.", ".###.###.", ".##...##.", "..#...#..", "...###..."],
	"snow": ["....#....", ".#..#..#.", "..#.#.#..", "...###...", "#########", "...###...", "..#.#.#..", ".#..#..#.", "....#...."],
	"bolt": [".....###.", "....###..", "...###...", "..###....", ".#######.", "....###..", "...###...", "..###....", ".##......"],
}


class Shuttle extends Node3D:
	var tween: Tween
	var beater: Node3D

	func weave(_pattern: String) -> void:
		if tween:
			tween.kill()
		tween = create_tween().set_trans(Tween.TRANS_SINE)
		for x: float in [0.94, -0.94, 0.94, -0.94]:
			tween.tween_property(self, "position:x", x, 0.19)
			tween.parallel().tween_property(beater, "position:y", 0.66, 0.11)
			tween.parallel().tween_property(beater, "position:y", 0.51, 0.08).set_delay(0.11)


class Flywheel extends Node3D:
	var winding: Tween

	## 空桌不自行紡線。施法時和織梭一起啟動，打緯結束後靠慣性緩慢停下。
	func wind(_pattern: String) -> void:
		if winding:
			winding.kill()
		winding = create_tween().set_trans(Tween.TRANS_SINE)
		winding.tween_property(self, "rotation:z", rotation.z - TAU, 1.57)


class SampleDress extends Node3D:
	var turn: Tween

	## 樣衣一換，掛架跟著擺動，停回面向門口的位置。
	func show_cut(_mode: String) -> void:
		if not is_visible_in_tree():
			return
		if turn:
			turn.kill()
		turn = create_tween().set_trans(Tween.TRANS_SINE)
		turn.tween_property(self, "rotation:y", -0.28, 0.23)
		turn.tween_property(self, "rotation:y", 0.16, 0.37)
		turn.tween_property(self, "rotation:y", 0.0, 0.29)


static func loom(display_offset: Vector2, wheel: Flywheel) -> Node3D:
	var root := Node3D.new()
	var timber := _wood(WOOD_DARK)
	var brass := paint(GOLD)
	for side: int in [-1, 1]:
		var x := 1.54 * side
		Build.box(root, Vector3(0.25, 3.18, 0.31), Vector3(x, 1.59, -0.08), timber)
		Build.box(root, Vector3(0.41, 0.23, 1.55), Vector3(x, 0.12, 0), timber)
		Build.box(root, Vector3(0.16, 1.27, 0.2), Vector3(x, 0.64, 0.37), _wood(), Vector3(-32, 0, 0))
		for y: float in [0.35, 2.72, 3.14]:
			Build.box(root, Vector3(0.31, 0.09, 0.36), Vector3(x, y, -0.08), brass)
	for y: float in [0.55, 2.95]:
		Build.box(root, Vector3(3.75, 0.19, 0.28), Vector3(0, y, 0), timber)
		Build.box(root, Vector3(2.25, 0.23, 0.32), Vector3(0, y, 0), paint(CREAM))
	for i in 23:
		Build.box(root, Vector3(0.026, 2.3, 0.03), Vector3((i - 11) * 0.114, 1.76, 0.015), paint(CREAM))
	_valance(root)
	for side: int in [-1, 1]:
		for i in 3:
			Build.box(root, Vector3(0.06, 0.93, 0.08), Vector3(side * (1.11 + 0.085 * i), 1.87, 0.12), paint(SILKS[i + 2]))
		Build.box(root, Vector3(0.21, 0.93, 0.63), Vector3(1.5 * side, 0.48, 0.17), _wood())
		Build.box(root, Vector3(0.47, 0.35, 0.35), Vector3(1.54 * side, 0.87, 0.43), brass, Vector3(45, 0, 0))
		Build.box(root, Vector3(0.29, 0.06, 0.66), Vector3(0.42 * side, 0.15, 0.42), _wood(), Vector3(-13, 0, 0))
	Build.box(root, Vector3(3.31, 0.11, 0.47), Vector3(0, 0.86, 0.34), _wood())
	var body := Build.collider(root, Vector3(3.32, 3.18, 1.35), Vector3(0, 1.59, 0))
	var station := ShopStation.attach(root, body, "loom", Vector3(0, 1.57, 0.32), 1.26,
		{E.WATER: "moon", E.FIRE: "flame", E.ICE: "snow", E.LIGHTNING: "bolt"}, "moon")
	for key: String in PATTERNS:
		var tint: Color = {"moon": Color("#663575"), "flame": Color("#b62e28"),
			"snow": Color("#1f7793"), "bolt": Color("#453783")}[key]
		var panel := _tapestry(PATTERNS[key], tint, Color("#ffe354") if key == "bolt" else CREAM)
		var dress := _sample(key, tint)
		dress.position = Vector3(display_offset.x, 0.22, display_offset.y)
		panel.add_child(dress)
		station.add_variant(key, panel)
		station.changed.connect(dress.show_cut)
	var shuttle := Shuttle.new()
	station.add_child(shuttle)
	shuttle.position = Vector3(-0.94, 1.01, 0.39)
	Build.box(shuttle, Vector3(0.8, 0.14, 0.21), Vector3.ZERO, brass)
	Build.box(shuttle, Vector3(0.43, 0.18, 0.22), Vector3.ZERO, paint(Color("#c03e52")))
	shuttle.beater = Node3D.new()
	station.add_child(shuttle.beater)
	shuttle.beater.position = Vector3(0, 0.51, 0.39)
	Build.box(shuttle.beater, Vector3(2.7, 0.14, 0.2), Vector3.ZERO, brass)
	Build.box(shuttle.beater, Vector3(2.39, 0.085, 0.23), Vector3.ZERO, _wood())
	station.changed.connect(shuttle.weave)
	station.changed.connect(wheel.wind)
	var lamp: Dictionary = TimeOfDay.PRESETS.tailor_lamp
	Build.warm_light(root, Vector3(-0.76, 2.3, 1.51), lamp.energy, lamp.range)
	return root


## 海棠色垂幔繫在織機兩端。沿弧線收摺到中央星扣，垂穗隨氣流輕晃。
static func _valance(root: Node3D) -> void:
	var edge := paint(LINEN)
	Build.box(root, Vector3(3.94, 0.14, 0.52), Vector3(0, 3.95, 0.02), _wood(WOOD_DARK))
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.16, 1.22, 0.31), Vector3(1.61 * side, 3.45, -0.14), _wood())
		Build.box(root, Vector3(0.38, 0.08, 0.39), Vector3(1.56 * side, 3.2, -0.08), paint(GOLD))
		for i in 12:
			var t := (i + 0.5) / 12.0
			var length := 0.14 + 0.43 * sin(PI * t)
			var x := 1.88 * side * t
			var z := 0.21 + 0.063 * (i % 2)
			var color := ROSE if i % 3 else PLUM
			Build.box(root, Vector3(0.18, length, 0.23), Vector3(x, 3.97 - length * 0.5, z), paint(color))
			Build.box(root, Vector3(0.18, 0.062, 0.25), Vector3(x, 3.98 - length, z), edge)
			if i % 3 == 1:
				Build.box(root, Vector3(0.049, 0.16, 0.049), Vector3(x, 3.88 - length, z), cloth(LINEN, 0.019))
		for i in 4:
			var x := (1.61 + 0.11 * i) * side
			var length := 1.05 + 0.21 * i
			Build.box(root, Vector3(0.17, length, 0.18), Vector3(x, 3.94 - length * 0.5, 0.1), cloth(PLUM if i % 2 else ROSE, 0.012))
			Build.box(root, Vector3(0.18, 0.07, 0.2), Vector3(x, 4.04 - length, 0.1), cloth(LINEN, 0.012))
		Build.box(root, Vector3(0.54, 0.11, 0.28), Vector3(side * 1.78, 3.29, 0.14), paint(GOLD))
	for i in 2:
		Build.box(root, Vector3(0.36, 0.36, 0.14), Vector3(0, 3.72, 0.39), paint(GOLD), Vector3(0, 0, 45 * i))
	Build.box(root, Vector3(0.22, 0.22, 0.18), Vector3(0, 3.72, 0.43), paint(PLUM), Vector3(0, 0, 45))


static func _tapestry(rows: Array, color: Color, thread: Color) -> Node3D:
	var panel := Node3D.new()
	Build.box(panel, Vector3(2.17, 2.12, 0.04), Vector3(0, 1.72, 0.16), paint(color))
	for x: float in [-0.98, 0.98]:
		Build.box(panel, Vector3(0.06, 2.12, 0.04), Vector3(x, 1.72, 0.19), paint(GOLD))
	# 每一段連續的同色挑線共用一個方塊。
	var yarn := paint(thread)
	for y in rows.size():
		var row: String = rows[y]
		var start := row.find("#")
		while start >= 0:
			var end := (row + ".").find(".", start)
			Build.box(panel, Vector3((end - start) * 0.17, 0.17, 0.04),
				Vector3((start + end - 9) * 0.085, 2.57 - y * 0.17, 0.2), yarn)
			start = row.find("#", end)
	return panel


## 樣衣和織紋同一個開關，換款時不重建底座和碰撞。
static func display_stand() -> Node3D:
	var stand := Node3D.new()
	Build.box(stand, Vector3(1.66, 0.16, 1.38), Vector3(0, 0.08, 0), _wood())
	Build.box(stand, Vector3(1.56, 0.06, 1.28), Vector3(0, 0.19, 0), paint(GOLD))
	Build.box(stand, Vector3(0.13, 2.07, 0.13), Vector3(0, 1.11, 0), _wood())
	Build.box(stand, Vector3(0.28, 0.21, 0.25), Vector3(0, 2.21, 0), paint(GOLD), Vector3(0, 45, 0))
	# 白緞屏風墊出四種樣衣的輪廓，兩側折向內，露出角上的黃銅鉸鏈。
	var gold := paint(GOLD)
	for i in 13:
		var t := (i - 6) / 6.0
		var h := 2.25 + 0.53 * cos(PI * 0.5 * t)
		var p := Vector3(t * 0.79, 0, -0.61 + 0.17 * pow(t, 4.0))
		Build.box(stand, Vector3(0.145, h, 0.072), p + Vector3.UP * h * 0.5, paint(LINEN if i % 2 else SANDSTONE))
		Build.box(stand, Vector3(0.157, 0.11, 0.12), p + Vector3.UP * h, gold)
		if i % 3 == 0:
			Build.box(stand, Vector3(0.083, 0.083, 0.14), p + Vector3.UP * (h - 0.16), paint(PLUM), Vector3(0, 0, 45))
	for side: int in [-1, 1]:
		Build.box(stand, Vector3(0.1, 2.43, 0.12), Vector3(0.86 * side, 1.22, -0.43), _wood())
		for y: float in [0.12, 1.24, 2.39]:
			Build.box(stand, Vector3(0.14, 0.13, 0.16), Vector3(0.86 * side, y, -0.43), gold)
	Build.box(stand, Vector3(0.91, 0.028, 1.3), Vector3(0, 0.219, 0.04), paint(PLUM))
	Build.box(stand, Vector3(0.91, 0.19, 0.039), Vector3(0, 0.135, 0.694), paint(PLUM))
	for i in 5:
		Build.box(stand, Vector3(0.07, 0.07, 0.045), Vector3((i - 2) * 0.153, 0.143, 0.708), gold, Vector3(0, 0, 45))
	Build.collider(stand, Vector3(1.5, 2.24, 1.13), Vector3(0, 1.12, 0))
	return stand


static func _sample(style: String, tint: Color) -> SampleDress:
	var sample := SampleDress.new()
	var silk := cloth(tint, 0.012)
	var gold := paint(GOLD)
	var trim := paint(CREAM if style != "bolt" else Color("#ffd548"))
	Build.box(sample, Vector3(0.72, 0.79, 0.47), Vector3(0, 1.43, 0), silk)
	Build.box(sample, Vector3(0.79, 0.11, 0.55), Vector3(0, 1.11, 0), gold)
	Build.box(sample, Vector3(0.48, 0.16, 0.51), Vector3(0, 1.76, 0), trim)
	Build.box(sample, Vector3(0.14, 0.14, 0.08), Vector3(0, 1.58, 0.27), gold, Vector3(0, 0, 45))
	for side: int in [-1, 1]:
		var angle := Vector3(0, 0, 25 * side)
		Build.box(sample, Vector3(0.082, 0.44, 0.046), Vector3(side * 0.145, 1.53, 0.242), trim, angle)
		Build.box(sample, Vector3(0.099, 0.55, 0.068), Vector3(side * 0.18, 0.91, 0.341), gold, Vector3(0, 0, 17 * side))
		Build.box(sample, Vector3(0.29, 0.59, 0.4), Vector3(0.49 * side, 1.5, 0), silk, angle)
		Build.box(sample, Vector3(0.31, 0.1, 0.44), Vector3(0.61 * side, 1.23, 0), trim, angle)
		if style == "bolt":
			for i in 3:
				Build.box(sample, Vector3(0.15, 0.3 + i * 0.1, 0.47), Vector3(side * (0.36 + i * 0.14), 1.78, 0), trim, -angle)
		elif style == "snow":
			Build.box(sample, Vector3(0.61, 0.27, 0.62), Vector3(side * 0.35, 1.75, 0), trim, -angle)
	var layers := 2 if style == "bolt" else 4
	for i in layers:
		var width := 0.84 + i * (0.25 if style == "flame" else 0.13)
		var y := 0.96 - i * 0.21
		Build.box(sample, Vector3(width, 0.22, 0.58 + i * 0.06), Vector3(0, y, 0), silk)
		if style == "flame" or i == layers - 1:
			Build.box(sample, Vector3(width + 0.04, 0.06, 0.62 + i * 0.06), Vector3(0, y - 0.09, 0), trim)
	return sample


static func mirror() -> Node3D:
	var root := Node3D.new()
	var gold := paint(GOLD)
	var violet := cloth(Color("#762c65"), 0.012)
	var wood := _wood(WOOD_DARK)
	Build.box(root, Vector3(3.58, 0.14, 0.14), Vector3(0, 2.98, 0), gold)
	Build.box(root, Vector3(1.95, 0.14, 0.95), Vector3(0, 0.07, 0.01), wood)
	for side: int in [-1, 1]:
		for j in 4:
			var x := side * (1.04 + j * 0.18)
			Build.box(root, Vector3(0.21, 2.78, 0.16), Vector3(x, 1.56, 0.06 * (j % 2)), violet)
			Build.box(root, Vector3(0.24, 0.1, 0.21), Vector3(x, 1.14 + j * 0.04, 0.09), gold)
		Build.box(root, Vector3(0.18, 2.49, 0.21), Vector3(side * 0.85, 1.38, 0.18), gold)
		Build.box(root, Vector3(0.19, 0.19, 0.21), Vector3(side * 0.85, 2.71, 0.18), Mats.lamp_glow(), Vector3(0, 0, 45))
	Build.box(root, Vector3(1.64, 2.53, 0.15), Vector3(0, 1.41, 0.13), gold)
	Build.box(root, Vector3(1.51, 2.32, 0.07), Vector3(0, 1.43, 0.22), Mats.emissive(Color("#6292ae"), 0.32))
	for y: float in [1.41, 1.73]:
		Build.box(root, Vector3(1.56, 0.11 if y > 1.6 else 0.22, 0.02), Vector3(0, y, 0.27),
			Mats.emissive(Color("#c4e9ef"), 0.85), Vector3(0, 0, 32))
	Build.box(root, Vector3(0.43, 0.43, 0.24), Vector3(0, 2.7, 0.18), gold, Vector3(0, 0, 45))
	Build.collider(root, Vector3(3.44, 2.98, 0.87), Vector3(0, 1.49, 0))
	var lamp: Dictionary = TimeOfDay.PRESETS.tailor_lamp
	Build.warm_light(root, Vector3(0.48, 2.75, 1.23), lamp.energy, lamp.range)
	return root


static func bolt_rack() -> Node3D:
	var rack := Node3D.new()
	var wood := _wood(WOOD_DARK)
	for side: int in [-1, 1]:
		Build.box(rack, Vector3(0.12, 2.37, 0.74), Vector3(0.92 * side, 1.19, 0), wood)
		Build.box(rack, Vector3(0.16, 0.16, 0.84), Vector3(0.92 * side, 0.18, 0), paint(PLUM))
	for shelf in 3:
		var y := shelf * 1.11 + 0.14
		Build.box(rack, Vector3(1.86, 0.1, 0.74), Vector3(0, y, 0), wood)
		if shelf == 2:
			break
		for i in 6:
			var x := (i - 2.5) * 0.28
			var h := 0.9 - 0.05 * ((i + shelf) % 3)
			Build.box(rack, Vector3(0.24, h, 0.43), Vector3(x, y + 0.05 + h * 0.5, 0.08), paint(SILKS[(i + shelf * 2) % 6]))
			Build.box(rack, Vector3(0.25, 0.075, 0.46), Vector3(x, y + 0.31, 0.08), paint(GOLD))
			Build.box(rack, Vector3(0.082, 0.095, 0.08), Vector3(x, y + 0.065 + h, 0.08), paint(LINEN))
			Build.box(rack, Vector3(0.143, 0.12, 0.041), Vector3(x, y + 0.27, 0.33), paint(LINEN), Vector3(0, 0, 5 * i))
	# 收納層塞著沒用完的半捲緞帶，與下層立起來的布匹分開。
	for i in 3:
		for j in 2:
			var p := Vector3((i - 1) * 0.61, 2.5 + j * 0.2, 0)
			Build.box(rack, Vector3(0.57, 0.17, 0.56), p, paint(SILKS[(i + 3 * j + 1) % 6]))
			Build.box(rack, Vector3(0.076, 0.18, 0.57), p + Vector3(0.11, 0, 0), paint(LINEN))
	Build.collider(rack, Vector3(1.96, 2.4, 0.72), Vector3(0, 1.2, 0))
	return rack


static func cutting_table(spinner: Flywheel) -> Node3D:
	var table := Node3D.new()
	var wood := _wood()
	Build.box(table, Vector3(3.22, 0.15, 1.38), Vector3(0, 0.87, 0), wood)
	for x: float in [-1.36, 1.36]:
		Build.box(table, Vector3(0.18, 0.81, 1.17), Vector3(x, 0.405, 0), wood)
	var wheel := _spinning_wheel(spinner)
	wheel.position = Vector3(-0.87, 0.945, -0.36)
	table.add_child(wheel)
	for i in 3:
		_spool(table, Vector3(0.62 + i * 0.36, 0.945, -0.4), SILKS[i])
	var ruler := paint(LINEN)
	Build.box(table, Vector3(1.11, 0.04, 0.12), Vector3(-1.01, 0.97, 0.54), ruler)
	for i in 14:
		Build.box(table, Vector3(0.015, 0.012, 0.08 if i % 3 == 0 else 0.048), Vector3(-1.51 + i * 0.076, 0.997, 0.54), paint(IRON))
	# 裁剪線、開著的剪刀、插了彩頭針的針墊。
	for side: int in [-1, 1]:
		Build.box(table, Vector3(0.55, 0.037, 0.06), Vector3(-0.82, 1.031, 0.19 + side * 0.048), paint(SANDSTONE), Vector3(0, -side * 16, 0))
		Build.box(table, Vector3(0.18, 0.053, 0.13), Vector3(-1.16, 1.033, 0.19 - side * 0.1), paint(GOLD))
		Build.box(table, Vector3(0.091, 0.06, 0.061), Vector3(-1.16, 1.039, 0.19 - side * 0.1), _wood(WOOD_DARK))
	Build.box(table, Vector3(0.33, 0.14, 0.31), Vector3(1.22, 1.01, 0.36), paint(ROSE))
	for i in 3:
		var pin := Vector3(1.13 + 0.097 * i, 1.18 + 0.04 * (i % 2), 0.36)
		Build.box(table, Vector3(0.02, 0.21, 0.02), pin, paint(CREAM))
		Build.box(table, Vector3.ONE * 0.065, pin + Vector3.UP * 0.11, paint(SILKS[i + 1]))
	Build.box(table, Vector3(1.22, 0.05, 1.38), Vector3(0.14, 0.97, 0.025), paint(SILKS[4]))
	Build.box(table, Vector3(1.22, 0.52, 0.05), Vector3(0.14, 0.71, 0.71), cloth(SILKS[4], 0.01))
	for i in 7:
		Build.box(table, Vector3(0.096, 0.02, 0.03), Vector3(-0.38 + i * 0.17, 1.002, 0.54), ruler)
		Build.box(table, Vector3(0.114, 0.11, 0.068), Vector3(-0.38 + i * 0.17, 0.52, 0.72), cloth(LINEN, 0.01), Vector3(0, 0, 45))
	for i in 9:
		var pos := Vector3(1.21 + sin(i * 2.12) * 0.74, 0.017 + i * 0.002, 0.63 + i % 4 * 0.21)
		Build.box(table, Vector3(0.11 + (i % 3) * 0.063, 0.019, 0.19), pos, paint(SILKS[i % 6]), Vector3(0, 37 * i, 0))
	# 熨斗的蒸汽只浮過桌面，保留織機和銅鏡輪廓。
	Build.box(table, Vector3(0.43, 0.19, 0.32), Vector3(0.44, 1.1, 0.13), Mats.metal(IRON))
	Build.box(table, Vector3(0.12, 0.15, 0.11), Vector3(0.55, 1.23, 0.13), wood)
	Build.box(table, Vector3(0.32, 0.07, 0.11), Vector3(0.45, 1.33, 0.13), wood)
	var steam := AmbientLife.smoke(Vector3(0.26, 1.16, 0.13))
	steam.amount = 4
	steam.lifetime = 1.2
	steam.preprocess = 1.2
	var plume := steam.process_material as ParticleProcessMaterial
	plume.scale_min = 0.055
	plume.scale_max = 0.14
	table.add_child(steam)
	Build.collider(table, Vector3(3.22, 1.0, 1.38), Vector3(0, 0.5, 0))
	return table


## 窗邊的木紡輪接著絞紗架。轉輪獨立合批，保留輪輻轉動和木紋。
static func _spinning_wheel(wheel: Flywheel) -> Node3D:
	var root := Node3D.new()
	var wood := _wood(Color("#bb8253"))
	var gold := paint(GOLD)
	Build.box(root, Vector3(1.51, 0.13, 0.51), Vector3(0, 0.06, 0), wood)
	Build.box(root, Vector3(0.14, 1.04, 0.19), Vector3(0, 0.52, -0.12), _wood(WOOD_DARK))
	Build.box(root, Vector3(0.14, 1.51, 0.15), Vector3(0.67, 0.76, -0.15), wood)
	Build.box(root, Vector3(0.38, 0.11, 0.11), Vector3(0.66, 1.57, -0.13), gold)
	Build.box(root, Vector3(0.23, 0.23, 0.36), Vector3(0.67, 1.56, 0), wood)
	Build.box(root, Vector3(0.17, 0.17, 0.28), Vector3(0.67, 1.56, 0.07), paint(CREAM))
	# 紗帶從輪緣繞到紗錠，兩段直線分別貼住輪緣上下切點。
	var yarn := paint(LINEN)
	Build.box(root, Vector3(0.92, 0.026, 0.026), Vector3(0.24, 1.48, 0.104), yarn, Vector3(0, 0, 17))
	Build.box(root, Vector3(0.026, 0.92, 0.026), Vector3(0.69, 1.17, 0.104), yarn, Vector3(0, 0, -9))
	wheel.position = Vector3(0, 0.76, 0.08)
	wheel.add_to_group("mill_rotors")
	root.add_child(wheel)
	var hub := Node3D.new()
	hub.rotation_degrees.x = 90
	wheel.add_child(hub)
	for i in 16:
		var spoke := Node3D.new()
		spoke.rotation.y = TAU * i / 16
		hub.add_child(spoke)
		Build.box(spoke, Vector3(0.111, 0.12, 0.28), Vector3(0.61, 0, 0), wood)
		if i % 2 == 0:
			Build.box(spoke, Vector3(0.61, 0.06, 0.055), Vector3(0.305, 0, 0), _wood(WOOD_DARK))
			Build.box(spoke, Vector3(0.075, 0.06, 0.075), Vector3(0.61, 0.06, 0), gold, Vector3(0, 45, 0))
	Build.box(hub, Vector3(0.21, 0.34, 0.21), Vector3.ZERO, gold)
	return root


## 掛起紙版、布樣、量尺和試縫單。桌邊的刻度尺和樣板可以互相比對。
static func measure_wall() -> Node3D:
	var root := Node3D.new()
	var paper := paint(LINEN)
	var ink := paint(Color("#764139"))
	Build.box(root, Vector3(2.87, 1.36, 0.12), Vector3(0, 1.69, 0), _wood())
	Build.box(root, Vector3(3.1, 0.12, 0.45), Vector3(0, 2.41, 0.13), _wood(WOOD_DARK))
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.14, 1.51, 0.28), Vector3(1.27 * side, 1.7, -0.2), _wood(WOOD_DARK))
		Build.box(root, Vector3(0.14, 0.54, 0.12), Vector3(1.27 * side, 2.18, 0.056), _wood(), Vector3(45, 0, 0))
	for i in 3:
		var x := -0.91 + i * 0.89
		Build.box(root, Vector3(0.74, 1.05, 0.035), Vector3(x, 1.69, 0.08), paper, Vector3(0, 0, i * 5 - 6))
		Build.box(root, Vector3(0.081, 0.081, 0.05), Vector3(x, 2.11, 0.12), ink)
		for side: int in [-1, 1]:
			Build.box(root, Vector3(0.19, 0.39, 0.03), Vector3(x + side * 0.13, 1.77, 0.12), paint(SILKS[i]), Vector3(0, 0, -side * 18))
		for k in 3:
			Build.box(root, Vector3(0.37 - k * 0.04, 0.035, 0.03), Vector3(x, 1.45 - k * 0.08, 0.12), ink)
	for i in 6:
		_spool(root, Vector3((i - 2.5) * 0.41, 2.47, 0.11), SILKS[i])
	return root


static func _spool(root: Node3D, p: Vector3, tone: Color) -> void:
	for h: float in [0.04, 0.38]:
		Build.box(root, Vector3(0.32, 0.07, 0.32), p + Vector3.UP * h, paint(LINEN))
	Build.box(root, Vector3(0.25, 0.3, 0.25), p + Vector3.UP * 0.21, paint(tone))
	Build.box(root, Vector3(0.1, 0.09, 0.1), p + Vector3.UP * 0.42, _wood())


## 兩件試樣分別是短披肩與百褶裙。沿用試衣架的底座與碰撞。
static func side_sample(cape: bool) -> Node3D:
	var root := dress_form(Color("#358f9a") if cape else Color("#aa405b"))
	var trim := paint(LINEN)
	var silk := cloth(Color("#26536d") if cape else Color("#732850"), 0.006)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.52, 0.22, 0.51), Vector3(0.23 * side, 1.22, 0), silk, Vector3(0, 0, -side * 24))
		Build.box(root, Vector3(0.13, 0.11, 0.08), Vector3(0.17 * side, 1.16, 0.27), trim, Vector3(0, 0, 45))
	if cape:
		for i in 3:
			Build.box(root, Vector3(0.62 + i * 0.1, 0.34, 0.16), Vector3(0, 1.03 - 0.23 * i, -0.27), silk)
		Build.box(root, Vector3(0.69, 0.11, 0.62), Vector3(0, 1.47, 0.04), silk)
		Build.box(root, Vector3(0.44, 0.28, 0.41), Vector3(0, 1.65, 0.04), silk)
		Build.box(root, Vector3(0.47, 0.07, 0.44), Vector3(0, 1.55, 0.04), trim)
	else:
		for i in 7:
			Build.box(root, Vector3(0.13, 0.62, 0.56), Vector3((i - 3) * 0.12, 0.51, 0), silk if i % 2 else paint(ROSE), Vector3(0, 0, (i - 3) * 5))
		Build.box(root, Vector3(0.93, 0.054, 0.58), Vector3(0, 0.2, 0), trim)
	return root


static func parcels() -> Node3D:
	var root := Node3D.new()
	for i in 3:
		var pos := Vector3(0.04 * (i % 2), 0.12 + i * 0.25, 0)
		Build.box(root, Vector3(0.86, 0.24, 0.65), pos, paint(SILKS[(i + 3) % 6]))
		Build.box(root, Vector3(0.12, 0.26, 0.68), pos, paint(ROSE))
		Build.box(root, Vector3(0.88, 0.27, 0.12), pos, paint(ROSE))
	return root


static func cushions() -> Node3D:
	var root := Node3D.new()
	for side: int in [-1, 1]:
		var position := Vector3(0.42 * side, 0.07, 0.06)
		Build.box(root, Vector3(0.81, 0.14, 0.48), position, paint(PLUM))
		Build.box(root, Vector3(0.83, 0.04, 0.49), position, paint(GOLD))
		Build.box(root, Vector3(0.4, 0.41, 0.12), position + Vector3(0.17 * side, 0.22, -0.15), paint(ROSE), Vector3(-8, 0, -12 * side))
	return root


## 兩盞燈都有銅罩和擋板，遠離桌上布匹。銅鏡旁的燈掛在牆上，留出取衣通道。
static func wall_sconce() -> Node3D:
	var root := SetPieces.wall_torch()
	var metal := Mats.metal(GOLD)
	Build.box(root, Vector3(0.36, 0.72, 0.09), Vector3(0, 0.16, 0.05), metal)
	Build.box(root, Vector3(0.47, 0.09, 0.47), Vector3(0, 0.35, 0.5), metal)
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			Build.box(root, Vector3(0.039, 0.89, 0.039), Vector3(0.21 * side, 0.77, 0.5 + end * 0.21), metal)
	Build.box(root, Vector3(0.51, 0.08, 0.51), Vector3(0, 1.21, 0.5), metal)
	Build.prism(root, Vector3(0.47, 0.23, 0.45), Vector3(0, 1.36, 0.5), Mats.metal(IRON))
	return root


static func shelf_lamp() -> Node3D:
	var root := SetPieces.candles(22)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.06, 0.076, 0.81), Vector3(0.31 * side, -0.029, -0.1), Mats.metal(GOLD))
		for end: int in [-1, 1]:
			Build.box(root, Vector3(0.044, 0.59, 0.044), Vector3(0.38 * side, 0.29, end * 0.28), paint(GOLD))
		Build.box(root, Vector3(0.8, 0.21, 0.04), Vector3(0, 0.11, side * 0.29), paint(PLUM))
	Build.box(root, Vector3(0.83, 0.061, 0.62), Vector3(0, 0.6, 0), paint(GOLD))
	return root
