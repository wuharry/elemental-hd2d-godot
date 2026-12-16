class_name PhysicalRuntime
extends Node3D
## 只在使用物理職業時建立，與法師共用遭遇、訓練標的、地形與鏡頭回饋。
const Action := PhysicalCombat.Action
const TRAILS := preload("res://assets/fx/physical.png")
const SWING := preload("res://assets/audio/swing.wav")
const FINISH := preload("res://assets/audio/sword-unsheathe2.wav")
const LIGHT := preload("res://assets/audio/impactPunch_medium_000.ogg")
const HEAVY := preload("res://assets/audio/impactPunch_heavy_000.ogg")
const ARMOR := preload("res://assets/audio/impactPlate_medium_001.ogg")

var _world: SpellRuntime
var _player: Player
var _combat: PhysicalCombat
var _trail := Sprite3D.new()
var _age := 0.0
var _whoosh: AudioStreamPlayer
var _contact: AudioStreamPlayer


func setup(world: SpellRuntime) -> void:
	_world = world
	_player = world.player
	_combat = _player.physical
	_player.physical_impact.connect(_strike)
	_player.physical_step_allowed = _can_step
	_trail.texture = TRAILS
	_trail.hframes = 8
	_trail.vframes = PhysicalCombat.MOVES.size()
	_trail.pixel_size = 1.0 / 32.0
	_trail.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.visible = false
	add_child(_trail)
	if DisplayServer.get_name() != "headless":
		_whoosh = AudioStreamPlayer.new()
		_contact = AudioStreamPlayer.new()
		add_child(_whoosh)
		add_child(_contact)


func _can_step(at: Vector3) -> bool:
	var p := Vector2(at.x, at.z)
	return not _world._def.is_void(p) or _world._def.on_bridge(p)


func _physics_process(delta: float) -> void:
	if _trail.visible:
		_age += delta
		_trail.visible = _age < 0.24
		if _trail.visible:
			_trail.frame_coords = Vector2i(int(_age * 8.0 / 0.24), _trail.frame_coords.y)
			_trail.modulate.a = clampf((0.24 - _age) / 0.09, 0.0, 1.0)
	if _combat.target_id == 0:
		return
	var enemy := _marked_enemy()
	if enemy == null:
		_combat.clear_window()
		return
	var offset := enemy.global_position - _player.global_position
	offset.y = 0
	_combat.in_reach = offset.length() <= PhysicalCombat.REACH and _clear(enemy)
	_combat.target_direction = offset.normalized()


func _marked_enemy() -> ElementalEnemy:
	for enemy in _world.enemies:
		if is_instance_valid(enemy) and enemy.get_instance_id() == _combat.target_id and enemy.can_execute():
			return enemy
	return null


## 近戰要被裂谷的隱形牆擋住。法術的穿透清單不適用。
func _clear(actor: Node3D) -> bool:
	var start := _player.global_position + Vector3.UP * 0.72
	var end := actor.global_position + Vector3.UP * 0.72
	var ray := PhysicsRayQueryParameters3D.create(start, end, 1)
	ray.exclude = [_player.get_rid()]
	ray.hit_from_inside = true
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or hit.get("collider") == actor


func _victims() -> Array[Node3D]:
	var result: Array[Node3D] = []
	var nearest := INF
	for actor in _world._combat_actors():
		if actor is ElementalEnemy and not actor.active():
			continue
		var offset := actor.global_position - _player.global_position
		offset.y = 0
		if not _combat.covers(offset) or not _clear(actor):
			continue
		if _combat.action == Action.SPIN:
			result.append(actor)
		elif offset.length_squared() < nearest:
			nearest = offset.length_squared()
			result.assign([actor])
	return result


func _strike() -> void:
	var action := _combat.action
	var origin := _player.global_position
	var strong := action in [Action.HEAVY, Action.EXECUTE] or _combat.combo == 3
	var victims: Array[Node3D] = []
	if action == Action.EXECUTE:
		# 確認時綁定的那一隻。命中幀目標離開、回血或被擋住都不能換人補刀。
		var marked := _marked_enemy()
		_combat.clear_window()
		if marked == null:
			return
		var offset := marked.global_position - origin
		offset.y = 0
		if not _combat.covers(offset) or not _clear(marked):
			return
		victims.append(marked)
		origin = marked.global_position
	elif action != Action.DODGE:
		victims = _victims()
	_play_trail(action, origin)
	if victims.is_empty():
		return
	var armored := false
	for actor in victims:
		var cs: CombatState = actor.combat_state
		armored = armored or cs.has_stone_armor() or cs.has_status("petrified") or actor.is_metal
		var damage := cs.health if action == Action.EXECUTE else _combat.damage()
		var at := actor.global_position + Vector3.UP * 0.74
		if actor is ElementalEnemy:
			actor.take_physical(damage, _combat.direction)
			if action == Action.HEAVY and actor.can_execute():
				_combat.offer_execution(actor.get_instance_id())
			elif not _combat.hint_shown and _combat.cooldowns[Action.HEAVY] == 0.0 and actor.can_setup_execution():
				_combat.hint_shown = true
				_player.notice.emit("用重擊壓低血量，再按普攻處決")
		else:
			actor.take_physical(damage)
		# 只在接觸處濺出小片火星，保留敵人輪廓和血條。
		var count := 10 if strong else 5
		for i in count:
			var ray := Vector3(1, 0.5 + (i % 3) * 0.36, 0).rotated(Vector3.UP, TAU * i / count)
			_world.fx.emit(SpellFx.Shape.STREAK, at + ray * 0.16, ray * (3.4 if strong else 2.5),
				0.19, 10, 1, Color("#fff0b6"), Color("#d07235"), 8.0, 1.0, true)
	_world.impact.emit(0.85 if strong else 0.28)
	if _contact != null:
		_contact.stream = ARMOR if armored else (HEAVY if strong else LIGHT)
		_contact.volume_db = -8.0 if armored else -6.0
		_contact.pitch_scale = 0.85 if action in [Action.HEAVY, Action.EXECUTE] else 1.0
		_contact.play()


func _play_trail(action: int, at: Vector3) -> void:
	_age = 0.0
	_trail.global_position = at + Vector3.UP * (0.15 if action == Action.DODGE else 0.72)
	_trail.billboard = BaseMaterial3D.BILLBOARD_ENABLED if action == Action.EXECUTE else BaseMaterial3D.BILLBOARD_DISABLED
	_trail.rotation = Vector3(-PI * 0.5, atan2(_combat.direction.x, _combat.direction.z), 0)
	_trail.flip_h = _combat.combo == 2
	_trail.frame_coords = Vector2i(0, action)
	_trail.modulate.a = 1.0
	_trail.visible = true
	if _whoosh != null:
		_whoosh.stream = FINISH if action == Action.EXECUTE else SWING
		_whoosh.volume_db = -12.0
		_whoosh.pitch_scale = [1.10, 1.26, 0.84, 0.72, 1.35, 0.80][action] + _combat.combo * 0.045
		_whoosh.play()
