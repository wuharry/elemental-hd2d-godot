class_name ElementalEnemy
extends CharacterBody3D
## 冒險路線元素怪物（嚴守 BLUEPRINT A1–A8：純方塊／三角柱體素剪影、scale = 1、32 px/m 最近鄰貼圖）。
## 三大原型皆圍繞「元素組招／主動融合／地形互動」設計（rules.md 第 8 節）：
## - mire_slime（潮汐軟泥）：天生潮濕，群聚水窪；火難燒動，怕雷雙圈連鎖與冰凍碎冰。
## - stone_golem（覆甲岩衛）：開場披石甲（80% 減傷）；怕水沖融化泥→火烤石化→重土破殼，或碎石射線削甲。
## - frost_sentinel / ember_sentinel（霜晶／餘燼魔眼）：蓄能遠程射擊；怕屬性護盾、霧遮蔽鎖定、或蒸汽／水束推落裂谷地形殺。

signal defeated(enemy: ElementalEnemy, by_fall: bool)
signal bolt_fired(enemy: ElementalEnemy, element: int, origin: Vector3, direction: Vector3)

const AGGRO_RANGE := 8.5
const LEASH_RANGE := 11.5

var kind := "mire_slime"
var display_title := "潮汐軟泥"
var combat_state := CombatState.new()
var is_metal := false
var home := Vector3.ZERO
var terrain: SceneDef
var _body: Node3D
var _meshes: Array[MeshInstance3D] = []
var _armor_plates: Array[MeshInstance3D] = []
var _charge_core: MeshInstance3D
var _dry_mat: Material
var _wet_mat: Material
var _mud_mat: Material
var _petrified_mat: Material
var _wet_puddle: MeshInstance3D
var _burn_root: Node3D
var _burn_flames: Array[MeshInstance3D] = []
var _freeze_root: Node3D
var _time := 0.0
var _hit_flash := 0.0
var _attack_cd := 1.6
var _charging := 0.0
var _falling := false
var _fall_time := 0.0
var _dead := false
var _move_speed := 2.1
var _attack_element := Elements.Type.WATER
var _melee_range := 1.35
var _ranged := false


func configure(enemy_kind: String, spawn_xz: Vector2, scene_def: SceneDef) -> void:
	kind = enemy_kind
	terrain = scene_def
	home = Vector3(spawn_xz.x, 0.0, spawn_xz.y)
	position = home
	match kind:
		"stone_golem":
			display_title = "覆甲岩衛"
			combat_state.max_health = 72.0
			combat_state.health = 72.0
			combat_state.shield_duration = 999.0
			combat_state.activate_shield(Elements.Type.EARTH)
			_move_speed = 1.45
			_attack_element = Elements.Type.EARTH
			_melee_range = 1.55
		"frost_sentinel":
			display_title = "霜晶魔眼"
			combat_state.max_health = 52.0
			combat_state.health = 52.0
			_move_speed = 1.65
			_attack_element = Elements.Type.ICE
			_ranged = true
		"ember_sentinel":
			display_title = "餘燼魔眼"
			combat_state.max_health = 56.0
			combat_state.health = 56.0
			_move_speed = 1.65
			_attack_element = Elements.Type.FIRE
			_ranged = true
			is_metal = true
		_:
			kind = "mire_slime"
			display_title = "潮汐軟泥"
			combat_state.max_health = 46.0
			combat_state.health = 46.0
			combat_state.statuses["wet"] = 999.0
			_move_speed = 2.25
			_attack_element = Elements.Type.WATER
			_melee_range = 1.25


func _ready() -> void:
	add_to_group("elemental_enemies")
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.86, 1.38, 0.86) if kind == "stone_golem" else Vector3(0.72, 1.10, 0.72)
	col.shape = box
	col.position.y = box.size.y * 0.5
	add_child(col)

	_body = Node3D.new()
	add_child(_body)
	_mud_mat = Mats.tri("dirt", Color("#58402c"), 0.22, 1.0)
	_petrified_mat = Mats.tri("stone_wall", Color("#9e8f7e"), 0.86, 1.0)
	_build_visual()
	_build_status_fx()
	combat_state.changed.connect(_refresh_visual)
	_refresh_visual()


func _build_visual() -> void:
	var eye_dark := Mats.flat(Color("#1e1628"))
	var eye_glow := Mats.altar_energy(Color("#fff4b8"), 2.0)
	match kind:
		"stone_golem":
			_dry_mat = Mats.tri("stone_wall", Color("#8a8394"))
			_wet_mat = Mats.tri("stone_wall", Color("#505c72"), 0.16, 1.0)
			_meshes.append(Build.box(_body, Vector3(0.24, 0.42, 0.26), Vector3(-0.20, 0.21, 0), _dry_mat))
			_meshes.append(Build.box(_body, Vector3(0.24, 0.42, 0.26), Vector3(0.20, 0.21, 0), _dry_mat))
			_meshes.append(Build.box(_body, Vector3(0.74, 0.64, 0.48), Vector3(0, 0.72, 0), _dry_mat))
			_meshes.append(Build.box(_body, Vector3(0.42, 0.34, 0.38), Vector3(0, 1.20, 0.03), _dry_mat))
			_meshes.append(Build.box(_body, Vector3(0.24, 0.56, 0.26), Vector3(-0.50, 0.72, 0.04), _dry_mat))
			_meshes.append(Build.box(_body, Vector3(0.24, 0.56, 0.26), Vector3(0.50, 0.72, 0.04), _dry_mat))
			# 發光琥珀符文眼縫與肩部黃銅鉚釘
			Build.box(_body, Vector3(0.26, 0.08, 0.04), Vector3(0, 1.22, 0.23), Mats.altar_energy(Color("#ffba4a"), 2.2))
			Build.box(_body, Vector3(0.28, 0.12, 0.32), Vector3(-0.50, 1.03, 0.04), Mats.metal(Color("#c6a66c")))
			Build.box(_body, Vector3(0.28, 0.12, 0.32), Vector3(0.50, 1.03, 0.04), Mats.metal(Color("#c6a66c")))
			# 環身懸浮石甲片（破甲後隱藏，讓玩家一眼看出石甲是否還在）
			var armor_mat := Mats.altar_earth()
			for i in 4:
				var a := float(i) * TAU / 4.0 + PI * 0.25
				var plate := Build.box(_body, Vector3(0.28, 0.42, 0.09), Vector3(cos(a) * 0.56, 0.74, sin(a) * 0.50),
					armor_mat, Vector3(0, rad_to_deg(-a + PI * 0.5), 0))
				_armor_plates.append(plate)
		"frost_sentinel", "ember_sentinel":
			var is_frost := kind == "frost_sentinel"
			_dry_mat = Mats.altar_ice(Vector3(0.52, 0.68, 0.52)) if is_frost else Mats.metal(Color("#6e5b66"))
			_wet_mat = Mats.tri("stone_wall", Color("#4e6a88"), 0.15, 1.0)
			var core_col := Color("#74e6ff") if is_frost else Color("#ff7438")
			_meshes.append(Build.prism(_body, Vector3(0.52, 0.46, 0.52), Vector3(0, 1.06, 0), _dry_mat))
			_meshes.append(Build.prism(_body, Vector3(0.48, 0.44, 0.48), Vector3(0, 0.62, 0), _dry_mat, Vector3(180, 0, 0)))
			_charge_core = Build.box(_body, Vector3(0.24, 0.24, 0.24), Vector3(0, 0.84, 0.18), Mats.altar_energy(core_col, 1.8))
			Build.box(_body, Vector3(0.10, 0.10, 0.04), Vector3(0, 0.84, 0.31), eye_dark)
			for i in 3:
				var a := float(i) * TAU / 3.0
				var fin := Build.prism(_body, Vector3(0.14, 0.36, 0.10), Vector3(cos(a) * 0.48, 0.86, sin(a) * 0.48), _dry_mat)
				_armor_plates.append(fin)
		_:
			# mire_slime：水潤藍青方塊史萊姆＋明亮水核＋Q版雙眼
			_dry_mat = Mats.tri("ice", Color("#46b2cc"), 0.14, 1.0)
			_wet_mat = _dry_mat
			_meshes.append(Build.box(_body, Vector3(0.68, 0.52, 0.64), Vector3(0, 0.26, 0), _dry_mat))
			_meshes.append(Build.box(_body, Vector3(0.52, 0.20, 0.48), Vector3(0, 0.58, 0), _dry_mat))
			Build.box(_body, Vector3(0.24, 0.22, 0.22), Vector3(0, 0.30, -0.02), Mats.altar_energy(Color("#7af0ff"), 1.6))
			Build.box(_body, Vector3(0.09, 0.11, 0.04), Vector3(-0.14, 0.36, 0.33), eye_dark)
			Build.box(_body, Vector3(0.09, 0.11, 0.04), Vector3(0.14, 0.36, 0.33), eye_dark)
			Build.box(_body, Vector3(0.04, 0.04, 0.05), Vector3(-0.12, 0.39, 0.34), eye_glow)
			Build.box(_body, Vector3(0.04, 0.04, 0.05), Vector3(0.16, 0.39, 0.34), eye_glow)


func _build_status_fx() -> void:
	_wet_puddle = Build.quad(self, Vector2(1.15, 1.15), Vector3(0, 0.03, 0),
		Mats.status_wet_puddle(), Vector3(-90.0, 0.0, 0.0))
	_wet_puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_burn_root = Node3D.new()
	add_child(_burn_root)
	for angle: float in [25.0, 115.0]:
		var flame := Build.box(_burn_root, Vector3(0.95, 1.10, 0.015625), Vector3(0, 0.76, 0),
			Mats.altar_surface("flame"), Vector3(0, angle, 0))
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_burn_flames.append(flame)

	_freeze_root = Node3D.new()
	add_child(_freeze_root)
	var ice_sz := Vector3(0.84, 1.24, 0.78)
	var crystal := Build.prism(_freeze_root, ice_sz, Vector3(0, 0.62, 0), Mats.altar_ice(ice_sz), Vector3(0, 15, 0))
	crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func step_ai(delta: float, player: Player, in_mist: bool, los_clear: bool) -> void:
	if _dead:
		return
	_time += delta
	_hit_flash = maxf(0.0, _hit_flash - delta * 4.0)
	if _falling:
		_fall_time += delta
		position.y -= 9.5 * delta
		_body.rotation.x += 5.0 * delta
		_body.rotation.z += 3.5 * delta
		if _fall_time >= 0.55:
			_die(true)
		return

	if kind == "mire_slime" and not combat_state.has_status("petrified") and not combat_state.has_status("frozen"):
		combat_state.statuses["wet"] = 4.0
	combat_state.tick(delta)
	if combat_state.health <= 0.0:
		_die(false)
		return

	if _wet_puddle.visible:
		_wet_puddle.set_instance_shader_parameter("effect_time", _time)
	if _burn_root.visible:
		for f in _burn_flames:
			f.set_instance_shader_parameter("effect_time", _time)

	# 環身石甲或魔眼浮翼動態
	for i in _armor_plates.size():
		var plate := _armor_plates[i]
		if kind == "stone_golem":
			var a := _time * 1.1 + float(i) * TAU / 4.0
			plate.position = Vector3(cos(a) * 0.56, 0.74 + sin(_time * 2.5 + i) * 0.04, sin(a) * 0.52)
			plate.rotation = Vector3(0, -a + PI * 0.5, 0)
		else:
			var a := _time * 1.8 + float(i) * TAU / 3.0
			plate.position = Vector3(cos(a) * 0.48, 0.86 + sin(_time * 3.0 + i) * 0.06, sin(a) * 0.48)
			plate.rotation = Vector3(0, -a, 0)

	if combat_state.is_immobilized():
		_charging = 0.0
		if combat_state.has_status("paralyzed"):
			_body.position.x = sin(_time * 48.0) * 0.045
		else:
			_body.position.x = 0.0
		return
	_body.position.x = 0.0

	if player == null or player.combat_state.health <= 0.0:
		return

	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	var dist_home := Vector2(global_position.x - home.x, global_position.z - home.z).length()
	_attack_cd = maxf(0.0, _attack_cd - delta)

	# 霧中隱蔽或超出索敵距離時回到巡邏原點
	if in_mist or dist > AGGRO_RANGE or dist_home > LEASH_RANGE:
		_charging = 0.0
		_update_charge_glow(false)
		if dist_home > 0.45:
			var back := (home - global_position)
			back.y = 0.0
			_step_move(back.normalized(), _effective_speed() * 0.75, delta)
		else:
			_animate_idle()
		return

	var dir := to_player.normalized() if dist > 0.01 else Vector3.BACK
	_body.rotation.y = atan2(dir.x, dir.z)

	if _ranged:
		if _charging > 0.0:
			_charging -= delta
			_update_charge_glow(true)
			if _charging <= 0.0 and los_clear:
				_update_charge_glow(false)
				_attack_cd = 2.3
				bolt_fired.emit(self, _attack_element, global_position + Vector3(0, 0.88, 0) + dir * 0.48, dir)
			return
		_update_charge_glow(false)
		if dist <= 6.8 and los_clear and _attack_cd <= 0.0:
			_charging = 0.92
			return
		if dist > 4.8:
			_step_move(dir, _effective_speed(), delta)
		elif dist < 2.6:
			_step_move(-dir, _effective_speed() * 0.7, delta)
		else:
			_animate_idle()
	else:
		if dist > _melee_range:
			_step_move(dir, _effective_speed(), delta)
		elif _attack_cd <= 0.0:
			_attack_cd = 1.65
			var dmg := 10.0 if kind == "stone_golem" else 7.0
			var elems: Array[int] = [_attack_element]
			player.combat_state.apply(elems, dmg)
			_body.position.z = 0.14


func _effective_speed() -> float:
	var spd := _move_speed
	if combat_state.has_status("mud") or combat_state.has_status("slow"):
		spd *= 0.5
	return spd


func _step_move(dir: Vector3, spd: float, delta: float) -> void:
	var step := dir * spd * delta
	var next_xz := Vector2(global_position.x + step.x, global_position.z + step.z)
	# 怪物自己走路不會主動跳崖；只有被玩家法術擊退／冰滑才會掉進裂谷！
	if terrain != null and ((terrain.is_void(next_xz) and not terrain.on_bridge(next_xz)) or absf(next_xz.x) > terrain.play_half.x - 0.8 or absf(next_xz.y) > terrain.play_half.y - 0.8):
		_animate_idle()
		return
	velocity = Vector3(dir.x * spd, 0.0, dir.z * spd)
	move_and_slide()
	position.y = 0.0
	if kind == "mire_slime":
		_body.position.y = absf(sin(_time * 8.5)) * 0.16
	elif kind == "stone_golem":
		_body.position.y = absf(sin(_time * 5.0)) * 0.05
	else:
		_body.position.y = 0.08 + sin(_time * 3.8) * 0.06
	_body.position.z = lerpf(_body.position.z, 0.0, delta * 8.0)


func _animate_idle() -> void:
	if kind == "mire_slime":
		_body.position.y = absf(sin(_time * 3.6)) * 0.06
	elif _ranged:
		_body.position.y = 0.08 + sin(_time * 3.2) * 0.06
	else:
		_body.position.y = 0.0


func _update_charge_glow(active: bool) -> void:
	if not is_instance_valid(_charge_core):
		return
	var col := Color("#a8f4ff") if kind == "frost_sentinel" else Color("#ff9a48")
	var energy := (3.1 + sin(_time * 24.0) * 0.6) if active else 1.7
	_charge_core.material_override = Mats.altar_energy(col, energy)


func take_spell(elements: Array[int], damage: float) -> Dictionary:
	if _dead or _falling or combat_state.health <= 0.0:
		return {}
	var result := combat_state.apply(elements, damage)
	_hit_flash = 1.0
	if combat_state.has_status("paralyzed") or String(result.get("reaction", "")).contains("petrified") \
			or String(result.get("reaction", "")).contains("frozen"):
		_charging = 0.0
		_update_charge_glow(false)
	_refresh_visual()
	if combat_state.health <= 0.0:
		_die(false)
	return result


## 法術推擊或冰凍滑行：若被推入裂谷／深淵空洞（is_void），觸發地形擊落秒殺！
func apply_push(offset: Vector3, allow_void_fall: bool = true) -> bool:
	if _dead or _falling or combat_state.has_status("rooted") or combat_state.has_status("petrified"):
		return false
	var push := Vector3(offset.x, 0.0, offset.z)
	# 冰凍目標變滑，被水／蒸汽／衝擊推擊時滑行距離放大 1.65 倍（spell_table.md 冰凍變滑規則）
	if combat_state.has_status("frozen"):
		push *= 1.65
	if push.length_squared() < 0.0004:
		return false
	var dest := global_position + push
	if terrain != null and terrain.is_void(Vector2(dest.x, dest.z)) and not terrain.on_bridge(Vector2(dest.x, dest.z)):
		if allow_void_fall:
			global_position = dest
			_falling = true
			_fall_time = 0.0
			return true
		return false
	if test_move(global_transform, push):
		return false
	global_position = dest
	return true


func _die(by_fall: bool) -> void:
	if _dead:
		return
	_dead = true
	combat_state.health = 0.0
	defeated.emit(self, by_fall)
	queue_free()


func _refresh_visual() -> void:
	var wet := combat_state.is_wet_conductive()
	var mat := _dry_mat
	if combat_state.has_status("petrified"):
		mat = _petrified_mat
	elif combat_state.has_status("mud"):
		mat = _mud_mat
	elif wet and kind != "mire_slime":
		mat = _wet_mat
	for mi in _meshes:
		if is_instance_valid(mi):
			mi.material_override = mat
	if kind == "stone_golem":
		var has_armor := combat_state.shield_element == Elements.Type.EARTH and combat_state.shield_remaining > 0.0 and combat_state.shield_hp > 0.0
		for plate in _armor_plates:
			if is_instance_valid(plate):
				plate.visible = has_armor
	if is_instance_valid(_wet_puddle):
		_wet_puddle.visible = wet and not combat_state.has_status("petrified")
	if is_instance_valid(_burn_root):
		_burn_root.visible = combat_state.has_status("burning") or combat_state.has_status("heavy_burning")
	if is_instance_valid(_freeze_root):
		_freeze_root.visible = combat_state.has_status("frozen")
