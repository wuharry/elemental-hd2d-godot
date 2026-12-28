extends Node3D
## 全 3D 試作模型的關節與動作。動作只轉動具名關節，網格本身不變形。
## animate() 每幀先把關節放回靜止姿勢，再依傳入的狀態疊上動作。

const MUD := Color("#6b4630")
const STONE := Color("#8f8a7c")

var kind := ""
var joints := {}
var parts: Array[MeshInstance3D] = []
## 會跟著蓄能變亮的部件（杖頭晶石、魔眼的瞳）。
var beacons: Array[MeshInstance3D] = []
var lamp: OmniLight3D
var lamp_energy := 0.0
## 蓄能到滿時多出來的亮度。
var lamp_boost := 0.0
var _rest := {}
var _t := 0.0
var _phase := 0.0
var _move := 0.0
var _squash := 0.0
var _down := 0.0
var _coating := 0


func mark_rest() -> void:
	for key: String in joints:
		_rest[key] = (joints[key] as Node3D).transform


func set_coat(coating: int) -> void:
	if coating == _coating:
		return
	_coating = coating
	var coat := Color(0, 0, 0, 0)
	if coating == 2:
		coat = Color(MUD, 0.62)
	elif coating == 3:
		coat = Color(STONE, 0.94)
	for part in parts:
		part.set_instance_shader_parameter("coat", coat)
		part.set_instance_shader_parameter("wet", 1.0 if coating == 1 else 0.0)


## state 的欄位依種類不同，沒給的當 0。frozen 為真時停在目前姿勢。
func animate(delta: float, state: Dictionary) -> void:
	if state.get("frozen", false):
		return
	_t += delta
	for key: String in _rest:
		(joints[key] as Node3D).transform = _rest[key]
	match kind:
		"mage":
			_mage(delta, state)
		"mire_slime":
			_slime(delta, state)
		"stone_golem":
			_golem(delta, state)
		_:
			_watcher(state)


func _turn(key: String, angles: Vector3) -> void:
	var node: Node3D = joints[key]
	node.basis = node.basis * Basis.from_euler(angles)


func _shift(key: String, offset: Vector3) -> void:
	var node: Node3D = joints[key]
	node.position += offset


## 繞著關節上方 height 處的橫軸轉，用在翻滾與倒地。
func _spin(key: String, angle: float, height: float) -> void:
	var node: Node3D = joints[key]
	var pivot := Vector3(0.0, height, 0.0)
	node.transform = node.transform * Transform3D(Basis.IDENTITY, pivot) \
		* Transform3D(Basis(Vector3.RIGHT, angle), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -pivot)


func _light_up(amount: float) -> void:
	for part in beacons:
		part.set_instance_shader_parameter("charge", amount)
	if lamp != null:
		lamp.light_energy = lamp_energy + lamp_boost * amount


## speed 公尺／秒、cast 與 charge 0–1、roll 0–1（翻滾進度）、downed。
func _mage(delta: float, state: Dictionary) -> void:
	var speed: float = state.get("speed", 0.0)
	var cast: float = state.get("cast", 0.0)
	var charge: float = state.get("charge", 0.0)
	_move = lerpf(_move, clampf(speed / 5.2, 0.0, 1.0), 1.0 - exp(-delta * 10.0))
	_phase = fmod(_phase + delta * TAU * 2.1 * _move, TAU)
	var step := sin(_phase)
	var bounce := absf(cos(_phase))
	var breath := sin(_t * 2.0)
	var thrust := cast * cast * (3.0 - 2.0 * cast)
	_shift("torso", Vector3(0.0, bounce * 0.04 * _move + breath * 0.006, 0.0))
	_turn("torso", Vector3(0.13 * _move + thrust * 0.14, 0.0, step * 0.035 * _move))
	_turn("foot_r", Vector3(step * 0.8 * _move, 0.0, 0.0))
	_turn("foot_l", Vector3(-step * 0.8 * _move, 0.0, 0.0))
	_shift("foot_r", Vector3(0.0, maxf(0.0, cos(_phase)) * 0.035 * _move, 0.0))
	_shift("foot_l", Vector3(0.0, maxf(0.0, -cos(_phase)) * 0.035 * _move, 0.0))
	_turn("arm_l", Vector3(step * 0.55 * _move, 0.0, 0.0))
	# 施法時法杖往前點，蓄能時微微舉高。
	_turn("arm_r", Vector3(-thrust * 0.55 - charge * 0.25, 0.0, 0.0))
	_turn("staff", Vector3(thrust * 0.85 + charge * 0.2, 0.0, 0.0))
	_shift("staff", Vector3(0.0, charge * 0.05 + thrust * 0.04, thrust * 0.1))
	_turn("head", Vector3(-0.06 * _move + breath * 0.012, 0.0, -step * 0.03 * _move))
	# 帽子比身體慢半拍，帽尖再慢一點。
	_turn("hat", Vector3(-0.06 * _move + sin(_phase * 2.0 - 0.9) * 0.03 * _move, 0.0, 0.0))
	_turn("tip", Vector3(0.0, 0.0, sin(_phase * 2.0 - 1.7) * 0.16 * _move + sin(_t * 1.6) * 0.04))
	var roll: float = state.get("roll", 0.0)
	if roll > 0.0:
		_spin("all", roll * TAU, 0.5)
	_down = lerpf(_down, 1.0 if state.get("downed", false) else 0.0, 1.0 - exp(-delta * 9.0))
	if _down > 0.001:
		_spin("all", -PI * 0.5 * _down, 0.0)
		_shift("all", Vector3(0.0, 0.2 * _down, 0.0))
	_light_up(maxf(charge, thrust))


## moving、hop 0–1（離地高度比例）、impact 0–1（剛出手為 1）。
func _slime(delta: float, state: Dictionary) -> void:
	var hop: float = state.get("hop", 0.0)
	var impact: float = state.get("impact", 0.0)
	var moving: bool = state.get("moving", false)
	# 空中拉長，落地那一瞬間壓扁。
	var target := hop * 0.26
	if moving and hop < 0.3:
		target = -0.22 * (1.0 - hop / 0.3)
	_squash = lerpf(_squash, target, 1.0 - exp(-delta * 24.0))
	var tall := 1.0 + _squash + (0.0 if moving else sin(_t * 2.6) * 0.035)
	var wide := 1.0 / sqrt(tall)
	var body: Node3D = joints.body
	body.scale = Vector3(wide, tall, wide * (1.0 + impact * 0.3))
	body.position.z += impact * impact * 0.2
	_turn("crest", Vector3(-hop * 0.4 + sin(_t * 3.0) * 0.05, 0.0, sin(_t * 2.2) * 0.04))
	(joints.mouth as Node3D).visible = impact > 0.45
	var squint := clampf(1.0 + _squash * 3.2, 0.3, 1.0)
	for key: String in ["eye_r", "eye_l"]:
		(joints[key] as Node3D).scale = Vector3(1.0, squint, 1.0)


## moving、stride（步幅相位，弧度）、impact 0–1、armored。
func _golem(delta: float, state: Dictionary) -> void:
	_move = lerpf(_move, 1.0 if state.get("moving", false) else 0.0, 1.0 - exp(-delta * 9.0))
	var stride: float = state.get("stride", 0.0)
	var impact: float = state.get("impact", 0.0)
	var step := sin(stride)
	var hit := impact * impact * (3.0 - 2.0 * impact)
	var breath := sin(_t * 1.8)
	_turn("leg_r", Vector3(step * 0.55 * _move, 0.0, 0.0))
	_turn("leg_l", Vector3(-step * 0.55 * _move, 0.0, 0.0))
	_shift("leg_r", Vector3(0.0, maxf(0.0, cos(stride)) * 0.06 * _move, 0.0))
	_shift("leg_l", Vector3(0.0, maxf(0.0, -cos(stride)) * 0.06 * _move, 0.0))
	_shift("torso", Vector3(0.0, absf(cos(stride)) * 0.03 * _move + breath * 0.008, 0.0))
	_turn("torso", Vector3(0.05 * _move + hit * 0.3, 0.0, step * 0.07 * _move))
	_turn("head", Vector3(-hit * 0.15 + breath * 0.012, 0.0, -step * 0.04 * _move))
	# 右拳往前下方砸，左臂往後帶。
	_turn("arm_r", Vector3(-step * 0.45 * _move - hit * 1.35, 0.0, 0.0))
	_turn("arm_l", Vector3(step * 0.45 * _move + hit * 0.3, 0.0, 0.0))
	var armored: bool = state.get("armored", true)
	for key: String in ["mantle_r", "mantle_l"]:
		(joints[key] as Node3D).visible = armored


## power 0–1：蓄能時翼片張開、瞳孔變亮。
func _watcher(state: Dictionary) -> void:
	var power: float = state.get("power", 0.0)
	_turn("core", Vector3(sin(_t * 1.3) * 0.05, 0.0, sin(_t * 1.7) * 0.05))
	for side: String in ["r", "l"]:
		var s := -1.0 if side == "r" else 1.0
		for i in 3:
			var key := "wing_%s%d" % [side, i]
			if not joints.has(key):
				continue
			var flex := sin(_t * 3.2 + i * 0.9) * 0.05
			# 上下兩片往外張，中間那片伸長。
			_turn(key, Vector3(0.0, -s * power * 0.25, s * (1 - i) * (power * 0.3 + flex) + s * flex * 0.5))
			(joints[key] as Node3D).scale *= 1.0 + power * 0.2
	(joints.iris as Node3D).scale *= 1.0 + power * 0.12
	_light_up(power)
