class_name CameraRig
extends Node3D
## 斜俯視鏡頭：窄視角拉遠拍 + 近、遠兩段景深，做出微縮模型的感覺。
## 對焦永遠在跟隨目標（角色）身上。

@export var target: Node3D
@export var yaw_deg := 22.0
@export var pitch_deg := 33.0
@export var distance := 30.0
@export var fov := 25.0
## 鏡頭看的點相對角色的偏移：往畫面深處看一點，讓房子完整入鏡。
@export var look_offset := Vector3(0.0, 1.0, -2.2)
@export var follow_speed := 5.0
## 角色被送回入口這類瞬移超過此距離時直接切鏡，不橫掃整張地圖。
@export var snap_distance := 12.0
## 對焦點前後各多少公尺內是清楚的。
@export var focus_near := 3.5
@export var focus_far := 4.5
@export var blur_amount := 0.16
@export var reveal_foliage := true

var camera: Camera3D
var follow_limit := Vector2.INF
var attrs: CameraAttributesPractical
var _shake := 0.0
var _shake_clock := 0.0
var _road_angle := 0.0
var _turn_start := 0.0
var _turn_left := 0.0
var _turn_duration := 1.0


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = fov
	camera.near = 1.0
	camera.far = 260.0
	add_child(camera)
	attrs = CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_near_enabled = true
	attrs.dof_blur_amount = blur_amount
	camera.attributes = attrs
	_update_offsets()
	if target:
		global_position = follow_point()
	camera.make_current()


## 小屋靠牆時把視線留在房間內，仍以同一俯角跟隨角色。
func follow_point() -> Vector3:
	var point := target.global_position + look_offset.rotated(Vector3.UP, _road_angle)
	point.x = clampf(point.x, -follow_limit.x, follow_limit.x)
	point.z = clampf(point.z, -follow_limit.y, follow_limit.y)
	return point


func _update_offsets() -> void:
	rotation = Vector3(0, yaw(), 0)
	var p := deg_to_rad(pitch_deg)
	# 命中震動只挪鏡頭本身幾公分，不動跟隨點，對焦仍在角色身上。
	camera.position = Vector3(0, sin(p), cos(p)) * distance \
		+ Vector3(sin(_shake_clock * 61.0), cos(_shake_clock * 47.0), 0.0) * _shake
	camera.rotation_degrees = Vector3(-pitch_deg, 0, 0)
	camera.fov = fov
	attrs.dof_blur_amount = blur_amount
	attrs.dof_blur_near_distance = distance - focus_near
	attrs.dof_blur_near_transition = 4.0
	attrs.dof_blur_far_distance = distance + focus_far
	attrs.dof_blur_far_transition = 9.0


## 法術命中時的輕微震動；strength 0–1，上限約 7 公分，四分之一秒內衰減完。
func shake(strength: float) -> void:
	_shake = maxf(_shake, clampf(strength, 0.0, 1.0) * 0.07)


## 用與玩家相同的剛體變換換座標。換區這一幀保留畫面構圖和跟隨的慣性。
func rebase_road(at: Vector3, turn: float) -> void:
	global_position = at
	_road_angle = wrapf(_road_angle + turn, -PI, PI)
	# 兩側出口同向時，兩條半圈等長。讓相機經過房間內側，避開外牆。
	if is_equal_approx(absf(_road_angle), PI) and target:
		_road_angle = PI if target.global_position.x < 0.0 else -PI
	_turn_start = _road_angle
	_turn_duration = maxf(1.2, absf(_turn_start) * 0.78)
	_turn_left = _turn_duration if not is_zero_approx(_turn_start) else 0.0
	_update_offsets()


func reset_road() -> void:
	_road_angle = 0.0
	_turn_left = 0.0
	_update_offsets()


func _process(delta: float) -> void:
	if _turn_left > 0.0:
		_turn_left = maxf(0.0, _turn_left - delta)
		_road_angle = _turn_start * smoothstep(0.0, _turn_duration, _turn_left)
	_shake_clock += delta
	_shake *= exp(-14.0 * delta)
	if target:
		var goal := follow_point()
		if global_position.distance_to(goal) > snap_distance:
			global_position = goal
		else:
			global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))
	_update_offsets()
	if target:
		RenderingServer.global_shader_parameter_set("foliage_focus", target.global_position + Vector3(0, 0.85, 0))
		RenderingServer.global_shader_parameter_set("foliage_eye", camera.global_position)
		RenderingServer.global_shader_parameter_set("foliage_reveal", 1.0 if reveal_foliage else 0.0)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("foliage_reveal", 0.0)


## 鏡頭水平朝向（弧度），給角色把搖桿方向轉成世界方向用。
func yaw() -> float:
	return deg_to_rad(yaw_deg) + _road_angle
