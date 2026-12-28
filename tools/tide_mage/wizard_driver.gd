extends Node
## 視覺層跟著實際 Player，切回紙片時還原原本的陰影和發光點。
const Wizard := preload("res://tools/tide_mage/wizard.gd")
const Prop := preload("res://tools/tide_mage/wizard_prop.gd")
const Trail := preload("res://tools/tide_mage/wizard_trail.gd")
const Contacts := preload("res://tools/tide_mage/wizard_contacts.gd")
const Slimes := preload("res://tools/anime_mage/slime_layer.gd")
const SIZE := Wizard.SIZE
const ROLL_SECONDS := .74
const STEPS := [preload("res://assets/audio/footstep01.ogg"),preload("res://assets/audio/footstep04.ogg")]
var _trail: Trail
var _contacts_patch: Contacts
var slimes: Slimes
var _step_lead := 0.
var _step: AudioStreamPlayer
var _landing: AudioStreamPlayer
var _dip := 0.
var _foot := 0
var player: Player
var rig: CameraRig
var wizard: Wizard
var mode := 0
var _game: Node
var _normal: Dictionary
var _layers := {}
var _time := 0.
var _stride := 0.
var _motion := 0.
var _cast := 0.
var _releasing := false
var _sample_frame := -1
var _roll := 0.
var _finishing := false
var _held: Prop
var _aim_return := 0.
var _turn := 0.
var _last := Vector3.ZERO
var _delivery := preload("res://tools/tide_mage/wizard_delivery.gd").new()
var _release_from := 0.
var _release_time := 0.


func _init(game: Node) -> void:
	name = "WizardPreview"
	process_priority = 100
	_game = game
	player = game.player
	rig = game.rig


func _ready() -> void:
	_normal = {"distance":rig.distance,"pitch":rig.pitch_deg,"offset":rig.look_offset,
			"near":rig.camera.near,"vertical":rig.camera.v_offset}
	for sprite: Sprite3D in [player.sprite,player.hand_sprite,player.weapon.sprite]:
		_layers[sprite] = [sprite.layers,sprite.cast_shadow]
	wizard = Wizard.new()
	wizard.name = "BlackHairedWizard"
	wizard.scale = Vector3.ONE*SIZE
	player.add_child(wizard)
	_trail = Trail.new()
	player.add_child(_trail)
	_contacts_patch = Contacts.new()
	player.add_child(_contacts_patch)
	slimes = Slimes.new(_game)
	add_child(slimes)
	_sync_job()
	_last = player.global_position
	wizard.rotation.y = atan2(player.aim_dir.x,player.aim_dir.z)
	player.spell_cast.connect(_release.unbind(2))
	if DisplayServer.get_name()!="headless":
		_step = AudioStreamPlayer.new()
		add_child(_step)
		_landing = AudioStreamPlayer.new()
		_landing.stream = STEPS[1]
		_landing.pitch_scale = .78
		_landing.volume_db = -16.
		add_child(_landing)
	show_model(true)


func _exit_tree() -> void:
	_delivery.reset()
	if is_instance_valid(rig) and is_instance_valid(rig.camera): rig.camera.v_offset = _normal.vertical
	if is_instance_valid(_trail): _trail.queue_free()
	if is_instance_valid(_contacts_patch): _contacts_patch.queue_free()


func _sync_job() -> void:
	if player.physical_enabled != (wizard.costume>=Wizard.Look.MOON):
		_delivery.reset()
		_trail.reset()
		wizard.change_costume(Wizard.Look.MOON if player.physical_enabled else Wizard.Look.VIOLET)
		wizard.reset_motion()
		_roll = 0.
		_releasing = false
		_cast = 0.


func show_model(active: bool) -> void:
	_trail.reset()
	wizard.visible = active
	_contacts_patch.visible = active
	slimes.show_models(active)
	_dip = 0.
	rig.camera.v_offset = _normal.vertical
	if player.motion_3d!=active:
		player.motion_3d = active
		_last = player.global_position
		_sample_frame = -1
		_motion = 0.
		_cast = 0.
		_releasing = false
		wizard.feet.reset()
		_aim_return = 0.
	player.item_socket = wizard.palm if active else null
	player.gadget_model = _launch if active else Callable()
	wizard.reset_motion()
	if not active and mode==2: change_view(0)
	for sprite: Sprite3D in _layers:
		sprite.layers = 0 if active else _layers[sprite][0]
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if active else _layers[sprite][1]
	if not active:
		if _step: _step.stop()
		if _landing: _landing.stop()
		_delivery.reset()
		_clear_hand()
		wizard.idle.reset()
		_roll = 0.
		if player.equipped_weapon:
			player.staff_light.omni_range = player.equipped_weapon.light_range
	player._refresh_sprite()


func _clear_hand() -> void:
	if _held!=null:
		_held.free()
		_held = null


func _carry() -> void:
	var item := player.kit.selected
	if item==FieldKit.NONE or not player.can_use_kit():
		_clear_hand()
		return
	if _held==null or _held.item!=item:
		_clear_hand()
		wizard.grip_item(item)
		_held = Prop.make(item)
		wizard.add_child(_held)
	_held.carry(wizard.palm,wizard.rotation.y,wizard.hands.lag.x)


func _launch(item: int) -> Node3D:
	# 同一物理幀內點放也能出手，尚未繪製時直接建模。
	if _held==null or _held.item!=item:
		_clear_hand()
		wizard.grip_item(item)
		_held = Prop.make(item)
		wizard.add_child(_held)
		_held.carry(wizard.palm,wizard.rotation.y,0.)
	var model := _held
	_delivery.throw_from(model)
	wizard.hands.start_throw(item)
	wizard.remove_child(model)
	_held = null
	return model


func change_view(index: int) -> void:
	_trail.reset()
	# 特寫從鏡頭正面開始。退出時直接接回玩家方向，避免施法朝著預覽角度起手。
	if index==2:
		wizard.rotation.y = rig.yaw()
	elif mode==2:
		var aim := player.look_direction()
		if aim.length_squared()>.001: wizard.rotation.y = atan2(aim.x,aim.z)
	mode = index
	_turn = 0.
	_dip = 0.
	rig.camera.v_offset = _normal.vertical
	if mode==2: show_model(true)
	rig.distance = [_normal.distance,5.,1.15][mode]
	rig.pitch_deg = [_normal.pitch,14.,1.5][mode]
	rig.look_offset = [_normal.offset,Vector3.UP*.82,Vector3.UP*1.29][mode]
	rig.camera.near = _normal.near if mode==0 else .10
	rig.global_position = player.global_position+rig.look_offset
	rig._update_offsets()
	player.camera_pitch_deg = rig.pitch_deg


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.physical_keycode:
		KEY_J: change_view((mode+1)%3)
		KEY_H:
			show_model(true)
			_sync_job()
			if player.physical_enabled:
				wizard.change_costume(Wizard.Look.FEATHER if wizard.costume==Wizard.Look.MOON else Wizard.Look.MOON)
			else:
				wizard.change_costume((wizard.costume+1)%Wizard.Look.MOON)
			player.notice.emit("試穿　"+Wizard.LOOKS[wizard.costume])
		KEY_B:
			show_model(true)
			wizard.set_face_shape((wizard.face_shape+1)%Wizard.Face.FORMS.size())
			player.notice.emit("臉型　"+wizard.face_name())
		KEY_P: show_model(not wizard.visible)
		KEY_LEFT, KEY_RIGHT:
			if mode!=2: return
			_turn += PI/4. if event.physical_keycode==KEY_RIGHT else -PI/4.
		KEY_K:
			# 僅播放收身動作，沿用玩家的移動，不新增閃避位移、無敵幀或冷卻。
			if _roll==0. and _cast==0. and not _releasing and wizard.visible and player.physical.action==PhysicalCombat.IDLE \
					and player.kit.selected==FieldKit.NONE and player.throw_left<=0.:
				if mode==2: change_view(1)
				_finishing = false
				_roll = .001
		_: return
	get_viewport().set_input_as_handled()


func _release(spell: Dictionary={}) -> void:
	if not wizard.visible: return
	if not spell.is_empty(): _delivery.cast_from(_game.spell_runtime,spell)
	_finishing = _roll>0.
	if mode==2 and wizard.visible: change_view(1)
	# 短按縮小預備動作。蓄滿時從已抬起的手接續，連發沿用當前姿勢。
	if _cast==0.: wizard.draw_amount = .26
	_release_from = minf(_cast,.60)
	_release_time = 0.
	_releasing = true


func _casting(delta: float) -> float:
	wizard.sword_action = player.physical.action
	wizard.combo = player.physical.combo
	if player.physical_enabled:
		var action := player.physical.action
		if action==PhysicalCombat.IDLE or action==Player.Action.ROLL: return 0.
		if mode==2 and wizard.visible: change_view(1)
		# 將命中時刻對齊動作的中點，收刀仍跟隨各招剩下的時間。
		var move: Dictionary = PhysicalCombat.MOVES[action]
		var elapsed := player.physical.elapsed
		if elapsed<move.hit: return .5*elapsed/move.hit
		return .5+.5*inverse_lerp(move.hit,move.total,elapsed)
	if _releasing:
		# 已經蓄力時直接壓腕。短按仍給提杖一小段時間，不重設連發的腕角。
		_release_time += delta
		var duration := lerpf(.120,.069,smoothstep(0.,.33,_release_from))
		_cast = lerpf(_release_from,.60,smoothstep(0.,duration,_release_time))
		if _release_time>=duration: _releasing = false
	elif _cast>=.60:
		_cast = minf(_cast+delta*1.35,1.)
		if _cast==1.: _cast = 0.
	elif player.charge_progress>0.:
		wizard.draw_amount = 1.
		_cast = move_toward(_cast,.18+.18*player.charge_progress,delta*1.68)
	else:
		_cast = move_toward(_cast,0.,delta*1.42)
	if player.physical.action==Player.Action.HEAVY:
		wizard.draw_amount = 1.
		return player.physical.elapsed/float(PhysicalCombat.MOVES[Player.Action.HEAVY].total)
	return _cast


func _walk(delta: float) -> void:
	# 按物理幀數換算速度，以免螢幕更新率與物理不同步時，走跑姿勢交替跳動。
	var frame := Engine.get_physics_frames()
	if frame==_sample_frame: return
	var elapsed := delta if _sample_frame<0 else (frame-_sample_frame)*Engine.time_scale/Engine.physics_ticks_per_second
	_sample_frame = frame
	var travel := player.global_position-_last
	_last = player.global_position
	travel.y = 0.
	if elapsed<=0.: return
	var d := travel.length()
	var speed_limit := 23. if player.physical.action in [Player.Action.RUSH,Player.Action.ROLL] else Player.SPEED*2.
	if d>maxf(.7,elapsed*speed_limit):
		_delivery.reset()
		if _trail: _trail.reset()
		wizard.idle.reset()
		wizard.feet.reset()
		wizard.reset_motion()
		_dip = 0.
		_motion = 0.
		_roll = 0.
		return
	if d>.001 and mode==2: change_view(1)
	if player.gliding or player.physical.action in [Player.Action.ROLL,Player.Action.RUSH]:
		# 翻滾與突進位移由出招控制，不能當成超速跑步。
		wizard.feet.reset()
		_motion *= exp(-elapsed*20.)
		return
	if d>.001:
		var direction := wizard.basis.orthonormalized().inverse()*(travel/d)
		var blend := 1. if _motion<.01 else 1.-exp(-elapsed*22.)
		wizard.travel_direction = wizard.travel_direction.lerp(direction,blend)
	wizard.feet.follow_floor(player.get_floor_normal() if player.is_on_floor() else Vector3.UP,elapsed)
	var advance := wizard.feet.advance(travel,elapsed)
	# 腳跟著地時發聲，支撐期中點才發聲會晚約半個腳掌。變速時保持聲音相位單向前進。
	var lead := TAU*lerpf(.214,.085,wizard.feet.run)
	if _motion<.01: _step_lead = lead
	var old := _step_lead
	_step_lead = move_toward(old,lead,.64*advance)
	var contacts := _contacts(_stride+old,advance+_step_lead-old)
	_stride = fposmod(_stride+advance,TAU)
	if contacts>0 and wizard.visible and _roll==0. and player.is_on_floor() \
			and player.is_physics_processing() and player.physical.action==PhysicalCombat.IDLE:
		_play_step(d/elapsed)
	var moving := smoothstep(.055,.44,d/elapsed)
	_motion = lerpf(_motion,moving,1.-exp(-elapsed*22.))
	if player.kit.selected!=FieldKit.NONE and not player.kit.aim.is_zero_approx():
		_aim_return = .52
	else:
		_aim_return = maxf(0.,_aim_return-elapsed)
	var pivot := mode!=2 and _motion<.05 and _roll==0. and _cast==0. and not _releasing \
			and player.physical.action==PhysicalCombat.IDLE and (player.aim_input.length_squared()>.04 or _aim_return>0.) \
			and player.combat_state.health>0. and not player.combat_state.is_immobilized()
	wizard.feet.pivot(wizard.rotation.y,elapsed,pivot)


## 在取模前比較，跨過整圈時沒有第三次著地。
static func _contacts(phase: float, advance: float) -> int:
	return floori((phase+advance+PI*.5)/PI)-floori((phase+PI*.5)/PI)


func _play_step(speed: float) -> void:
	if not _step: return
	var effort := clampf(speed/Player.SPEED,0.,1.)
	var pos := Vector2(player.position.x,player.position.z)
	var boards: bool = _game.world.def.on_bridge(pos)
	var damp: bool = _game.world.def.outer_ground and _game.time_of_day.weather=="rain" and not boards
	_foot = (_foot+1)%8
	_step.stream = STEPS[_foot%2]
	var level := -30. if player.physical.sneaking else lerpf(-25.,-17.,effort)
	_step.volume_db = level+(.8 if boards else (-1.6 if damp else 0.))
	var pitch := lerpf(.94,1.07,effort)+.022*sin(_foot*2.36)
	_step.pitch_scale = pitch*(1.12 if boards else (.91 if damp else 1.))
	_step.play()


func _follow(delta: float) -> void:
	if mode==2:
		rig.global_position = wizard.j.head.to_global(Vector3(0,.210,.008))
		return
	if wizard.presence.landed and player.is_on_floor() and not player.gliding:
		_dip = .17
		if _landing: _landing.play()
	_dip = maxf(0.,_dip-delta)
	if mode!=1: return
	# 全身鏡頭的取景較窄。只補足跟隨速度差，保留原有震動和鏡頭邊界。
	var extra := maxf(0.,13.-rig.follow_speed)
	rig.global_position = rig.global_position.lerp(rig.follow_point(),1.-exp(-extra*delta))
	var u := _dip/.17
	rig.camera.v_offset = _normal.vertical-.033*sin(u*PI)*u


func _process(delta: float) -> void:
	if not wizard.visible: return
	_sync_job()
	var aim := player.look_direction()
	var was := wizard.rotation.y
	var action := player.physical.action
	var using_item := player.kit.selected!=FieldKit.NONE or player.throw_left>0.
	var blocked := player.combat_state.health<=0. or player.combat_state.is_immobilized()
	if action==Player.Action.ROLL:
		_roll = 0.
	elif _roll>0. and (action!=PhysicalCombat.IDLE or using_item or blocked or player.charge_progress>0.):
		_finishing = true
	if mode==2 and (using_item or action!=PhysicalCombat.IDLE): change_view(1)
	if mode==2:
		wizard.rotation.y = lerp_angle(was,rig.yaw()+_turn,1.-exp(-delta*20.))
	elif aim.length_squared()>.001:
		# 肩膀觸地以前轉到翻滾方向，避免沿舊朝向側滑出去。
		var rate := 46. if action==Player.Action.ROLL else 20.
		wizard.rotation.y = lerp_angle(was,atan2(aim.x,aim.z),1.-exp(-delta*rate))
	_time += delta
	_walk(delta)
	if _roll>0.:
		# 預覽被打斷時加速收尾，避免頭朝下瞬間切回站姿。實際攻擊不延遲。
		_roll += delta/(.25 if _finishing else ROLL_SECONDS)
		if _roll>=1.: _roll = 0.
	var cast := _casting(delta)
	var roll := _roll
	if player.physical.action==Player.Action.ROLL:
		roll = player.physical.elapsed/float(PhysicalCombat.MOVES[Player.Action.ROLL].total)
	if mode==2 or roll>0. or blocked or action==Player.Action.RUSH:
		wizard.hands.reset()
	else:
		wizard.hands.advance(player,wizard.rotation.y,angle_difference(was,wizard.rotation.y),delta,cast)
	var busy := mode==2 or _motion>.025 or cast>0. or roll>0. or using_item \
			or player.aim_input.length_squared()>.04 or player.move_input.length_squared()>.04 \
			or action!=PhysicalCombat.IDLE or blocked
	wizard.idle.advance(delta,_game.world,_game.time_of_day,player,busy)
	var turn := angle_difference(was,wizard.rotation.y) if mode!=2 else 0.
	wizard.presence.advance(delta,_motion*wizard.feet.run,turn,player.kit.selected!=FieldKit.NONE,roll,cast)
	wizard.presence.frame_face(rig.pitch_deg,wizard.rotation.y-rig.yaw(),delta)
	wizard.cloth.advance(player.global_position,player.velocity,wizard.rotation.y,turn,
			_time,delta,_game.world.def.outer_ground,_game.time_of_day.weather=="rain")
	wizard.pose(_time,_stride,_motion,cast,roll)
	_contacts_patch.advance(wizard,player,roll)
	_carry()
	_delivery.advance(_game.spell_runtime,wizard.palm,cast,delta)
	wizard.wand.visible = wizard.wand.visible and mode!=2 and player.equipped_weapon!=null
	_trail.advance(wizard,player,delta)
	player.staff_light.global_position = wizard.wand.tip()
	# 收杖時一起收光，避免空手撐地時地面突然被照亮。
	if player.equipped_weapon:
		player.staff_light.omni_range = maxf(.01,player.equipped_weapon.light_range*wizard.wand.scale.x)
	_follow(delta)
