extends Node3D
## 只帶動腳底以上的模型。碰撞、尋路、施法和狀態倒數始終照原速運行。
const HOLD := 0.032
const RECOVER := 0.155
var _elapsed := 0.0
var _axis := Vector3.RIGHT
var _angle := 0.0


func _ready() -> void:
	reset()


func kick(incoming: Vector3, strength: float) -> void:
	var flat := Vector3(incoming.x, 0, incoming.z)
	if flat.is_zero_approx() or strength <= 0.0:
		return
	_axis = Vector3.UP.cross(flat.normalized())
	_angle = deg_to_rad(10.0) * clampf(strength, 0.0, 1.0)
	_elapsed = 0.0
	basis = Basis(_axis, _angle)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < HOLD:
		return
	var t := (_elapsed - HOLD) / RECOVER
	if t >= 1.0:
		reset()
	else:
		# 短促地停在受力方向，回彈略過中線。
		basis = Basis(_axis, _angle * (1.0 - t) * (1.0 - t) * (1.0 - 3.4 * t))


func reset() -> void:
	basis = Basis.IDENTITY
	set_physics_process(false)
