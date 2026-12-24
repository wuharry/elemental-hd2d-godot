extends SpellFx
## 只由 capture_study.gd 裝入。借用 00GameDevs #08 的分岔層次、#05/#103 的收束感，
## #16 的聚攏與破碎節奏。用本作自己的幾何、元素色與施放時序重新編排。
const ICE_TAKE := "res://tools/vfx_lab/frostfall.json"
const BURSTS := 3
var _ice := MultiMesh.new()
var _poses: Array = []
var _events: Array[Dictionary] = []
var _fps := 24.0
var _clock := 0.0


func _ready() -> void:
	super._ready()
	# 這裡研究的是像素風的雷電與電漿，不走寫實柔邊層。
	soft_elements.clear()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ICE_TAKE))
	_fps = float(data.fps)
	var shape := PrismMesh.new()
	shape.size = Vector3(data.size[0], data.size[1], data.size[2])
	for frame: Array in data.frames:
		var poses: Array[Transform3D] = []
		for p: Array in frame:
			var q := Quaternion(p[3], p[4], p[5], p[6]).normalized()
			poses.append(Transform3D(Basis(q), Vector3(p[0], p[1], p[2])))
		_poses.append(poses)
	_ice.transform_format = MultiMesh.TRANSFORM_3D
	_ice.mesh = shape
	_ice.instance_count = BURSTS * _poses[0].size()
	_ice.visible_instance_count = 0
	_add_instance("IceSplinters", _ice, Mats.altar_ice(shape.size))


func _process(delta: float) -> void:
	super._process(delta)
	if _events.is_empty():
		return
	_clock += delta
	var count := 0
	for i in range(_events.size() - 1, -1, -1):
		var burst := _events[i]
		var frame := int((_clock - burst.at) * _fps)
		if frame >= _poses.size():
			_events.remove_at(i)
			continue
		for pose: Transform3D in _poses[frame]:
			var world_pose: Transform3D = burst.transform * pose
			if world_pose.origin.y < 0.1:
				continue
			_ice.set_instance_transform(count, world_pose)
			count += 1
	_ice.visible_instance_count = count


func impact(e: int, at: Vector3, power := 1.0) -> void:
	if e == Elements.Type.LIGHTNING or e == Elements.Type.PLASMA:
		_contact(e, at, power)
		return
	if e != Elements.Type.ICE or power < 0.55 or _poses.is_empty():
		super.impact(e, at, power)
		return
	# 少量真實碎片取代大圈震波和滿屏粒子，低威力飛至盡頭不做命中動作。
	if _events.size() >= BURSTS:
		_events.pop_front()
	_events.append({"at": _clock, "transform": Transform3D(Basis(Vector3.UP, _r(-PI, PI)), at)})
	var pal := palette(e)
	var core := hdr(pal[1], 2.8)
	var edge := hdr(pal[0], 1.1)
	flash(at, pal[0], 2.4 * power, 3.3, 0.19)
	emit(Shape.FB_FROST, at, Vector3.ZERO, 0.23, 15, 34, core, edge)
	emit(Shape.STAR, at, Vector3.ZERO, 0.13, 28, 6, core, edge)
	for i in 13:
		var d := _sphere()
		emit(Shape.SHARD if i % 3 == 0 else Shape.SNOW, at + d * 0.14,
			d * _r(1.2, 3.5) + Vector3.UP * 1.1, _r(0.27, 0.65), 6, 1, core, edge, 6.2, 1.2, true)
	for i in 3:
		emit(Shape.FB_SMOKE, at + _disc(0.18), _disc(1.4), 0.45, 10, 21, hdr(pal[1], 0.8), hdr(pal[0], 0.3))


func _contact(e: int, at: Vector3, power: float) -> void:
	var pal := palette(e)
	var hot := hdr(pal[1], 2.5)
	var mid := hdr(pal[0], 1.4)
	var trail := hdr(Color("#ff772a"), 1.6) if e == Elements.Type.PLASMA else mid
	flash(at, pal[0], 2.2 * power, 2.6, 0.21)
	warp(Warp.SHOCK, at, Vector3.ZERO, 0.16, 12, 42 * power, power * 0.65)
	emit(Shape.STAR, at, Vector3.ZERO, 0.11, 17 * power, 3, hot, mid)
	emit(Shape.FB_SPARK, at, Vector3.ZERO, 0.22, 11, 31 * power, mid, mid.darkened(0.5))
	for i in 12:
		var ray := _sphere()
		emit(Shape.STREAK if i % 2 == 0 else Shape.DOT, at + ray * 0.1, ray * _r(3.1, 6.7) * power,
			_r(0.14, 0.31), 12 if i % 2 == 0 else 3, 1, hot if i % 3 == 0 else trail, mid, 5.0, 1.0, true)


func _strike(e: int, start: Vector3, end: Vector3, index: int) -> void:
	if e != Elements.Type.LIGHTNING and e != Elements.Type.PLASMA:
		super._strike(e, start, end, index)
		return
	var span := end - start
	var length := span.length()
	if length < 0.05:
		return
	var dir := span / length
	var side := dir.cross(Vector3.UP)
	side = Vector3.RIGHT if side.length_squared() < 0.001 else side.normalized()
	var up := side.cross(dir)
	var pal := palette(e)
	var core := hdr(pal[1], 3.1)
	var edge := hdr(pal[0], 1.65)
	if e == Elements.Type.PLASMA:
		_plasma(start, end, side, up, index, core, edge)
		return
	# 每次回擊在同一個大折點附近跳動。兩端的偏移量嚴格歸零。
	var strength := 1.0 / (1.0 + index * 0.39)
	var reach := minf(1.0, length / 3.0)
	var steps := clampi(ceili(length * 3.2), 2, 23)
	var prev := start
	for k in range(1, steps + 1):
		var t := float(k) / steps
		var node := start.lerp(end, t)
		if k < steps:
			var wave := sin(13.0 * t + 0.3 * index) * 0.34 + _r(-0.19, 0.19)
			var rise := sin(18.0 * t) * 0.21 + _r(-0.15, 0.15)
			node += (side * wave + up * rise) * sin(PI * t) * reach
		var tint := edge.lerp(core, 0.55 if index == 0 else 0.16)
		segment(prev, node, (0.074 + 0.044 * (1.0 - t)) * strength, tint, edge, 0.129)
		if length > 1.7 and k % 6 == 3 and k < steps - 1 and index < 3:
			var s := 1.0 if (k + index) % 4 < 2 else -1.0
			var fork := (side * s * 0.67 - up * s * _r(0.38, 0.82)) * reach
			var tip := node + fork + dir * minf(length * (1.0 - t) * 0.7, 0.62)
			var joint := node.lerp(tip, 0.48) + up * _r(-0.19, 0.23) - dir * 0.11
			segment(node, joint, 0.052 * strength, core, edge, 0.105)
			segment(joint, tip, 0.031 * strength, edge, edge.darkened(0.48), 0.093)
			emit(Shape.DOT, tip, fork * 1.4, 0.2, 3, 1, core, edge, 3.0)
		prev = node


func _plasma(start: Vector3, end: Vector3, side: Vector3, up: Vector3, index: int, core: Color, edge: Color) -> void:
	var length := start.distance_to(end)
	var dir := start.direction_to(end)
	var fire := hdr(Color("#ff8b31"), 2.3)
	var lightning := hdr(palette(Elements.Type.LIGHTNING)[0], 2.5)
	# 穿透沿原射線。火與雷在外層交叉，再收成一條電漿亮芯。
	segment(start, end, 0.137 - index * 0.030, core.lerp(edge, 0.36), edge, 0.155)
	var steps := clampi(ceili(length * 1.85), 3, 12)
	var width := minf(0.34, length * 0.07) * (1.0 - 0.18 * index)
	var prev := start
	for k in range(1, steps + 1):
		var t := float(k) / steps
		var phase := t * minf(10.0, length * 2.3) - index * 1.6
		var radial := side * cos(phase) + up * sin(phase)
		var axis := start.lerp(end, t)
		var p := axis + radial * width * sin(PI * t)
		var color := lightning if index % 2 == 1 else fire
		segment(prev, p, 0.061, color, color * 0.58, 0.098)
		if k % 3 == 1 and k < steps:
			emit(Shape.STREAK, axis - (p - axis), dir * 3.1 - radial * 0.8,
				0.15, 11, 1, fire if index % 2 == 1 else lightning, edge, 0.0, 2.0, true)
		prev = p
