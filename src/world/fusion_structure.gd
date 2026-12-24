extends Node3D
## 僅移動構造物的外觀。碰撞、旋轉、移動與反射都由上層的 SpellRuntime 處理。
const E := Elements.Type
var _age := 0.0
var _duration := 0.24


func build(element: int, orbiters: Array[Node3D]) -> MeshInstance3D:
	name = "Emergence"
	position.y = -1.16
	match element:
		E.WOOD:
			_duration = 0.34
			return _sapling()
		E.METAL:
			_duration = 0.18
			return _iron()
		E.CRYSTAL:
			return _ice()
		E.MAGIC_CRYSTAL:
			return _arcane(orbiters)
	return null


func _process(delta: float) -> void:
	_age += delta
	var t := minf(_age / _duration, 1.0)
	position.y = -1.16 * (1.0 - t) * (1.0 - t) + 0.085 * sin(t * PI)
	if t >= 1.0:
		position.y = 0.0
		set_process(false)


func _sapling() -> MeshInstance3D:
	var bark := Mats.tri("bark", Color("#cc905e"))
	var crown := Mats.foliage(Color("#aeed64"), 0.025)
	var shade := Mats.foliage(Color("#53af78"), 0.018)
	var buds := Mats.altar_energy(Color("#f9de65"), 1.25)
	var core := Build.box(self, Vector3(0.32, 0.88, 0.32), Vector3(-0.05, 0.42, 0), bark, Vector3(0, 16, 8))
	for s in [-1, 1]:
		Build.prism(self, Vector3(0.41, 0.44, 0.28), Vector3(s * 0.23, 0.17, 0.05), bark, Vector3(0, 19 * s, 24 * s))
		Build.box(self, Vector3(0.17, 0.66, 0.17), Vector3(s * 0.19, 0.82 + 0.1 * s, 0), bark, Vector3(0, 12, -32 * s))
		Build.prism(self, Vector3(0.61, 0.43, 0.52), Vector3(s * 0.29, 1.10 + 0.1 * s, 0), shade, Vector3(0, 15, -12 * s))
		Build.box(self, Vector3(0.10, 0.11, 0.09), Vector3(s * 0.29, 0.99 + 0.1 * s, 0.26), buds, Vector3(0, 5, 45))
	Build.prism(self, Vector3(0.79, 0.63, 0.64), Vector3(0, 1.32, 0), crown, Vector3(0, 19, 8))
	Build.prism(self, Vector3(0.59, 0.36, 0.29), Vector3(-0.06, 1.21, 0.20), crown, Vector3(0, -17, -12))
	return core


func _iron() -> MeshInstance3D:
	var steel := Mats.metal(Color("#b3cada"))
	var plate := Mats.metal(Color("#37435e"))
	var brass := Mats.metal(Color("#edaa61"))
	var light := Mats.altar_energy(Color("#8adbff"), 1.8)
	var core := Build.box(self, Vector3(0.42, 1.26, 0.38), Vector3(0, 0.63, 0), plate)
	Build.box(self, Vector3(0.82, 0.20, 0.54), Vector3(0, 0.10, 0), steel)
	Build.box(self, Vector3(0.70, 0.09, 0.48), Vector3(0, 0.23, 0), brass)
	for s in [-1, 1]:
		Build.box(self, Vector3(0.19, 0.77, 0.46), Vector3(0.26 * s, 0.78, 0), steel, Vector3(0, 0, -13 * s))
		Build.prism(self, Vector3(0.30, 0.41, 0.46), Vector3(0.33 * s, 1.22, 0), steel, Vector3(0, 0, -12 * s))
		Build.box(self, Vector3(0.28, 0.09, 0.50), Vector3(0.31 * s, 1.02, 0), brass, Vector3(0, 0, -13 * s))
		Build.box(self, Vector3(0.054, 0.55, 0.04), Vector3(0, 0.68, 0.20 * s), light)
	Build.box(self, Vector3(0.23, 0.23, 0.45), Vector3(0, 1.12, 0), light, Vector3(0, 0, 45))
	return core


func _ice() -> MeshInstance3D:
	var base := Mats.tri("flagstone", Color("#495472"))
	Build.box(self, Vector3(0.78, 0.18, 0.45), Vector3(0, 0.09, 0), base)
	var size := Vector3(0.48, 1.51, 0.38)
	var core := Build.prism(self, size, Vector3(0, 0.77, 0), Mats.altar_ice(size))
	for s in [-1, 1]:
		var wing := Vector3(0.28, 0.95 + s * 0.13, 0.25)
		Build.prism(self, wing, Vector3(0.29 * s, wing.y * 0.50, -0.06), Mats.altar_ice(wing), Vector3(0, s * 8, -s * 20))
		var tip := Vector3(0.22, 0.52, 0.18)
		Build.prism(self, tip, Vector3(0.25 * s, 0.27, 0.17), Mats.altar_ice(tip), Vector3(0, 0, -s * 32))
	Build.prism(self, Vector3(0.13, 0.95, 0.10), Vector3(0, 0.62, 0.19), Mats.altar_energy(Color("#81ffff"), 1.6))
	return core


func _arcane(orbiters: Array[Node3D]) -> MeshInstance3D:
	var base := Mats.tri("flagstone", Color("#64567a"))
	var gold := Mats.metal(Color("#ffbf72"))
	var violet := Mats.altar_energy(Color("#833ce4"), 0.24)
	var rose := Mats.altar_energy(Color("#ff67ae"), 0.89)
	Build.box(self, Vector3(0.76, 0.14, 0.52), Vector3(0, 0.07, 0), base)
	Build.box(self, Vector3(0.63, 0.065, 0.41), Vector3(0, 0.17, 0), gold)
	for s in [-1, 1]:
		Build.prism(self, Vector3(0.19, 0.46, 0.25), Vector3(s * 0.31, 0.33, 0), gold, Vector3(0, 0, -s * 12))
	Build.prism(self, Vector3(0.52, 0.48, 0.37), Vector3(0, 0.62, 0), violet, Vector3(0, 12, 180))
	var core := Build.prism(self, Vector3(0.52, 0.59, 0.37), Vector3(0, 1.155, 0),
		Mats.altar_energy(Color("#b675ff"), 0.53), Vector3(0, 12, 0))
	Build.box(self, Vector3(0.57, 0.06, 0.41), Vector3(0, 0.86, 0), rose, Vector3(0, 12, 0))
	for i in 4:
		var mote := Build.box(self, Vector3(0.10, 0.10, 0.10), Vector3.ZERO, rose if i % 2 else violet, Vector3(0, 20, 45))
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orbiters.append(mote)
	return core
