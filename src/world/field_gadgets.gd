class_name FieldGadgets
extends Node3D
## 腳步、投放與聲源跟隨當前遭遇。只有庫存跟著玩家跨圖。

const Item := FieldKit.Item
const ICONS := preload("res://assets/ui/physical.png")
const CLICK := preload("res://assets/audio/metalClick.ogg")
const GLASS := preload("res://assets/audio/impactGlass_medium_000.ogg")
const PUFF := preload("res://assets/audio/cloth2.ogg")
const STEPS := [preload("res://assets/audio/footstep01.ogg"), preload("res://assets/audio/footstep04.ogg")]
const THROW_TIME := 0.34
const THROW_HEIGHT := 0.75
const GROUND_GAP := 0.04
const STAR_DAMAGE := 12.0
const BLEED_CHANCE := 0.15
const HIT_RADIUS := 0.52
const IMPACT := preload("res://assets/audio/impactPunch_medium_000.ogg")

var _world: SpellRuntime
var _player: Player
var _kit: FieldKit
var _throws: Array[Dictionary] = []
var _last: Vector3
var _until_step := 0.45
var _foot := 0
var _was_dashing := false
var _step_sound: AudioStreamPlayer
var _item_sound: AudioStreamPlayer
var _smoke_sound: AudioStreamPlayer


func setup(world: SpellRuntime) -> void:
	_world = world
	_player = world.player
	_kit = _player.kit
	_last = _player.global_position
	if DisplayServer.get_name() != "headless":
		_step_sound = AudioStreamPlayer.new()
		_item_sound = AudioStreamPlayer.new()
		_smoke_sound = AudioStreamPlayer.new()
		add_child(_step_sound)
		add_child(_item_sound)
		add_child(_smoke_sound)


func _play(channel: AudioStreamPlayer, clip: AudioStream, volume: float, pitch := 1.0) -> void:
	if channel:
		channel.stream = clip
		channel.volume_db = volume
		channel.pitch_scale = pitch
		channel.play()


func _physics_process(delta: float) -> void:
	_footsteps(delta)
	if _kit.selected != FieldKit.NONE:
		if not _player.can_use_kit():
			_kit.cancel()
		else:
			_kit.landing = _landing()
			if _kit.released:
				_throw()
	for i in range(_throws.size() - 1, -1, -1):
		_tick_throw(i, delta)


func _footsteps(delta: float) -> void:
	var pos := _player.global_position
	var step := Vector2(pos.x - _last.x, pos.z - _last.z).length()
	_last = pos
	var combat := _player.physical
	var dashing := combat.action in [PhysicalCombat.Action.RUSH, PhysicalCombat.Action.ROLL] and step > 0.001
	if _was_dashing and not dashing and step <= 20.0 * delta:
		_world.emit_noise(pos, "land")
	_was_dashing = dashing
	# 只累計真正走過的距離。站著、撞牆或傳送不發聲。
	if step < 0.001 or step > 20.0 * delta:
		_until_step = 0.45
		return
	if combat.action != PhysicalCombat.IDLE or (_player.motion_3d and _player.gliding):
		return
	_until_step -= step
	if _until_step > 0.0:
		return
	_until_step = 1.55
	# 警戒共用移動距離。3D 試穿依模型的支撐腳落地播聲，切換時不重播。
	if not _player.motion_3d:
		_foot = 1 - _foot
		_play(_step_sound, STEPS[_foot], -30.0 if combat.sneaking else -17.0, 1.07)
	if not combat.sneaking:
		_world.emit_noise(pos, "run")


## 發條鼠可拖曳瞄準，輕點往面向投出。煙幕瓶預設在腳下，拖曳可投向指定位置。
func _landing() -> Vector3:
	var offset := _kit.aim
	if offset.is_zero_approx() and _kit.selected != Item.SMOKE:
		offset = _player.aim_dir
	var start := _player.global_position + Vector3.UP * THROW_HEIGHT
	var end := start + offset.limit_length(1.0) * FieldKit.REACH
	if not offset.is_zero_approx():
		var excluded := _actor_exclusions() if _kit.selected >= Item.STAR else _world._perception_exclusions()
		var hit := _world._trace(start, end, excluded)
		if not hit.is_empty():
			var distance := maxf(0.0, start.distance_to(hit.position) - 0.36)
			end = start + offset.normalized() * distance
	var p := Vector2(end.x, end.z)
	var terrain := _world._def
	if absf(p.x) > terrain.play_half.x or absf(p.y) > terrain.play_half.y:
		return Vector3.INF
	if terrain.is_void(p) and not terrain.on_bridge(p):
		return Vector3.INF
	if _kit.selected != Item.SMOKE and end.distance_to(start) < 0.55:
		return Vector3.INF
	if not _uses_model():
		return Vector3(p.x, THROW_HEIGHT if _kit.selected >= Item.STAR else GROUND_GAP, p.y)
	if _kit.selected >= Item.STAR:
		return end
	# 由目前樓層往下找支撐面，站在樓梯或走廊時，煙幕和誘餌不會掉到樓下。
	var support := _world._trace(end, Vector3(p.x, -0.1, p.y), _actor_exclusions())
	var height: float = support.position.y if not support.is_empty() else 0.0
	return Vector3(p.x, height + GROUND_GAP, p.y)


# 直線道具沿途才判定命中，預覽和飛行時都要略過木樁與石化敵人。
func _actor_exclusions() -> Array[RID]:
	var excluded := _world._perception_exclusions()
	for actor in _world._combat_actors():
		if actor is TrainingTarget or actor.combat_state.has_status("petrified"):
			excluded.append(actor.get_rid())
	return excluded


func _uses_model() -> bool:
	return _player.motion_3d and _player.gadget_model.is_valid()


func _throw() -> void:
	var item := _kit.selected
	var end := _kit.landing
	if not _kit.consume():
		_kit.cancel()
		_player.notice.emit("此處無法投放")
		return
	var start := _player.global_position + Vector3.UP * 0.95
	var duration := 0.12 if start.distance_to(end) < 1.0 else THROW_TIME
	if item >= Item.STAR:
		start.y = end.y
		duration = start.distance_to(end) / 13.0
		_player.physical.sneaking = false
		if _player.physical.ambush:
			_player.physical.clear_window()
		_play(_item_sound, CLICK, -14.0, 1.4)
	# 以離手時的模式完成整趟飛行，切 P 只影響下一次出手。
	var flight := {"item": item, "age": 0.0, "landed": false,
		"duration": duration, "start": start, "end": end, "motion_3d": _uses_model()}
	if flight.motion_3d:
		var model: Node3D = _player.gadget_model.call(item)
		add_child(model)
		flight.model = model
		if item < Item.STAR:
			flight.contact = float(model.get_meta("clearance")) - GROUND_GAP
		flight.hand = _player.release_item(item, end)
		_flight_pose(flight, 0.0)
	else:
		var sprite := Sprite3D.new()
		sprite.texture = ICONS
		sprite.region_enabled = true
		sprite.region_rect = Rect2(FieldKit.MARKS[item] * 19, 0, 19, 19)
		sprite.pixel_size = 1.0 / 32.0
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		add_child(sprite)
		sprite.global_position = start
		flight.sprite = sprite
	_throws.append(flight)


# 模型從握點離手。短暫的手部偏移只用於繪製，不能掃到中心線以外的怪物。
func _flight_pose(item: Dictionary, t: float) -> void:
	var model: Node3D = item.model
	var start: Vector3 = item.start
	var end: Vector3 = item.end
	var at := start.lerp(end, t)
	var offset: Vector3 = item.hand - start
	if item.item >= Item.STAR:
		offset *= 1.0 - smoothstep(0.0, minf(item.duration, 0.10), item.age)
	else:
		# 橫向等速、垂直等加速度。從手掌到實際支撐面是一條完整拋物線。
		offset *= 1.0 - t
		var arc := 1.05 if item.duration == THROW_TIME else 0.12
		at.y += item.contact * t + 4.0 * t * (1.0 - t) * arc
	# 貼牆側投時，掌心可能已超過牆角。讓物件留在牆的這一側。
	if not offset.is_zero_approx():
		var hit := _world._trace(at, at + offset, _actor_exclusions())
		if not hit.is_empty():
			offset = offset.limit_length(maxf(0.0, at.distance_to(hit.position) - 0.18))
	model.global_position = at + offset
	model.call("fly", end - start, item.age, t)


func _tick_throw(i: int, delta: float) -> void:
	var item := _throws[i]
	var visual: Node3D = item.model if item.motion_3d else item.sprite
	var end: Vector3 = item.end
	var previous: float = item.age
	item.age += delta
	var t: float = item.age / item.duration
	if item.motion_3d and not item.landed:
		_flight_pose(item, minf(t, 1.0))
	if item.item >= Item.STAR:
		var from: Vector3 = item.start.lerp(end, previous / item.duration) if item.motion_3d else visual.global_position
		var next: Vector3 = item.start.lerp(end, minf(t, 1.0))
		var target := _first_target(from, next, item.motion_3d)
		if not item.motion_3d:
			visual.global_position = next
		if target:
			_hit(target, item.item, item.start.direction_to(end))
		elif t < 1.0:
			return
		visual.queue_free()
		_throws.remove_at(i)
		return
	if t < 1.0:
		if not item.motion_3d:
			var arc := 1.05 if item.duration == THROW_TIME else 0.12
			visual.global_position = item.start.lerp(end, t) + Vector3.UP * (0.25 * t + 4.0 * t * (1.0 - t) * arc)
		return
	if not item.landed:
		item.landed = true
		if item.item == Item.SMOKE:
			_world._mist_zone(end, FieldKit.SMOKE_RADIUS, FieldKit.SMOKE_SECONDS)
			_play(_item_sound, GLASS, -13.0, 0.78)
			_play(_smoke_sound, PUFF, -8.0, 0.62)
			for j in 10:
				var dir := Vector3(1, 0.28, 0).rotated(Vector3.UP, j * TAU / 10.0)
				_world.fx.emit(SpellFx.Shape.PUFF, end + dir * 0.35, dir * 3.0, 0.62, 15, 37,
					Color("#c9afc9"), Color(0.41, 0.33, 0.48, 0.0), 0.0, 1.4)
		else:
			_world.emit_noise(end, "decoy")
			_play(_item_sound, CLICK, -5.0, 1.24)
			_world.fx.decal(SpellFx.Shape.RING, end, 0.62, 15, 88, Color("#fcd879"), Color(1, 0.7, 0.32, 0))
	if item.item == Item.MOUSE and item.age < item.duration + 2.6:
		if item.motion_3d:
			# 落地後只有一次很短的回彈，發條轉動時四腳留在原位。
			var rest: float = item.age - item.duration
			var bounce := minf(1.0, rest / 0.14)
			visual.global_position = end + Vector3.UP * (item.contact + 0.06 * 4.0 * bounce * (1.0 - bounce))
			visual.call("settle", rest)
		else:
			var sprite := visual as Sprite3D
			sprite.global_position = end + Vector3.UP * (0.25 + 0.05 * absf(sin(item.age * 18.0)))
			sprite.flip_h = sin(item.age * 9.0) < 0
			sprite.modulate.a = clampf((item.duration + 2.6 - item.age) / 0.35, 0.0, 1.0)
		return
	visual.queue_free()
	_throws.remove_at(i)


# 沿本物理幀實際飛過的線段掃描，終點已被場景牆截斷。只結算第一個接觸的目標。
func _first_target(a: Vector3, b: Vector3, motion_3d: bool) -> Node3D:
	var nearest: Node3D
	var distance := INF
	for actor in _world._combat_actors():
		if actor is ElementalEnemy and not actor.active():
			continue
		var at := actor.global_position
		at.y = at.y + THROW_HEIGHT if motion_3d else a.y
		var point := Geometry3D.get_closest_point_to_segment(at, a, b)
		if point.distance_to(at) > HIT_RADIUS or a.distance_squared_to(at) >= distance:
			continue
		# 牆前預留的距離短於命中半徑，仍要檢查命中點到目標之間有沒有薄牆。
		if motion_3d and not point.is_equal_approx(at) and not _world._trace(point, at, _actor_exclusions()).is_empty():
			continue
		nearest = actor
		distance = a.distance_squared_to(at)
	return nearest


func _hit(target: Node3D, item: int, direction: Vector3) -> void:
	var state: CombatState = target.combat_state
	var at := target.global_position + Vector3.UP * 0.74
	match item:
		Item.STAR:
			state.statuses["halted"] = 0.3
			if randf() < BLEED_CHANCE:
				state.statuses["bleeding"] = 3.0
			if target is ElementalEnemy:
				target.take_physical(STAR_DAMAGE, direction)
			else:
				target.take_physical(STAR_DAMAGE)
		Item.POISON:
			state.statuses["poisoned"] = CombatState.PROTOTYPE_BALANCE.poisoned_seconds
		Item.SLEEP:
			state.statuses.erase("confused")
			state.statuses["sleep"] = 4.0
		Item.CONFUSE:
			state.statuses.erase("sleep")
			state.statuses["confused"] = 3.0
	_play(_item_sound, IMPACT, -12.0, 1.3)
	_world.fx.decal(SpellFx.Shape.RING, at, 0.38, 9, 12, Color("#ffdf90"), Color(1, 0.8, 0.5, 0))
