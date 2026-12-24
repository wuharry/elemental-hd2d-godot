extends Node3D
## 怪物自身以 +Z 為正面。根節點由 AI 控制方向和擊退，關節動畫只影響外觀。
const Part := preload("res://src/world/creature_part.gd")
const INK := Color("#182031")
const GOLD := Color("#dd9e4b")
const BRONZE := Color("#815037")
const PALE := Color("#ffe4a3")
const STONE := Color("#536071")
const SLATE := Color("#303a50")
const EDGE := Color("#93a0ab")
const MOSS := Color("#648645")
const AMBER := Color("#ff9420")
const METAL := -0.64
const WATER := 0.84
const SIDES := [-1.0, 1.0]

static var _library := {}
var _kind: String
var _parts: Array[MeshInstance3D] = []
var _main: MeshInstance3D
var _crest: MeshInstance3D
var _limbs: Array[MeshInstance3D] = []
var _feet: Array[MeshInstance3D] = []
var _plates: Array[MeshInstance3D] = []
var _impact := 0.0
var _stride := 0.0
var _walk := 0.0
var _coating := 0
var _power := 0.0


func _joint(parent: Node3D, key: String, build: Callable) -> MeshInstance3D:
	if not _library.has(key):
		var part := Part.new()
		build.call(part)
		_library[key] = part.bake()
	var joint := MeshInstance3D.new()
	joint.name = key
	joint.mesh = _library[key]
	joint.material_override = Mats.creature_surface()
	parent.add_child(joint)
	_parts.append(joint)
	return joint


func setup(kind: String) -> void:
	_kind = kind
	match kind:
		"mire_slime":
			_main = _joint(self, "Tide", _tide)
			_crest = _joint(_main, "Foam", _foam)
			_feet.append(_joint(self, "Skirt", _skirt))
		"stone_golem":
			_main = _joint(self, "Bastion", _bastion)
			_crest = _joint(_main, "Helm", _helm)
			for s: float in SIDES:
				_feet.append(_joint(self, "Boot%d" % s, _boot.bind(s)))
				var arm := _joint(_main, "Gauntlet%d" % s, _gauntlet.bind(s))
				_limbs.append(arm)
				_plates.append(_joint(arm, "Mantle%d" % s, _mantle.bind(s)))
		_:
			var frost := kind == "frost_sentinel"
			_main = _joint(self, kind, _watcher.bind(frost))
			for s: float in SIDES:
				_limbs.append(_joint(_main, "%sWing%d" % [kind, s], _wing.bind(s, frost)))
			_crest = _joint(_main, kind + "Iris", _iris.bind(frost))
	pose(0.0, 0.0, 0.0, 0.0)


func apply_state(state: CombatState) -> void:
	var coating := 0
	if state.has_status("petrified"):
		coating = 3
	elif state.has_status("mud"):
		coating = 2
	elif state.is_wet_conductive() and _kind != "mire_slime":
		coating = 1
	if coating != _coating:
		for part in _parts:
			part.set_instance_shader_parameter("coating", coating)
		_coating = coating
	for plate in _plates:
		plate.visible = state.has_stone_armor()


func strike() -> void:
	_impact = 1.0


func pose(t: float, delta: float, travel: float, power: float) -> void:
	_impact = maxf(_impact - delta * 3.5, 0.0)
	var hit := _impact * _impact
	position.y = 0.0
	if _kind == "mire_slime":
		position.y = absf(sin(t * 8.5)) * 0.16 if travel > 0.0001 else absf(sin(t * 3.6)) * 0.05
		var surge := sin(t * 4.8)
		_main.position = Vector3(0, 0.36 + 0.022 * surge, hit * 0.18)
		_main.rotation.x = 0.045 * surge + hit * 0.24
		_crest.position = Vector3(0, 0.27, -0.04)
		_crest.rotation.z = 0.17 * sin(t * 4.8 - 0.7)
		_feet[0].rotation.y = 0.13 * sin(t * 4.8 - 1.0)
	elif _kind == "stone_golem":
		_walk = move_toward(_walk, 1.0 if travel > 0.0001 else 0.0, delta * 9.0)
		_stride = fmod(_stride + travel * 7.4, TAU)
		_main.position = Vector3(0, 0.76 + 0.014 * sin(t * 2.6), hit * 0.10)
		_main.rotation = Vector3(0.08 + hit * 0.22, sin(_stride) * _walk * 0.10 - hit * 0.26, 0)
		_crest.position = Vector3(0, 0.39, 0.11)
		_crest.rotation.x = -0.15 + 0.028 * sin(t * 2.6 + 0.8)
		for i in 2:
			var s: float = SIDES[i]
			var forward := sin(_stride) * _walk * s
			_feet[i].position = Vector3(s * 0.21, maxf(0.0, cos(_stride) * s * _walk) * 0.13, forward * 0.14)
			_limbs[i].position = Vector3(0.46 * s, 0.18, 0.0)
			_limbs[i].rotation = Vector3(-0.25 + forward * 0.45 - hit * (1.02 if i else 0.26), -s * 0.18, s * (0.17 + 0.03 * sin(t * 2.6)))
	else:
		position.y = 0.065 + sin(t * 3.2) * 0.053
		_main.position = Vector3(0, 0.84, 0)
		_main.rotation = Vector3(-0.25, 0, sin(t * 2.2) * 0.055)
		for i in 2:
			var s: float = SIDES[i]
			_limbs[i].position = Vector3(s * (0.27 + power * 0.075), 0.035 * sin(t * 3.2), -0.04)
			_limbs[i].rotation.z = s * (-0.11 + sin(t * 3.2) * 0.13 - power * 0.4)
		_crest.position = Vector3(0, 0, 0.235 + power * 0.055)
		if _power != power:
			_power = power
			for part in _parts:
				part.set_instance_shader_parameter("charge", power)


## 潮汐軟泥。藏青色裙邊支撐透明感的藍綠外殼，額前水珠和波冠分開擺動。
func _tide(p: Part) -> void:
	var aqua := Color("#18a8c0")
	p.slab(Vector3.ZERO, Vector3(0.86, 0.61, 0.52), aqua, Vector3.ZERO, WATER, 0.0, 0.36)
	p.slab(Vector3(0, -0.048, 0), Vector3(0.86, 0.648, 0.313), aqua, Vector3(90, 0, 0), WATER, 0.0, 0.32)
	p.slab(Vector3(0, 0.005, 0.028), Vector3(0.66, 0.65, 0.706), aqua, Vector3(-13, 0, 0), WATER, 0.0, 0.36)
	p.slab(Vector3(0, 0.19, -0.025), Vector3(0.68, 0.59, 0.261), Color("#34bfd0"), Vector3(90, 0, 0), WATER)
	for s: float in SIDES:
		var r := Vector3(-17, -s * 5, -s * 12)
		p.slab(Vector3(s * 0.16, 0.04, 0.39), Vector3(0.119, 0.194, 0.075), INK, r, 0.57)
		p.slab(Vector3(s * 0.16, 0.053, 0.433), Vector3(0.050, 0.10, 0.016), Color("#d8fff0"), r, 0.3, 1.45)
		p.slab(Vector3(s * 0.259, -0.047, 0.397), Vector3(0.075, 0.031, 0.038), Color("#77f7ef"), r, WATER, 0.22)
		p.wedge(Vector3(s * 0.386, 0.08, -0.094), Vector3(0.16, 0.32, 0.14), Color("#58dfde"), Vector3(-26, 0, -s * 55), WATER)
	p.slab(Vector3(-0.15, 0.255, 0.246), Vector3(0.15, 0.044, 0.064), Color("#affff4"), Vector3(-32, 0, 20), WATER, 0.42)


func _foam(p: Part) -> void:
	p.wedge(Vector3(-0.035, 0.092, 0), Vector3(0.33, 0.34, 0.23), Color("#34bcbf"), Vector3(-22, 0, -22), WATER)
	p.wedge(Vector3(0.083, 0.205, -0.07), Vector3(0.15, 0.23, 0.14), Color("#8ef6de"), Vector3(-24, 0, -64), WATER)
	p.slab(Vector3(-0.18, 0.188, -0.06), Vector3(0.084, 0.103, 0.083), Color("#7dedde"), Vector3(10, 28, 20), WATER)


func _skirt(p: Part) -> void:
	p.slab(Vector3(0, 0.136, 0), Vector3(0.88, 0.80, 0.198), Color("#0f527e"), Vector3(90, 0, 0), WATER)
	for i in 7:
		var a := TAU * i / 7
		p.slab(Vector3(0.33 * sin(a), 0.123, 0.32 * cos(a)), Vector3(0.298, 0.224, 0.256), Color("#166e99"), Vector3(0, rad_to_deg(a), 0), WATER, 0.0, 0.37)


## 覆甲岩衛。石質兜鍪下有埋火面罩，肩甲跟隨出拳，破甲後露出黑鐵關節。
func _bastion(p: Part) -> void:
	p.slab(Vector3(0, -0.147, 0), Vector3(0.63, 0.49, 0.48), SLATE, Vector3.ZERO, 0.15)
	p.slab(Vector3(0, 0.066, 0), Vector3(0.84, 0.49, 0.57), STONE)
	p.slab(Vector3(0, -0.20, 0), Vector3(0.71, 0.54, 0.11), BRONZE, Vector3(90, 0, 0), METAL)
	for s: float in SIDES:
		p.slab(Vector3(0.205 * s, 0.068, 0.272), Vector3(0.35, 0.238, 0.12), EDGE, Vector3(-16, s * 22, s * 21))
		p.box(Vector3(s * 0.16, -0.007, 0.318), Vector3(0.28, 0.048, 0.058), GOLD, Vector3(0, s * 16, s * 23), METAL)
	p.box(Vector3(0, 0, 0.34), Vector3(0.229, 0.229, 0.065), INK, Vector3(-10, 0, 45))
	p.box(Vector3(0, 0, 0.372), Vector3(0.158, 0.158, 0.052), GOLD, Vector3(-10, 0, 45), METAL)
	p.box(Vector3(0, 0, 0.406), Vector3(0.10, 0.10, 0.04), AMBER, Vector3(-10, 0, 45), 0.3, 2.0)


func _helm(p: Part) -> void:
	p.slab(Vector3.ZERO, Vector3(0.54, 0.45, 0.44), SLATE)
	p.slab(Vector3(0, 0.067, -0.027), Vector3(0.61, 0.53, 0.295), STONE, Vector3(90, 0, 0))
	p.slab(Vector3(0, -0.016, 0.224), Vector3(0.455, 0.254, 0.067), INK)
	for s: float in SIDES:
		p.box(Vector3(s * 0.101, 0.026, 0.268), Vector3(0.173, 0.056, 0.046), AMBER, Vector3(0, 0, s * 15), 0.24, 3.25)
		p.slab(Vector3(s * 0.147, 0.137, 0.214), Vector3(0.306, 0.12, 0.21), EDGE, Vector3(0, s * 8, s * 14))
		p.slab(Vector3(s * 0.193, -0.110, 0.199), Vector3(0.132, 0.227, 0.154), STONE, Vector3(0, s * 22, -s * 16))
		p.wedge(Vector3(s * 0.285, 0.216, 0.01), Vector3(0.136, 0.325, 0.182), PALE, Vector3(-21, 0, -s * 28))
	p.wedge(Vector3(0, -0.058, 0.27), Vector3(0.185, 0.232, 0.12), BRONZE, Vector3(180, 0, 0), METAL)
	p.box(Vector3(0, 0.129, 0.304), Vector3(0.096, 0.096, 0.04), GOLD, Vector3(-12, 0, 45), METAL)
	p.slab(Vector3(-0.073, 0.202, -0.063), Vector3(0.395, 0.36, 0.094), MOSS, Vector3(90, -14, 0))
	for i in 3:
		p.wedge(Vector3(-0.17 + i * 0.065, 0.288, -0.08), Vector3(0.087, 0.148 + i * 0.035, 0.067), Color("#94b34a"), Vector3(-32, 12, 44 - i * 37))


func _boot(p: Part, s: float) -> void:
	p.slab(Vector3(0, 0.31, 0), Vector3(0.25, 0.389, 0.29), SLATE)
	p.slab(Vector3(0, 0.147, 0.063), Vector3(0.33, 0.274, 0.47), STONE, Vector3(0, s * 7, 0))
	p.slab(Vector3(0, 0.228, 0.04), Vector3(0.361, 0.43, 0.083), BRONZE, Vector3(90, s * 7, 0), METAL)
	p.slab(Vector3(0, 0.132, 0.236), Vector3(0.31, 0.162, 0.172), EDGE, Vector3(0, s * 7, 0))


func _gauntlet(p: Part, s: float) -> void:
	p.slab(Vector3.ZERO, Vector3(0.338, 0.343, 0.386), SLATE)
	p.box(Vector3(0, -0.234, 0), Vector3(0.213, 0.45, 0.24), INK)
	p.slab(Vector3(0, -0.425, 0.056), Vector3(0.342, 0.417, 0.392), STONE)
	p.slab(Vector3(0, -0.285, 0.038), Vector3(0.393, 0.436, 0.107), GOLD, Vector3(90, 0, 0), METAL)
	p.slab(Vector3(0, -0.41, 0.247), Vector3(0.289, 0.226, 0.079), EDGE)
	p.box(Vector3(0, -0.403, 0.289), Vector3(0.111, 0.111, 0.037), BRONZE, Vector3(0, 0, 45), METAL)
	for i in 3:
		p.slab(Vector3((i - 1) * 0.108, -0.595, 0.149), Vector3(0.098, 0.183, 0.188), SLATE, Vector3(-12, 0, s * 3))


func _mantle(p: Part, s: float) -> void:
	p.slab(Vector3(s * 0.016, 0.028, 0), Vector3(0.452, 0.436, 0.553), STONE, Vector3(0, 0, -s * 18))
	p.slab(Vector3(s * 0.036, 0.085, 0.017), Vector3(0.49, 0.599, 0.106), GOLD, Vector3(90, 0, -s * 16), METAL)
	p.slab(Vector3(s * 0.027, 0.168, 0), Vector3(0.429, 0.49, 0.153), EDGE, Vector3(90, 0, -s * 18))
	p.slab(Vector3(s * 0.061, 0.24, -0.054), Vector3(0.332, 0.371, 0.087), MOSS, Vector3(90, 0, -s * 19))
	p.wedge(Vector3(s * 0.086, 0.027, 0.281), Vector3(0.183, 0.214, 0.048), GOLD, Vector3(180, 0, -s * 8), METAL)


## 霜晶和餘燼共享護瞳金環。冰翼向上開成長晶簇，火翼像斷開的熔爐外殼。
func _watcher(p: Part, frost: bool) -> void:
	var shell := Color("#3f6596") if frost else Color("#462c3c")
	var trim := Color("#add9ee") if frost else Color("#e97934")
	var energy := Color("#3bd9ff") if frost else Color("#ff4817")
	p.slab(Vector3.ZERO, Vector3(0.623, 0.659, 0.385), shell, Vector3.ZERO, METAL, 0, 0.32)
	p.slab(Vector3(0, 0, 0.132), Vector3(0.612, 0.612, 0.22), trim, Vector3.ZERO, METAL, 0, 0.30)
	p.slab(Vector3(0, 0, 0.208), Vector3(0.536, 0.536, 0.101), INK, Vector3.ZERO, METAL, 0, 0.30)
	p.wedge(Vector3(0, -0.346, 0), Vector3(0.271, 0.421, 0.209), shell, Vector3(180, 0, 0), METAL)
	p.wedge(Vector3(0, -0.36, 0.101), Vector3(0.101, 0.28, 0.05), energy, Vector3(180, 0, 0), WATER, 0.86)
	for s: float in SIDES:
		p.slab(Vector3(s * 0.16, 0.204, 0.225), Vector3(0.358, 0.106, 0.136), trim, Vector3(0, 10 * s, 26 * s), METAL)
		p.wedge(Vector3(s * 0.152, 0.344, -0.028), Vector3(0.17, 0.36, 0.184), shell, Vector3(-17, 0, -22 * s), METAL)
	p.box(Vector3(0, 0.227, 0.261), Vector3(0.131, 0.131, 0.124), GOLD, Vector3(0, 0, 45), METAL)


func _iris(p: Part, frost: bool) -> void:
	var energy := Color("#38c8ff") if frost else Color("#ff4716")
	var inner := Color("#a2ffff") if frost else Color("#ffc04e")
	p.slab(Vector3.ZERO, Vector3(0.427, 0.369, 0.179), energy, Vector3.ZERO, 0.58, 0.52, 0.35)
	p.slab(Vector3(0, 0, 0.084), Vector3(0.273, 0.291, 0.086), inner, Vector3.ZERO, 0.58, 0.66)
	p.slab(Vector3(0, 0, 0.13), Vector3(0.085, 0.239, 0.024), INK, Vector3.ZERO, 0.1)
	p.box(Vector3(-0.054, 0.069, 0.145), Vector3.ONE * 0.052, Color.WHITE, Vector3(0, 0, 45), WATER, 1.2)


func _wing(p: Part, s: float, frost: bool) -> void:
	if frost:
		for i in 3:
			var at := Vector3(s * (0.127 + i * 0.052), 0.222 - i * 0.20, -i * 0.034)
			var turn := Vector3(-14, 0, -s * (18 + i * 28))
			var length := 0.67 - 0.081 * i
			p.wedge(at, Vector3(0.227, length, 0.179), Color("#52bdeb"), turn, WATER, 0.18, 0.50 + s * 0.12)
			p.wedge(at + Vector3(0, 0, 0.076), Vector3(0.125, length * 0.83, 0.053), Color("#afefff"), turn, WATER, 0.34)
		p.slab(Vector3(0.10 * s, -0.078, 0.06), Vector3(0.212, 0.264, 0.185), Color("#365384"), Vector3(0, 0, s * 24), METAL)
	else:
		p.slab(Vector3(0.163 * s, 0.055, 0), Vector3(0.267, 0.546, 0.313), Color("#442c39"), Vector3(-10, s * 20, -s * 22), METAL)
		p.wedge(Vector3(0.207 * s, 0.351, -0.032), Vector3(0.21, 0.372, 0.219), Color("#8e4836"), Vector3(-22, s * 10, s * 13), METAL)
		p.wedge(Vector3(0.177 * s, 0.276, 0.101), Vector3(0.124, 0.341, 0.093), Color("#ff5218"), Vector3(-21, s * 10, s * 18), 0.31, 1.25)
		for i in 3:
			var turn := Vector3(0, s * 10, -s * 22)
			p.slab(Vector3(s * (0.126 + i * 0.046), -0.122 + i * 0.119, 0.142), Vector3(0.271, 0.071, 0.122), BRONZE, turn, METAL)
			p.box(Vector3(s * (0.15 + i * 0.046), -0.081 + i * 0.119, 0.174), Vector3(0.189, 0.034, 0.046), Color("#ff5b17"), turn, 0.2, 1.16)
		p.wedge(Vector3(0.081 * s, -0.256, 0), Vector3(0.179, 0.24, 0.19), Color("#ae5430"), Vector3(180, 0, -s * 16), METAL)
