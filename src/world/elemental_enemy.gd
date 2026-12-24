class_name ElementalEnemy
extends CharacterBody3D
## 冒險路線元素怪物。CreatureSprite 處理像素紙片外觀和動作，碰撞與戰鬥由本體處理。
## 三大原型皆圍繞「元素組招／主動融合／地形互動」設計（rules.md 第 8 節）：
## - mire_slime（潮汐軟泥）：天生潮濕，群聚水窪；火難燒動，怕雷雙圈連鎖與冰凍碎冰。
## - stone_golem（覆甲岩衛）：開場披石甲（80% 減傷）；怕水沖融化泥→火烤石化→重土破殼，或碎石射線削甲。
## - frost_sentinel / ember_sentinel（霜晶／餘燼魔眼）：蓄能遠程射擊；怕屬性護盾、霧遮蔽鎖定、或蒸汽／水束推落裂谷地形殺。

signal defeated(enemy: ElementalEnemy, by_fall: bool)
signal bolt_fired(enemy: ElementalEnemy, element: int, origin: Vector3, direction: Vector3)

signal noticed(enemy: ElementalEnemy, point: Vector2, confirmed: bool)

const State := EnemyAwareness.State
const CreatureSprite := preload("res://src/world/creature_sprite.gd")
const CHARGE_SECONDS := 0.92

var awareness: EnemyAwareness
var rank := "normal"
## 本區遭遇的固定編號。重生的同一隻怪沿用，賞金不重複付。
var bounty := ""
var notice_time := 0.0
var _stalled := 0.0
var _blocked := false
var _detour := PackedVector2Array()
var _detour_goal := Vector2.INF
var _clock := 0.0

var kind := "mire_slime"
var display_title := "潮汐軟泥"
var combat_state := CombatState.new()
var is_metal := false
var home := Vector3.ZERO
var terrain: SceneDef
var _body: CreatureSprite
var _wet_puddle: MeshInstance3D
var _burn_root: Node3D
var _burn_flames: Array[MeshInstance3D] = []
var _freeze_root: Node3D
var _time := 0.0
@onready var recoil := preload("res://src/world/spell_recoil.gd").new()
var _attack_cd := 1.6
var _charging := 0.0
var _falling := false
var _fall_time := 0.0
var _dead := false
var _move_speed := 2.1
var _attack_element := Elements.Type.WATER
var _melee_range := 1.35
var _ranged := false


func configure(enemy_kind: String, spawn_xz: Vector2, scene_def: SceneDef, spec: Dictionary = {}) -> void:
	kind = enemy_kind
	rank = spec.get("rank", "normal")
	combat_state.undead = spec.get("undead", false)
	var large := kind == "stone_golem" or rank == "boss"
	combat_state.ignition_threshold = maxi(1, spec.get("ignition_threshold", 2 if large else 1))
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

	awareness = EnemyAwareness.new(kind, spawn_xz, spec)
	for i in range(awareness.patrol.size() - 1, -1, -1):
		if not EnemyPath.walkable(terrain, awareness.patrol[i]):
			awareness.patrol.remove_at(i)
	if awareness.patrol.is_empty():
		awareness.state = State.IDLE


func _ready() -> void:
	add_to_group("elemental_enemies")
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.86, 1.38, 0.86) if kind == "stone_golem" else Vector3(0.72, 1.10, 0.72)
	col.shape = box
	col.position.y = box.size.y * 0.5
	add_child(col)

	_body = CreatureSprite.new()
	add_child(recoil)
	recoil.add_child(_body)
	_body.setup(kind)
	_body.rotation.y = atan2(awareness.facing.x, awareness.facing.y)
	_build_status_fx()
	combat_state.changed.connect(_refresh_visual)
	_refresh_visual()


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


func active() -> bool:
	return not _dead and not _falling and combat_state.health > 0.0


func _signal_attention(point: Vector2, confirmed: bool, broadcast: bool) -> void:
	notice_time = 0.78 if confirmed else 0.62
	if broadcast:
		noticed.emit(self, point, confirmed)


func investigate(point: Vector2, now: float, report_id := 0) -> void:
	if not active() or combat_state.is_immobilized():
		return
	var calm := awareness.resting()
	if awareness.investigate(point, now, report_id) and calm:
		_signal_attention(point, false, report_id == 0)


func _cancel_charge() -> void:
	if _charging > 0.0:
		_charging = 0.0
		_body.pose(_time, 0.0, 0.0, 0.0)


func step_ai(delta: float, player: Player, now: float, visible: Vector2, fog: bool) -> void:
	var previous := position
	_step_behavior(delta, player, now, visible, fog)
	if active() and not combat_state.is_immobilized():
		var power := 1.0 - 0.82 * _charging / CHARGE_SECONDS if _charging > 0.0 else 0.0
		_body.pose(_time, delta, position.distance_to(previous), power)
		if awareness.state == State.SUSPICIOUS:
			_body.position.y += 0.09


func _step_behavior(delta: float, player: Player, now: float, visible: Vector2, fog: bool) -> void:
	if _dead:
		return
	_time += delta
	_clock = now
	notice_time = maxf(0.0, notice_time - delta)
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

	if combat_state.is_immobilized():
		_cancel_charge()
		if combat_state.has_status("paralyzed"):
			_body.position.x = sin(_time * 48.0) * 0.045
		else:
			_body.position.x = 0.0
		return
	_body.position.x = 0.0

	var here := Vector2(global_position.x, global_position.z)
	if combat_state.has_status("confused"):
		_cancel_charge()
		awareness.facing = awareness.facing.rotated(2.7 * delta)
		_body.rotation.y = atan2(awareness.facing.x, awareness.facing.y)
		_step_move(Vector3(awareness.facing.x, 0, awareness.facing.y), _effective_speed() * 0.45, delta)
		return
	var previous := awareness.state
	var calm := awareness.resting()
	_attack_cd = maxf(0.0, _attack_cd - delta)
	awareness.advance(delta, now, here, visible, fog, _blocked)
	_blocked = false
	if previous != awareness.state:
		_detour.clear()
		_stalled = 0.0
		if awareness.state == State.CHASE:
			_signal_attention(visible, true, true)
		elif calm and awareness.state == State.SUSPICIOUS:
			_signal_attention(visible, false, true)
		elif awareness.state in [State.RETURN, State.SEARCH]:
			notice_time = 0.0
	_body.rotation.y = atan2(awareness.facing.x, awareness.facing.y)
	if awareness.state != State.CHASE:
		_cancel_charge()
		if awareness.goal.is_finite():
			var speed := 0.6 if awareness.state == State.PATROL else 0.85
			_walk_to(awareness.goal, speed, delta)
		return

	# 本幀確認通過視角與遮擋檢查才出手，蓄能最後一幀也相同。
	var offset := visible - here
	var dist := offset.length()
	var dir := Vector3(offset.x, 0, offset.y).normalized()
	if _ranged:
		if _charging > 0.0:
			_charging -= delta
			if _charging <= 0.0:
				_attack_cd = 2.3
				bolt_fired.emit(self, _attack_element, global_position + Vector3.UP * 0.88 + dir * 0.48, dir)
			return
		if dist <= 6.8 and _attack_cd <= 0.0:
			_charging = CHARGE_SECONDS
			return
		if dist > 4.8:
			_walk_to(visible, 1.0, delta)
		elif dist < 2.6:
			_step_move(-dir, _effective_speed() * 0.7, delta)
	elif dist > _melee_range:
		_walk_to(visible, 1.0, delta)
	elif _attack_cd <= 0.0:
		_attack_cd = 1.65
		var dmg := 10.0 if kind == "stone_golem" else 7.0
		var elems: Array[int] = [_attack_element]
		if not player.physical.evading():
			player.combat_state.apply(elems, dmg)
		_body.strike()


func _walk_to(goal: Vector2, speed: float, delta: float) -> void:
	var here := Vector2(global_position.x, global_position.z)
	if awareness.role == "guard" and awareness.state != State.RETURN:
		return
	if not _detour.is_empty() and goal.distance_to(_detour_goal) > 0.8:
		_detour.clear()
	while not _detour.is_empty() and here.distance_to(_detour[0]) < 0.13:
		_detour.remove_at(0)
	var target := goal if _detour.is_empty() else _detour[0]
	var forward := here.direction_to(target)
	if _detour.is_empty() and awareness.facing.dot(forward) < 0.45:
		return
	if not _detour.is_empty() and awareness.state != State.CHASE:
		awareness.facing = forward
		_body.rotation.y = atan2(forward.x, forward.y)
	_step_move(Vector3(forward.x, 0, forward.y), _effective_speed() * speed, delta)
	var after := Vector2(global_position.x, global_position.z)
	if here.distance_to(target) - after.distance_to(target) > delta * 0.08:
		_stalled = 0.0
		return
	_stalled += delta
	if _stalled >= 0.25:
		_stalled = 0.0
		_detour = EnemyPath.detour(self, terrain, awareness.home, goal)
		_detour_goal = goal
		_blocked = _detour.is_empty()


func _effective_speed() -> float:
	var spd := _move_speed
	if combat_state.has_status("mud") or combat_state.has_status("slow"):
		spd *= 0.5
	return spd


func _step_move(dir: Vector3, spd: float, delta: float) -> void:
	# 手裡劍只能制止前進，仍可轉向、示警及出招。
	if combat_state.has_status("halted"):
		return
	var step := dir * spd * delta
	var next_xz := Vector2(global_position.x + step.x, global_position.z + step.z)
	# 怪物自己走路不會主動跳崖；只有被玩家法術擊退／冰滑才會掉進裂谷！
	if not EnemyPath.walkable(terrain, next_xz):
		return
	velocity = Vector3(dir.x * spd, 0.0, dir.z * spd)
	move_and_slide()
	position.y = 0.0


func _unprotected() -> bool:
	return active() and rank == "normal" and not combat_state.has_stone_armor() \
		and not combat_state.has_status("petrified")


func can_setup_execution() -> bool:
	var after: float = combat_state.health - PhysicalCombat.MOVES[PhysicalCombat.Action.HEAVY].damage
	return _unprotected() and after > 0 and after <= combat_state.max_health * PhysicalCombat.EXECUTE_RATIO


func can_execute() -> bool:
	return _unprotected() and combat_state.health <= combat_state.max_health * PhysicalCombat.EXECUTE_RATIO


## 只有從未察覺的閒置或巡邏怪物才有機會。石甲照常吸收傷害，精英與石甲不疊乘。
func ambush_damage() -> float:
	if not active() or not awareness.resting() or combat_state.has_status("petrified"):
		return 0.0
	if rank == "elite" or (rank == "normal" and combat_state.has_stone_armor()):
		return 2.0 * PhysicalCombat.MOVES[PhysicalCombat.Action.HEAVY].damage
	return combat_state.health if rank == "normal" else 0.0


func take_physical(damage: float, incoming: Vector3, ambush := false) -> void:
	if not active():
		return
	var dealt := combat_state.apply_physical(damage)
	# 成功刺殺的目標不能在死亡後向整群通報。其他怪物仍依各自感知行動。
	if ambush and combat_state.health <= 0.0:
		_die(false)
		return
	_respond_to_hit(dealt, incoming)


func take_spell(elements: Array[int], damage: float, incoming := Vector3.ZERO, stone_bonus := 0.0) -> Dictionary:
	if _dead or _falling or combat_state.health <= 0.0:
		return {}
	var result := combat_state.apply(elements, damage, stone_bonus)
	if combat_state.has_status("paralyzed") or String(result.get("reaction", "")).contains("petrified") \
			or String(result.get("reaction", "")).contains("frozen"):
		_cancel_charge()
	_respond_to_hit(result.damage, incoming)
	return result


func _respond_to_hit(damage: float, incoming: Vector3) -> void:
	if damage > 0.0:
		combat_state.statuses.erase("sleep")
		# 只回頭查看入射方向一公尺處，不洩漏玩家位置。
		var impact := Vector2(global_position.x, global_position.z)
		investigate(impact - Vector2(incoming.x, incoming.z).normalized(), _clock)
	_refresh_visual()
	if combat_state.health <= 0.0:
		_die(false)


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
	_body.apply_state(combat_state)
	if is_instance_valid(_wet_puddle):
		_wet_puddle.visible = wet and not combat_state.has_status("petrified")
	if is_instance_valid(_burn_root):
		_burn_root.visible = combat_state.has_status("burning") or combat_state.has_status("heavy_burning")
	if is_instance_valid(_freeze_root):
		_freeze_root.visible = combat_state.has_status("frozen")
