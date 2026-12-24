class_name TrainingTarget
extends StaticBody3D
## 木樁與金屬測試標的；受傷與狀態仍由純 CombatState 決定。
## 狀態視覺參考 Magicka：潮濕時身體變深、反光，中毒冒毒泡、纏繞生藤。
## 燃燒的火、滴落的水與凍住身體的冰由 SpellRuntime 交給特效層畫。

var combat_state := CombatState.new()
var is_metal := false
var home := Vector3.ZERO
@onready var recoil := preload("res://src/world/spell_recoil.gd").new()
var _bars: Array[MeshInstance3D] = []
var _body: Node3D
var _body_meshes: Array[MeshInstance3D] = []
var _dry_mat: Material
var _wet_mat: Material
var _mud_mat: Material
var _petrified_mat: Material
var _poison_root: Node3D
var _poison_bubbles: Array[MeshInstance3D] = []
var _root_vines: Node3D
var _reset_after := 0.0
var _time := 0.0


func _ready() -> void:
	add_to_group("training_targets")
	home = position
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.75, 1.55, 0.45)
	shape.shape = box
	shape.position.y = 0.775
	add_child(shape)

	_body = Node3D.new()
	add_child(recoil)
	recoil.add_child(_body)
	_dry_mat = Mats.metal(Color("#a1a9b4")) if is_metal else Mats.tri("planks", Color("#ac8354"))
	# 濕透材質：大幅降粗糙度並加深冷藍水潤感（Magicka 濕身質感）
	_wet_mat = Mats.tri("stone_wall", Color("#566c86"), 0.14, 0.9) if is_metal \
		else Mats.tri("planks", Color("#5e4b45"), 0.14, 1.1)
	_mud_mat = Mats.tri("dirt", Color("#5a412d"), 0.22, 1.0)
	_petrified_mat = Mats.tri("stone_wall", Color("#9b8c7c"), 0.85, 1.0)

	for spec: Array in [
		[Vector3(0.18, 1.1, 0.18), Vector3(0, 0.55, 0)],
		[Vector3(0.95, 0.18, 0.22), Vector3(0, 1.0, 0)],
		[Vector3(0.56, 0.62, 0.36), Vector3(0, 1.0, 0)],
		[Vector3(0.35, 0.32, 0.32), Vector3(0, 1.48, 0)],
	]:
		_body_meshes.append(Build.box(_body, spec[0], spec[1], _dry_mat))
	Build.box(_body, Vector3(0.22, 0.22, 0.035), Vector3(0, 1.1, 0.20), Mats.flat(Color("#8d3f41")))
	Build.box(_body, Vector3(0.12, 0.12, 0.04), Vector3(0, 1.1, 0.23), Mats.flat(Color("#e9d3a5")))

	for i in 10:
		_bars.append(Build.box(self, Vector3(0.055, 0.055, 0.055), Vector3(-0.31 + i * 0.068, 1.92, 0),
			Mats.altar_energy(Color("#8dd58b"), 1.1)))

	_build_status_fx()
	combat_state.changed.connect(_refresh)
	_refresh()


func _build_status_fx() -> void:
	# 中毒：湧升的螢光毒泡
	_poison_root = Node3D.new()
	_poison_root.name = "PoisonStatusFX"
	add_child(_poison_root)
	for i in 6:
		var bubble := Build.box(_poison_root, Vector3(0.065, 0.065, 0.065), Vector3.ZERO,
			Mats.altar_energy(Color("#a8e840") if i % 2 == 0 else Color("#d8ff72"), 2.2))
		bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_poison_bubbles.append(bubble)

	# 纏繞：環抱底座的木質藤蔓
	_root_vines = Node3D.new()
	_root_vines.name = "RootedStatusFX"
	add_child(_root_vines)
	var vine_mat := Mats.tri("bark", Color("#6da856"))
	for i in 4:
		var a := float(i) * TAU / 4.0
		Build.box(_root_vines, Vector3(0.11, 0.62, 0.11), Vector3(cos(a) * 0.28, 0.30, sin(a) * 0.28),
			vine_mat, Vector3(14 * sin(a), rad_to_deg(-a), 14 * cos(a)))


func _physics_process(delta: float) -> void:
	_time += delta
	combat_state.tick(delta)
	if combat_state.health <= 0:
		_reset_after += delta
		_body.rotation.z = lerpf(_body.rotation.z, 1.25, delta * 5)
		if _reset_after >= 2.5:
			reset_target()
	else:
		_body.rotation.z = sin(_time * 10) * _reset_after * 0.04
		_reset_after = maxf(0, _reset_after - delta)
	_animate_status_fx()


func _animate_status_fx() -> void:
	if _poison_root.visible:
		for i in _poison_bubbles.size():
			var p := fposmod(_time * 0.72 + float(i) / 6.0, 1.0)
			var a := float(i) * TAU / 6.0 + sin(_time * 2.0 + i) * 0.4
			_poison_bubbles[i].position = Vector3(cos(a) * 0.34, 0.35 + p * 1.35, sin(a) * 0.30)


func take_physical(damage: float) -> void:
	if combat_state.apply_physical(damage) > 0.0:
		_reset_after = 0.35


func take_spell(elements: Array[int], damage: float, stone_bonus := 0.0) -> Dictionary:
	if combat_state.health <= 0:
		return {}
	var result := combat_state.apply(elements, damage, stone_bonus)
	_reset_after = 0.35
	_refresh()
	return result


func reset_target() -> void:
	combat_state.reset()
	recoil.reset()
	position = home
	_reset_after = 0.0
	_body.rotation = Vector3.ZERO
	combat_state.changed.emit()


func _refresh() -> void:
	for i in _bars.size():
		_bars[i].visible = combat_state.health > i * combat_state.max_health / 10.0
	var wet := combat_state.is_wet_conductive()
	var body_mat := _dry_mat
	if combat_state.has_status("petrified"):
		body_mat = _petrified_mat
	elif combat_state.has_status("mud"):
		body_mat = _mud_mat
	elif wet:
		body_mat = _wet_mat
	for mi in _body_meshes:
		mi.material_override = body_mat
	_poison_root.visible = combat_state.has_status("poisoned")
	_root_vines.visible = combat_state.has_status("rooted")
	_animate_status_fx()
