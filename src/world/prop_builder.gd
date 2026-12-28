class_name PropBuilder
extends RefCounted
const Water := preload("res://src/world/water_surface.gd")
## 小道具：路燈、柵欄、柴堆、水井、營火、木箱、石頭。全部用方塊堆（BLUEPRINT A3）。

const IRON := Color("#26262c")


static func lamp_post(shadow: bool) -> Node3D:
	var root := Node3D.new()
	var iron := Mats.flat(IRON, 0.6)
	Build.box(root, Vector3(0.3, 0.2, 0.3), Vector3(0, 0.1, 0), Mats.tri("stone_wall"))
	Build.box(root, Vector3(0.1, 2.1, 0.1), Vector3(0, 1.15, 0), iron)
	Build.box(root, Vector3(0.44, 0.07, 0.07), Vector3(0.18, 2.2, 0), iron)
	Build.box(root, Vector3(0.24, 0.28, 0.24), Vector3(0.36, 1.98, 0), Mats.lamp_glow())
	Build.box(root, Vector3(0.32, 0.06, 0.32), Vector3(0.36, 2.15, 0), iron)
	Build.box(root, Vector3(0.28, 0.04, 0.28), Vector3(0.36, 1.82, 0), iron)
	Build.warm_light(root, Vector3(0.36, 1.9, 0), 3.2, 9.5, shadow)
	Build.collider(root, Vector3(0.3, 3.0, 0.3), Vector3(0, 1.5, 0))
	return root


static func fence(length: float) -> Node3D:
	var root := Node3D.new()
	var wood := Mats.tri("planks", Color("#8a6a48"))
	var posts := int(length / 1.5) + 1
	for i in posts:
		var x := -length * 0.5 + i * (length / maxf(posts - 1, 1))
		Build.box(root, Vector3(0.14, 0.8, 0.14), Vector3(x, 0.4, 0), wood)
	Build.box(root, Vector3(length, 0.1, 0.07), Vector3(0, 0.62, 0), wood)
	Build.box(root, Vector3(length, 0.1, 0.07), Vector3(0, 0.32, 0), wood)
	Build.collider(root, Vector3(length, 1.2, 0.2), Vector3(0, 0.6, 0))
	return root


static func log_pile() -> Node3D:
	var root := Node3D.new()
	var bark := Mats.tri("bark")
	var cut := Mats.flat(Color("#c9a26b"))
	for row in 3:
		for i in 4 - row:
			var x := (i - (3 - row) * 0.5) * 0.36
			var y := 0.17 + row * 0.31
			Build.box(root, Vector3(0.32, 0.3, 1.5), Vector3(x, y, 0), bark)
			Build.box(root, Vector3(0.22, 0.2, 1.52), Vector3(x, y, 0), cut)
	Build.box(root, Vector3(0.12, 1.1, 0.12), Vector3(-0.82, 0.55, 0), Mats.tri("planks", Color("#6b4a2e")))
	Build.box(root, Vector3(0.12, 1.1, 0.12), Vector3(0.82, 0.55, 0), Mats.tri("planks", Color("#6b4a2e")))
	Build.collider(root, Vector3(1.8, 1.2, 1.6), Vector3(0, 0.6, 0))
	return root


static func well() -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall")
	var wood := Mats.tri("planks", Color("#6b4a2e"))
	for i in 4:
		var side := Node3D.new()
		side.rotation.y = PI * 0.5 * i
		root.add_child(side)
		Build.box(side, Vector3(1.3, 0.7, 0.26), Vector3(0, 0.35, 0.52), stone)
	Water.add_surface(root, [Rect2(-0.4, -0.4, 0.8, 0.8)], 0.445, 0.05, Water.material())
	Water.share_reflection(root, [Rect2(-0.4, -0.4, 0.8, 0.8)], 0.445)
	Build.box(root, Vector3(0.12, 1.7, 0.12), Vector3(-0.58, 0.85, 0), wood)
	Build.box(root, Vector3(0.12, 1.7, 0.12), Vector3(0.58, 0.85, 0), wood)
	Build.box(root, Vector3(1.4, 0.1, 0.1), Vector3(0, 1.4, 0), wood)
	var roof := Mats.tri("roof", SceneDef.ROOF_BROWN)
	Build.box(root, Vector3(1.7, 0.1, 0.9), Vector3(0, 1.86, 0.34), roof, Vector3(32, 0, 0))
	Build.box(root, Vector3(1.7, 0.1, 0.9), Vector3(0, 1.86, -0.34), roof, Vector3(-32, 0, 0))
	Build.box(root, Vector3(0.26, 0.28, 0.26), Vector3(0.16, 0.95, 0), wood)
	Build.box(root, Vector3(0.04, 0.4, 0.04), Vector3(0.16, 1.2, 0), Mats.flat(Color("#b9a27a")))
	Build.collider(root, Vector3(1.4, 2.0, 1.4), Vector3(0, 1.0, 0))
	return root


static func crate(size: float = 0.8) -> Node3D:
	var root := Node3D.new()
	Build.box(root, Vector3(size, size, size), Vector3(0, size * 0.5, 0), Mats.tri("planks", Color("#a58258")))
	var band := Mats.tri("planks", Color("#6b4a2e"))
	Build.box(root, Vector3(size + 0.04, 0.1, size + 0.04), Vector3(0, 0.08, 0), band)
	Build.box(root, Vector3(size + 0.04, 0.1, size + 0.04), Vector3(0, size - 0.08, 0), band)
	Build.collider(root, Vector3(size, 1.2, size), Vector3(0, 0.6, 0))
	return root


static func barrel() -> Node3D:
	var root := Node3D.new()
	var wood := Mats.tri("planks", Color("#8d6540"))
	var iron := Mats.flat(IRON, 0.5)
	Build.box(root, Vector3(0.62, 0.9, 0.62), Vector3(0, 0.45, 0), wood)
	Build.box(root, Vector3(0.7, 0.5, 0.7), Vector3(0, 0.45, 0), wood)
	Build.box(root, Vector3(0.72, 0.07, 0.72), Vector3(0, 0.24, 0), iron)
	Build.box(root, Vector3(0.72, 0.07, 0.72), Vector3(0, 0.66, 0), iron)
	Build.collider(root, Vector3(0.7, 1.2, 0.7), Vector3(0, 0.6, 0))
	return root


static func rock(rock_seed: int, s: float) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = rock_seed * 49979687
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#c9c4ba"), 0.95, 1.5)
	for i in 2 + rng.randi() % 2:
		var size := Vector3(rng.randf_range(0.4, 0.9), rng.randf_range(0.3, 0.6), rng.randf_range(0.4, 0.8)) * s
		Build.box(root, size, Vector3(rng.randf_range(-0.3, 0.3) * s, size.y * 0.4, rng.randf_range(-0.3, 0.3) * s), stone, Vector3(0, rng.randf() * 90.0, 0))
	return root


## 營火：石圈 + 木柴 + 會閃的光。火焰粒子由 AmbientLife 加（meta "fire" 是火心位置）。
static func campfire() -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("stone_wall", Color("#bdb6aa"))
	for i in 8:
		var a := TAU * i / 8.0
		Build.box(root, Vector3(0.34, 0.24, 0.3), Vector3(cos(a) * 0.72, 0.12, sin(a) * 0.72), stone, Vector3(0, -rad_to_deg(a), 0))
	var bark := Mats.tri("bark", Color("#5a3d2a"))
	Build.box(root, Vector3(0.9, 0.16, 0.16), Vector3(0, 0.14, 0), bark, Vector3(0, 30, 12))
	Build.box(root, Vector3(0.9, 0.16, 0.16), Vector3(0, 0.2, 0), bark, Vector3(0, -40, -10))
	Build.box(root, Vector3(0.8, 0.14, 0.14), Vector3(0, 0.26, 0), bark, Vector3(0, 95, 14))
	Build.box(root, Vector3(0.3, 0.1, 0.3), Vector3(0, 0.1, 0), Mats.emissive(Color("#ff7a1e"), 3.0))
	# 兩段當椅子的原木
	Build.box(root, Vector3(1.5, 0.36, 0.4), Vector3(0.2, 0.18, 1.7), bark, Vector3(0, 8, 0))
	Build.box(root, Vector3(1.4, 0.36, 0.4), Vector3(-1.7, 0.18, 0.1), bark, Vector3(0, 82, 0))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.8, 0)
	light.light_color = Color("#ff9440")
	light.omni_range = 9.0
	light.omni_attenuation = 1.4
	light.shadow_enabled = true
	light.shadow_blur = 2.5
	light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	light.light_volumetric_fog_energy = 0.5
	light.set_script(load("res://src/world/flicker_light.gd"))
	root.add_child(light)
	root.set_meta("fire", Vector3(0, 0.3, 0))
	Build.collider(root, Vector3(1.2, 1.0, 1.2), Vector3(0, 0.5, 0))
	return root


## 池塘：水面 + 一圈石頭與土的岸。
static func pond(rects: Array) -> Node3D:
	var root := Node3D.new()
	Water.add_surface(root, rects, 0.08, 0.1, Water.material())
	Water.add_reflections(root, rects, 0.08)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var rim := Mats.tri("stone_wall", Color("#b8b2a6"), 0.95, 1.4)
	var mud := Mats.tri("dirt")
	var bed_mat := Mats.tri("dirt", Color("#a9aca0"), 0.98)
	var shelf_mat := Mats.tri("dirt", Color("#c8c5aa"), 0.98)
	var outer: Array[Rect2] = []
	var inner: Array[Rect2] = []
	for rect: Rect2 in rects:
		outer.append(rect.grow(0.25))
		if rect.grow(-0.375).has_area():
			inner.append(rect.grow(-0.375))
	# 岸邊泥土只留在水域外；池底下沉，淺灘和中央保留真實深度差。
	for area: Rect2 in Water.union_rects(outer):
		for border: Rect2 in Build.subtract_rects(area, rects):
			var c := border.get_center()
			var mesh := Build.box(root, Vector3(border.size.x, 0.1, border.size.y), Vector3(c.x, 0.0, c.y), mud)
			mesh.name = "PondBorder"
	for area: Rect2 in Water.union_rects(rects):
		var c := area.get_center()
		var bed := Build.box(root, Vector3(area.size.x, 0.25, area.size.y), Vector3(c.x, -0.725, c.y), bed_mat)
		bed.name = "PondBed"
		for shelf: Rect2 in Build.subtract_rects(area, inner):
			var center := shelf.get_center()
			var mesh := Build.box(root, Vector3(shelf.size.x, 0.42, shelf.size.y), Vector3(center.x, -0.39, center.y), shelf_mat)
			mesh.name = "PondShelf"
	for r in rects:
		var rect: Rect2 = r
		var c := rect.get_center()
		Build.collider(root, Vector3(rect.size.x, 2.0, rect.size.y), Vector3(c.x, 1.0, c.y))
	# 獨立種子保留既有岸石與睡蓮的位置；水下小石也由真正光影呈現。
	var bed_rng := RandomNumberGenerator.new()
	bed_rng.seed = 9301
	var pebble_mat := Mats.tri("stone_wall", Color("#a4afa5"), 0.97)
	if not inner.is_empty():
		for i in 12:
			var area: Rect2 = inner[i % inner.size()]
			var p := area.position + area.size * Vector2(bed_rng.randf(), bed_rng.randf())
			var s := bed_rng.randf_range(0.125, 0.28)
			Build.box(root, Vector3(s, s * 0.6, s * 0.8), Vector3(p.x, -0.6 + s * 0.3, p.y), pebble_mat,
				Vector3(0, bed_rng.randf_range(0, 90), 0)).name = "SubmergedPebble"
	# 岸邊石頭：沿著外框撒，落在水裡的略過
	for r in rects:
		var rect: Rect2 = r
		var steps := int((rect.size.x + rect.size.y) * 1.6)
		for i in steps:
			var t := rng.randf()
			var p: Vector2
			match rng.randi() % 4:
				0: p = Vector2(rect.position.x + rect.size.x * t, rect.position.y)
				1: p = Vector2(rect.position.x + rect.size.x * t, rect.end.y)
				2: p = Vector2(rect.position.x, rect.position.y + rect.size.y * t)
				_: p = Vector2(rect.end.x, rect.position.y + rect.size.y * t)
			var inside := 0
			for other in rects:
				if (other as Rect2).grow(-0.15).has_point(p):
					inside += 1
			if inside > 0:
				continue
			var s := rng.randf_range(0.25, 0.6)
			Build.box(root, Vector3(s, s * 0.6, s), Vector3(p.x, s * 0.2, p.y), rim, Vector3(0, rng.randf() * 90.0, 0))
	# 睡蓮
	var pad := Mats.flat(Color("#4c8f3a"))
	for i in 7:
		var rect: Rect2 = rects[i % rects.size()]
		var p := rect.position + Vector2(rng.randf(), rng.randf()) * rect.size
		Build.box(root, Vector3(0.38, 0.03, 0.38), Vector3(p.x, 0.095, p.y), pad, Vector3(0, rng.randf() * 90.0, 0))
		if i % 3 == 0:
			Build.box(root, Vector3(0.12, 0.1, 0.12), Vector3(p.x, 0.15, p.y), Mats.flat(Color("#f6d9e6")))
	return root


## 雪線的索塔與斜拉索。沿用 SetPieces.rope_bridge 的橋面、燈具與通道。
static func alpine_rigging(length: float, width: float) -> Node3D:
	var root := Node3D.new()
	var stone := Mats.tri("brick", Color("#838593"), 0.87, 1.4)
	var wood := Mats.tri("planks", Color("#5e4129"))
	var iron := Mats.metal(Color("#546078"))
	var bronze := Mats.metal(Color("#d1935a"))
	var snow := Mats.tri("snow")
	var cord := Mats.tri("bark", Color("#8d715c"))
	var anchor := length * 0.5 + 0.2
	for side: float in [-1, 1]:
		var z := side * (width * 0.5 - 0.05)
		for end: float in [-1, 1]:
			var x := end * anchor
			Build.box(root, Vector3(0.58, 0.33, 0.58), Vector3(x, 0.16, z), stone)
			Build.box(root, Vector3(0.39, 1.65, 0.39), Vector3(x, 0.85, z), stone)
			for y: float in [0.37, 1.26, 1.64]:
				Build.box(root, Vector3(0.47, 0.12, 0.47), Vector3(x, y, z), iron)
			Build.box(root, Vector3(0.43, 0.06, 0.43), Vector3(x, 1.52, z), bronze)
			# 近側保留燈罩，遠側放較高的鐵冠，讓橋面在俯角下清楚可見。
			var top := 2.15 if side > 0 else 2.48
			if side < 0:
				Build.box(root, Vector3(0.31, 0.7, 0.31), Vector3(x, 2.08, z), iron)
			for dx: float in [-0.16, 0.16]:
				for dz: float in [-0.16, 0.16]:
					Build.box(root, Vector3(0.06, 0.53, 0.06), Vector3(x + dx, top - 0.18, z + dz), iron)
			Build.box(root, Vector3(0.54, 0.1, 0.54), Vector3(x, top, z), iron)
			Build.box(root, Vector3(0.49, 0.08, 0.47), Vector3(x - 0.03, top + 0.09, z), snow)
			# 斜拉索在橋板旁成對交會，透過橋底的橫木承重。
			for bay in 3:
				var t := 1.0 - bay / 3.0
				var high := Vector3(x * t, 0.68 + t * t * (top - 0.82), z)
				var next := 1.0 - (bay + 1) / 3.0
				var low := Vector3(x * next, 0.68 + next * next * (top - 0.82), z)
				_rope(root, high, low, cord, 0.078)
				var foot := Vector3((high.x + low.x) * 0.5, 0.05, z)
				if side > 0:
					Build.box(root, Vector3(0.15, 0.14, width + 0.12), Vector3(foot.x, -0.09, 0), wood)
				Build.box(root, Vector3(0.17, 0.23, 0.16), Vector3(foot.x, -0.05, z), iron)
				_rope(root, high, foot, cord, 0.045)
				_rope(root, foot, low, cord, 0.045)
	return root


## 崖沿用雙股下垂索，碰撞和一般柵欄相同。
static func alpine_rail(length: float) -> Node3D:
	var root := Node3D.new()
	var wood := Mats.tri("planks", Color("#674d43"))
	var cord := Mats.tri("bark", Color("#8d715c"))
	var iron := Mats.metal(Color("#546078"))
	var count := maxi(1, roundi(length / 1.6))
	var span := length / count
	for i in count + 1:
		var x := -length * 0.5 + i * span
		Build.box(root, Vector3(0.15, 0.99, 0.15), Vector3(x, 0.245, 0), wood)
		Build.box(root, Vector3(0.2, 0.14, 0.2), Vector3(x, 0.7, 0), iron)
		Build.prism(root, Vector3(0.16, 0.25, 0.16), Vector3(x, 0.88, 0), wood)
		if i == count:
			continue
		for y: float in [0.52, 0.68]:
			var dip := Vector3(x + span * 0.5, y - 0.16, 0)
			_rope(root, Vector3(x, y, 0), dip, cord, 0.056)
			_rope(root, dip, Vector3(x + span, y, 0), cord, 0.056)
	Build.collider(root, Vector3(length, 1.2, 0.2), Vector3(0, 0.6, 0))
	return root


static func _rope(root: Node3D, a: Vector3, b: Vector3, mat: Material, width: float) -> void:
	var d := b - a
	Build.box(root, Vector3(d.length() + 0.02, width, width), (a + b) * 0.5, mat,
		Vector3(0, 0, rad_to_deg(atan2(d.y, d.x))))


## 冰崖以頂面為原點，覆雪懸簷下露出縱向冰縫與長短不一的倒掛冰錐。
static func ice_shelf(size: Vector3, key: int) -> Node3D:
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = key * 9173
	var snow := Mats.tri("snow", Color("#dceaff"))
	var ice := Mats.tri("ice", Color("#bed9f3"), 0.24, 1.1)
	var blue := Mats.tri("ice", Color("#6b8bbe"), 0.34, 1.3)
	Build.box(root, size, Vector3.DOWN * (size.y * 0.5 + 0.1), blue)
	Build.box(root, Vector3(size.x + 0.05, 0.19, size.z + 0.15), Vector3.DOWN * 0.095, snow)
	var count := ceili(size.x / 0.47)
	var step := size.x / count
	for i in count:
		var x := -size.x * 0.5 + (i + 0.5) * step
		var h := minf(size.y, rng.randf_range(0.6, 2.5))
		var thick := rng.randf_range(0.12, 0.4)
		var edge := size.z * 0.5
		Build.box(root, Vector3(step * 0.92, h, thick), Vector3(x, -0.1 - h * 0.5, edge), ice if i % 3 else blue)
		var fringe := rng.randf_range(0.14, 0.36)
		Build.box(root, Vector3(step, fringe, thick + 0.13), Vector3(x, -fringe * 0.5 - 0.025, edge), snow)
		if rng.randf() < 0.68:
			var tip := rng.randf_range(0.28, 1.4)
			Build.prism(root, Vector3(step * 0.54, tip, 0.12), Vector3(x, -0.16 - tip * 0.5, edge + thick * 0.5),
				ice, Vector3(0, rng.randf_range(-27, 27), 180))
	return root


## 谷口的覆雪山脊。兩道山肩錯開，前緣錯落的小岩柱打斷雪線。
static func snow_peak(height: float, width: float) -> Node3D:
	var root := Node3D.new()
	var rock := Mats.tri("stone_wall", Color("#7c93b8"), 0.88, 1.4)
	var ice := Mats.tri("ice", Color("#6b8bbe"), 0.34, 1.3)
	var snow := Mats.tri("snow", Color("#ccddf7"))
	for flank: Vector3 in [Vector3(-0.33, 0.63, -24), Vector3(0.28, 0.74, 24), Vector3(0, 1, -10)]:
		var h := height * flank.y
		var w := width * flank.y * 0.84
		var p := Vector3(width * flank.x, 0, width * flank.x * 0.16)
		var rot := Vector3(0, flank.z, 0)
		Build.prism(root, Vector3(w, h, w * 0.29), p + Vector3.UP * (h * 0.5), rock, rot)
		Build.prism(root, Vector3(w * 0.38, h * 0.37, w * 0.31), p + Vector3.UP * (h * 0.83), snow, rot)
	var rng := RandomNumberGenerator.new()
	rng.seed = roundi(height * 100.0)
	for i in 11:
		var x := (i - 5) * 0.085
		var h := height * (0.86 - absf(x * 1.1)) * rng.randf_range(0.66, 1.05)
		var w := width * rng.randf_range(0.11, 0.18)
		var p := Vector3(x, 0, rng.randf_range(0.1, 0.19)) * width
		var rot := Vector3(0, rng.randf_range(-32, 32), 0)
		Build.box(root, Vector3(w, h, w), p + Vector3.UP * (h * 0.5), rock if i % 3 else ice, rot)
		Build.box(root, Vector3(w + 0.06, 0.18, w + 0.06), p + Vector3.UP * h, snow, rot)
	return root
