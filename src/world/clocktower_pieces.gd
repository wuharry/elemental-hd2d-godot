extends TownPieces
## 鐘塔的銅製儀器。輪輻、黃道和鐘圈用同一組分段方條，站在橋邊也能認出塔上的雙針。

const Station := preload("res://src/world/shop_station.gd")
const Spin := preload("res://src/world/spin.gd")
const INDIGO := Color("#263257")
const BRASS := Color("#dda655")
const GILT := Color("#ffe095")
const VERDIGRIS := Color("#377777")
const NIGHT := Color("#151b35")


static func side_door() -> Node3D:
	var root := Node3D.new()
	var wood := _wood(TIMBER)
	Build.box(root, Vector3(1.29, 1.66, 0.16), Vector3(0, 0.83, 0), wood)
	Build.quad(root, Vector2(1, 1.5), Vector3(0, 0.75, 0.09), Mats.quad("door"))
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.13, 1.65, 0.24), Vector3(side * 0.57, 0.82, 0.06), paint(SANDSTONE))
		Build.box(root, Vector3(0.16, 0.15, 0.16), Vector3(side * 0.55, 1.7, 0.16), Mats.lamp_glow())
	Build.box(root, Vector3(1.73, 0.15, 0.43), Vector3(0, 1.88, 0.08), wood)
	Build.box(root, Vector3(0.53, 0.53, 0.14), Vector3(0, 1.84, 0.27), paint(INDIGO), Vector3(0, 0, 45))
	_star(root, Vector3(0, 1.84, 0.36), 0.43, Mats.lamp_glow())
	var light: Dictionary = TimeOfDay.PRESETS.inn_door
	Build.warm_light(root, Vector3(0, 1.67, 0.64), light.energy, light.range)
	return root


static func _star(root: Node3D, at: Vector3, size: float, mat: Material) -> void:
	Build.box(root, Vector3(0.19, 1.0, 0.13) * size, at, mat)
	Build.box(root, Vector3(0.83, 0.19, 0.14) * size, at, mat)
	Build.box(root, Vector3(0.42, 0.42, 0.16) * size, at, mat, Vector3(0, 0, 45))


## 環面在本地 XZ，外框沿半徑切成短弦。
static func _ring(radius: float, width: float, count: int, mat: Material) -> Node3D:
	var root := Node3D.new()
	var chord := 2.0 * (radius + width * 0.5) * tan(PI / count)
	for i in count:
		var a := i * TAU / count
		var p := Vector3(cos(a), 0, -sin(a)) * radius
		Build.box(root, Vector3(width, width + 0.004 * (i % 2), chord), p, mat, Vector3(0, rad_to_deg(a), 0))
	return root


## 短石柱承拱，柱身凹槽嵌黃銅，柱頭與柱腳用同一組反向的退台。
static func _pier(root: Node3D, x: float, h: float) -> void:
	var stone := Mats.tri("stone_wall", Color("#bfbed2"))
	var pale := Mats.tri("flagstone", Color("#f1e2c9"))
	Build.box(root, Vector3(0.38, h, 0.45), Vector3(x, h * 0.5, 0), stone)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.11, h - 0.59, 0.14), Vector3(x + side * 0.133, h * 0.5, 0.25), pale)
		var y := 0.0 if side > 0 else h
		for i in 3:
			var w := 0.66 - i * 0.09
			Build.box(root, Vector3(w, 0.14, w), Vector3(x, y + side * (i + 0.5) * 0.14, 0.08),
				paint(BRASS) if i == 1 else pale)
	Build.box(root, Vector3(0.065, h - 0.55, 0.08), Vector3(x, h * 0.5, 0.24), paint(BRASS))
	Build.box(root, Vector3(0.32, 0.32, 0.11), Vector3(x, 0.74, 0.32), paint(VERDIGRIS), Vector3(0, 0, 45))
	_star(root, Vector3(x, 0.74, 0.39), 0.31, paint(GILT))


## 鐘樓銅索跨過兩側高窗，鬆垂處掛星墜。兩端固定在梁上。
static func star_chain() -> Node3D:
	var root := Node3D.new()
	var brass := paint(BRASS)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.13, 0.12, 0.79), Vector3(side * 1.41, 0, -0.33), _wood(TIMBER))
		Build.box(root, Vector3(0.15, 0.15, 0.13), Vector3(side * 1.41, 0, 0), brass, Vector3(0, 0, 45))
	var prev := Vector3(-1.41, 0, 0)
	for i in range(1, 21):
		var t := i / 20.0
		var p := Vector3(2.82 * t - 1.41, -3.1 * t * (1.0 - t), 0)
		var link := p - prev
		Build.box(root, Vector3(link.length() + 0.007, 0.09 if i % 2 else 0.04, 0.05),
			(p + prev) * 0.5, brass, Vector3(0, 0, rad_to_deg(atan2(link.y, link.x))))
		prev = p
	for i in range(-1, 2):
		var h := 0.4 if i == 0 else 0.2
		var hook := Vector3(i * 0.564, -0.775 + abs(i) * 0.124, 0)
		Build.box(root, Vector3(0.033, h, 0.033), hook + Vector3.DOWN * h * 0.5, brass)
		_star(root, hook + Vector3.DOWN * h, h, Mats.emissive(Color("#92dfff"), 0.87))
	return root


## 星圖的折線在牆上、羊皮紙上相同，保留幾顆亮星作方位記號。
static func _constellation(root: Node3D, at: Vector3, span: float, ink: Material, stars: Material) -> void:
	var prev := at
	for i in 7:
		var point := at + Vector3(i / 6.0 - 0.5, 0.21 * cos(i * 1.47), 0) * span
		if i:
			var line := point - prev
			Build.box(root, Vector3(line.length(), 0.014 * span, 0.012), (prev + point) * 0.5, ink,
				Vector3(0, 0, rad_to_deg(atan2(line.y, line.x))))
		_star(root, point + Vector3.BACK * 0.013, span * (0.15 if i % 3 == 0 else 0.087), stars)
		prev = point


static func clock_face() -> Node3D:
	var root := Node3D.new()
	var trim := paint(BRASS)
	var ink := paint(INDIGO)
	var stone := Mats.tri("stone_wall", Color("#8d8ba7"))
	Build.box(root, Vector3(3.58, 4.17, 0.17), Vector3(0, 2.08, -0.06), stone)
	for side: int in [-1, 1]:
		_pier(root, 1.82 * side, 2.41)
	# 楔石拱與鐘圈同心，嵌銅邊。
	for i in range(-6, 7):
		var a := i * PI / 13
		var spoke := Vector3(sin(a), cos(a), 0)
		var center := Vector3(0, 2.25, 0.13)
		var angle := Vector3(0, 0, -rad_to_deg(a))
		Build.box(root, Vector3(0.45, 0.35, 0.39), center + spoke * 1.9, stone, angle)
		Build.box(root, Vector3(0.43, 0.064, 0.41), center + spoke * 1.77, trim, angle)
		if i % 3 == 0:
			Build.box(root, Vector3(0.25, 0.43, 0.45), center + spoke * 1.95, paint(VERDIGRIS), angle)
			_star(root, center + spoke * 1.95 + Vector3.BACK * 0.25, 0.25, paint(GILT))
	Build.box(root, Vector3(3.46, 0.29, 0.56), Vector3(0, 0.15, 0.08), stone)
	Build.box(root, Vector3(3.45, 0.07, 0.58), Vector3(0, 0.31, 0.09), trim)
	for i in range(-6, 7):
		if abs(i) < 3:
			continue
		var h := 0.13 + 0.047 * ((i + 6) % 4)
		Build.box(root, Vector3(0.1, h, 0.1), Vector3(i * 0.217, 0.34 + h * 0.5, 0.26), paint(CREAM))
		Build.box(root, Vector3(0.045, 0.09, 0.045), Vector3(i * 0.217, 0.38 + h, 0.26), Mats.emissive(Color("#ffc060"), 4.0))
	Build.collider(root, Vector3(3.81, 4.1, 0.49), Vector3(0, 2.05, 0))
	var dial := Node3D.new()
	dial.position = Vector3(0, 2.25, 0.18)
	dial.rotation_degrees.x = 90.0
	root.add_child(dial)
	for i in 4:
		var turn := Vector3(0, i * 22.5, 0)
		Build.box(dial, Vector3(2.32, 0.18, 2.32), Vector3(0, 0.004 * i, 0), ink, turn)
		Build.box(dial, Vector3(1.97, 0.15, 1.97), Vector3(0, 0.08 + 0.004 * i, 0), Mats.emissive(Color("#ddbc88"), 0.34), turn)
	dial.add_child(_ring(1.58, 0.24, 24, trim))
	var rim := _ring(1.3, 0.07, 24, paint(GILT))
	rim.position.y = 0.13
	dial.add_child(rim)
	var chapter := _ring(0.76, 0.035, 24, paint(VERDIGRIS))
	chapter.position.y = 0.18
	dial.add_child(chapter)
	for i in 8:
		var a := i * TAU / 8
		Build.prism(dial, Vector3(0.19, 0.6, 0.024), Vector3(sin(a) * 0.34, 0.184, -cos(a) * 0.34),
			paint(BRASS), Vector3(-90, -45 * i, 0))
	for i in 48:
		var a := i * TAU / 48
		Build.box(dial, Vector3(0.043, 0.031, 0.14 if i % 4 == 0 else 0.065),
			Vector3(sin(a) * 1.17, 0.186, -cos(a) * 1.17), ink, Vector3(0, -7.5 * i, 0))
	for i in 12:
		var a := TAU * i / 12
		var at := Vector3(sin(a), 0, -cos(a))
		Build.box(dial, Vector3(0.12 if i % 3 == 0 else 0.07, 0.06, 0.21),
			at * 0.93 + Vector3.UP * 0.19, ink, Vector3(0, -30 * i, 0))
		Build.box(dial, Vector3(0.12, 0.085, 0.12), at * 1.57 + Vector3.UP * 0.14, ink, Vector3(0, 45 - 30 * i, 0))
	# 複現廣場錶面的雙針角度，外圈顯示星位。
	for angle: float in [-60, 48]:
		var hand := Node3D.new()
		dial.add_child(hand)
		hand.rotation_degrees.y = -angle
		var length := 0.7 if angle < 0 else 1.14
		Build.box(hand, Vector3(0.10, 0.06, length), Vector3(0, 0.23, -length * 0.5), ink)
		Build.box(hand, Vector3(0.16, 0.07, 0.16), Vector3(0, 0.23, -length), ink, Vector3(0, 45, 0))
	Build.box(dial, Vector3(0.24, 0.14, 0.24), Vector3(0, 0.28, 0), trim, Vector3(0, 45, 0))
	return root


static func counterweights() -> Node3D:
	var root := Node3D.new()
	var wood := _wood(TIMBER)
	var brass := paint(BRASS)
	for end: int in [-1, 1]:
		var x := end * 1.33
		_pier(root, x, 4.05)
		var chain := SetPieces.chain(2.79 + end * 0.49)
		chain.position = Vector3(x, 4.0, 0.41)
		root.add_child(chain)
		var h := 1.08 - end * 0.49
		Build.box(root, Vector3(0.34, 0.78, 0.34), Vector3(x, h, 0.41), brass)
		for side: int in [-1, 1]:
			Build.box(root, Vector3(0.42, 0.08, 0.42), Vector3(x, h + side * 0.29, 0.41), paint(INDIGO))
	Build.box(root, Vector3(3.17, 0.26, 0.85), Vector3(0, 4.07, 0.18), wood)
	Build.box(root, Vector3(2.84, 3.94, 0.24), Vector3(0, 2.0, 0), paint(NIGHT))
	_constellation(root, Vector3(0.57, 3.41, 0.15), 1.03, brass, paint(GILT))
	_constellation(root, Vector3(-0.52, 0.54, 0.15), 1.1, brass, paint(GILT))
	for x: float in [-1.32, 1.32]:
		Build.box(root, Vector3(0.4, 0.34, 0.23), Vector3(x, 4.07, 0.58), brass)
		Build.box(root, Vector3(0.19, 0.19, 0.28), Vector3(x, 4.07, 0.58), paint(VERDIGRIS), Vector3(0, 0, 45))
	Build.collider(root, Vector3(3.0, 4.0, 0.82), Vector3(0, 2.0, 0.21))
	# 12 齒與 8 齒共用齒距，角速度成反比，互相接觸的位置錯開半齒。
	for large: bool in [true, false]:
		var count := 12 if large else 8
		var radius := count * 0.092
		var wheel := Spin.new()
		wheel.speed = (-1.0 if large else 1.0) * 2.4 / count
		wheel.position = Vector3(-0.5, 2.78, 0.36) if large else Vector3(0.604, 1.308, 0.36)
		wheel.rotation.x = PI * 0.5
		wheel.rotate_object_local(Vector3.UP, atan2(-0.8, 0.6) + (0.0 if large else PI / count))
		root.add_child(wheel)
		var metal := brass if large else paint(GILT)
		wheel.add_child(_ring(radius - 0.17, 0.14, count, metal))
		for i in count:
			var a := i * TAU / count
			var at := Vector3(cos(a), 0, -sin(a))
			Build.box(wheel, Vector3(0.19, 0.12, 0.22), at * (radius - 0.01), metal, Vector3(0, rad_to_deg(a), 0))
			if i % 2 == 0:
				Build.box(wheel, Vector3(radius - 0.18, 0.11, 0.09), at * (radius - 0.18) * 0.5, metal, Vector3(0, rad_to_deg(a), 0))
		Build.box(root, Vector3(0.33, 0.33, 0.63), wheel.position, paint(GILT), Vector3(0, 0, 45))
		Build.box(root, Vector3(0.19, 0.19, 0.67), wheel.position, wood)
	var lamp := seed_lantern(0.87)
	lamp.position = Vector3(-0.56, 0.91, 0.78)
	Build.box(root, Vector3(0.15, 0.17, 0.74), Vector3(-0.56, 1.18, 0.42), brass)
	root.add_child(lamp)
	return root


static func star_floor() -> Node3D:
	var floor_map := Node3D.new()
	var trim := paint(BRASS)
	for i in 2:
		Build.box(floor_map, Vector3(4.46, 0.022, 4.46), Vector3(0, 0.006 * i, 0), paint(INDIGO), Vector3(0, i * 45, 0))
	for radius: float in [1.67, 2.02, 2.13]:
		var circle := _ring(radius, 0.043, 24, trim)
		circle.position.y = 0.007
		floor_map.add_child(circle)
	for i in 16:
		var arm := Node3D.new()
		arm.rotation.y = TAU * i / 16
		floor_map.add_child(arm)
		Build.box(arm, Vector3(0.12, 0.012, 0.12), Vector3(0, 0.03, 1.84), trim, Vector3(0, 45, 0))
		if i % 2 == 0:
			for side: int in [-1, 1]:
				Build.box(arm, Vector3(0.058, 0.012, 1.22), Vector3(side * 0.11, 0.038, 1.0), trim, Vector3(0, -side * 10, 0))
	return floor_map


## 兩圈傾角不同的黃道同軸運轉，施法只改儀座，不碰世界時鐘。
static func orrery() -> Node3D:
	var root := Node3D.new()
	var brass := paint(BRASS)
	var blue := paint(INDIGO)
	for i in 3:
		var size := 1.88 - 0.22 * i
		Build.box(root, Vector3(size, 0.16, size), Vector3(0, 0.08 + i * 0.16, 0), brass if i == 1 else blue)
	for i in 4:
		var p := Vector3(0.69 if i % 2 else -0.69, 0.36, 0.69 if i < 2 else -0.69)
		Build.box(root, Vector3(0.13, 0.26, 0.13), p, paint(GILT))
		Build.box(root, Vector3.ONE * 0.12, p + Vector3.UP * 0.17, paint(VERDIGRIS), Vector3(0, 0, 45))
		var side_panel := Node3D.new()
		side_panel.rotation.y = i * PI * 0.5
		root.add_child(side_panel)
		Build.box(side_panel, Vector3(1.19, 0.21, 0.085), Vector3(0, 0.25, 0.832), paint(VERDIGRIS))
		for j in range(-2, 3):
			Build.box(side_panel, Vector3(0.1, 0.1, 0.033), Vector3(j * 0.22, 0.25, 0.88), paint(GILT), Vector3(0, 0, 45))
	Build.box(root, Vector3(0.86, 0.13, 0.86), Vector3(0, 0.52, 0), brass, Vector3(0, 45, 0))
	Build.box(root, Vector3(0.63, 0.16, 0.63), Vector3(0, 0.53, 0), blue, Vector3(0, 45, 0))
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.11, 1.32, 0.15), Vector3(1.14 * side, 0.92, 0), brass, Vector3(0, 0, -28 * side))
		Build.box(root, Vector3.ONE * 0.21, Vector3(1.43 * side, 1.49, 0), paint(GILT), Vector3(0, 0, 45))
	var source := Vector3(0, 1.61, 0)
	var body := Build.collider(root, Vector3(2.04, 2.45, 1.85), Vector3(0, 1.22, 0))
	var station := Station.attach(root, body, "orrery", source, 1.14, {
		Elements.Type.FIRE: "idle", Elements.Type.LIGHTNING: "spin",
		Elements.Type.ICE: "frost", Elements.Type.WATER: "tide",
	}, "idle")
	var pivot := Spin.new()
	pivot.position = source
	station.add_child(pivot)
	for i in 2:
		var orbit := _ring(1.19 - i * 0.27, 0.063, 12, paint(GILT if i == 0 else BRASS))
		orbit.rotation_degrees.x = 32 if i == 0 else -58
		pivot.add_child(orbit)
		var at := Vector3(1.19, 0, 0) if i == 0 else Vector3(0, 0, 0.92)
		Build.box(orbit, Vector3.ONE * 0.24, at, Mats.emissive(Color("#ffce76") if i == 0 else Color("#8adbff"), 1.35), Vector3(22, 27, 45))
	var light := OmniLight3D.new()
	light.position = source + Vector3(0, 0.1, 0.3)
	light.light_energy = TimeOfDay.PRESETS.orrery.energy
	light.omni_range = TimeOfDay.PRESETS.orrery.range
	light.light_volumetric_fog_energy = 0
	light.add_to_group("magic_lights")
	station.add_child(light)
	var modes := {
		"idle": [Elements.Type.LIGHT, 0.28], "spin": [Elements.Type.LIGHTNING, 2.4],
		"frost": [Elements.Type.ICE, 0.0], "tide": [Elements.Type.WATER, -0.86],
	}
	for mode: String in modes:
		var variant := Node3D.new()
		var glow := Mats.altar_energy(Elements.color(modes[mode][0]), 1.13)
		_star(variant, source, 1.05, glow)
		match mode:
			"spin":
				var halo := Spin.new()
				halo.position = source
				halo.speed = -1.5
				var spark := Mats.emissive(GILT, 1.65)
				for i in 6:
					var a := TAU * i / 6
					Build.box(halo, Vector3(0.12, 0.39, 0.13), Vector3(cos(a), 0.27 * sin(2 * a), sin(a)) * 1.47, spark, Vector3(0, 0, 35))
				var latitudes := _ring(1.45, 0.04, 12, glow)
				halo.add_child(latitudes)
				variant.add_child(halo)
			"frost":
				for i in 9:
					var a := TAU * i / 9
					var h := 0.73 + 0.23 * (i % 3)
					Build.prism(variant, Vector3(0.27, h, 0.22), Vector3(cos(a), h / 2 + 0.23, sin(a)), glow,
						Vector3(10 * sin(a), 0, -18 * cos(a)))
			"tide":
				for i in 3:
					var wave := _ring(0.95 + 0.19 * i, 0.052, 12, glow)
					wave.position.y = 0.71 - 0.15 * i
					variant.add_child(wave)
		station.add_variant(mode, variant)
	var tune := func(mode: String) -> void:
		pivot.speed = modes[mode][1]
		light.light_color = Elements.color(modes[mode][0])
	station.changed.connect(tune)
	tune.call(station.state)
	return root


static func chart_table() -> Node3D:
	var root := Node3D.new()
	var wood := _wood(WOOD_DARK)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.25, 0.73, 1.03), Vector3(side * 1.16, 0.365, 0), wood)
	Build.box(root, Vector3(3.2, 0.18, 1.19), Vector3(0, 0.82, 0), _wood())
	Build.collider(root, Vector3(3.2, 1.0, 1.2), Vector3(0, 0.5, 0))
	var paper := paint(CREAM)
	Build.box(root, Vector3(1.35, 0.023, 0.89), Vector3(0, 0.922, 0), paper)
	for end: int in [-1, 1]:
		Build.box(root, Vector3(0.11, 0.11, 0.89), Vector3(0.67 * end, 0.97, 0), paper)
	var chart := Node3D.new()
	chart.rotation_degrees.x = -90
	root.add_child(chart)
	_constellation(chart, Vector3(0, 0, 0.944), 1.06, paint(BRASS), paint(INDIGO))
	for i in 3:
		var volume := Node3D.new()
		volume.position = Vector3(1.12, 0.91 + 0.11 * i, -0.34)
		volume.rotation_degrees.y = [5, 13, -7][i]
		root.add_child(volume)
		Build.box(volume, Vector3(0.58, 0.11, 0.33), Vector3(0, 0.055, 0), paint([INDIGO, Color("#a83846"), VERDIGRIS][i]))
		Build.box(volume, Vector3(0.52, 0.061, 0.32), Vector3(0, 0.05, 0.018), paper)
		Build.box(volume, Vector3(0.047, 0.03, 0.3), Vector3(0.16, 0.11, 0), paint(BRASS))
	Build.box(root, Vector3(0.26, 0.25, 0.22), Vector3(1.14, 1.02, 0.2), paint(INDIGO))
	Build.box(root, Vector3(0.06, 0.59, 0.05), Vector3(1.24, 1.33, 0.2), paper, Vector3(0, 0, -32))
	var candles := SetPieces.candles(47)
	candles.position = Vector3(-1.14, 0.91, 0)
	root.add_child(candles)
	return root


static func telescope() -> Node3D:
	var root := Node3D.new()
	for i in 3:
		var leg := Node3D.new()
		leg.rotation.y = TAU * i / 3
		Build.box(leg, Vector3(0.12, 1.77, 0.12), Vector3(0.38, 0.81, 0), _wood(), Vector3(0, 0, 25))
		root.add_child(leg)
	Build.collider(root, Vector3(1.04, 1.85, 1.3), Vector3(0, 0.925, 0))
	Build.box(root, Vector3(0.46, 0.26, 0.44), Vector3(0, 1.61, 0), paint(BRASS))
	var tube := Node3D.new()
	tube.position = Vector3(0, 1.88, 0)
	# 從架心 (4.39, 1.88, 0.64) 對準北牆東側高窗的左下格 (3.59, 3.14, -5)，避開銅索與窗櫺。
	tube.rotation_degrees.x = 12.5
	root.add_child(tube)
	for i in 4:
		var s := 0.5 - i * 0.095
		Build.box(tube, Vector3(s, s, 0.58), Vector3(0, 0, -0.89 + 0.57 * i), paint(INDIGO))
		Build.box(tube, Vector3(s + 0.06, s + 0.06, 0.1), Vector3(0, 0, -1.18 + 0.57 * i), paint(BRASS))
		Build.box(tube, Vector3(s + 0.018, s + 0.018, 0.045), Vector3(0, 0, -1.07 + 0.57 * i), paint(GILT))
	# 測星用的短尋星鏡、調焦旋鈕與兩側俯仰耳軸。
	for z: float in [-0.53, 0.04]:
		Build.box(tube, Vector3(0.064, 0.22, 0.065), Vector3(0, 0.26, z), paint(BRASS))
		Build.box(tube, Vector3(0.17, 0.17, 0.083), Vector3(0, 0.37, z), paint(GILT))
	Build.box(tube, Vector3(0.12, 0.12, 0.86), Vector3(0, 0.37, -0.23), paint(VERDIGRIS))
	Build.box(tube, Vector3(0.67, 0.18, 0.18), Vector3.ZERO, paint(BRASS))
	for side: int in [-1, 1]:
		Build.box(tube, Vector3(0.09, 0.29, 0.29), Vector3(side * 0.33, 0, 0), paint(GILT), Vector3(45, 0, 0))
		Build.box(tube, Vector3(0.13, 0.14, 0.14), Vector3(side * 0.33, 0, 0), paint(VERDIGRIS))
	Build.box(tube, Vector3(0.27, 0.27, 0.2), Vector3(0, 0, 0.98), paint(BRASS))
	Build.box(tube, Vector3(0.15, 0.15, 0.06), Vector3(0, 0, 1.13), Mats.emissive(Color("#74d8fa"), 1.3))
	return root
