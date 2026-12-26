extends Node
## 視覺層跟著實際 Player，切回紙片時還原原本的陰影和發光點。
const Wizard := preload("res://tools/tide_mage/wizard.gd")
const SIZE := .90
const FACE_LABEL := ["","斜收","柔弧","圓頦"]
const ROLL_SECONDS := .74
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
var _sample_time := 0.
var _roll := 0.
var _turn := 0.
var _last := Vector3.ZERO


func _init(game: Node) -> void:
	name = "WizardPreview"
	process_priority = 100
	_game = game
	player = game.player
	rig = game.rig


func _ready() -> void:
	_normal = {"distance":rig.distance,"pitch":rig.pitch_deg,"offset":rig.look_offset,"near":rig.camera.near}
	for sprite: Sprite3D in [player.sprite,player.hand_sprite,player.weapon.sprite]:
		_layers[sprite] = [sprite.layers,sprite.cast_shadow]
	wizard = Wizard.new()
	wizard.name = "BlackHairedWizard"
	wizard.scale = Vector3.ONE*SIZE
	player.add_child(wizard)
	for part: MeshInstance3D in wizard.find_children("*","MeshInstance3D",true,false):
		part.layers = 2
	_last = player.global_position
	wizard.rotation.y = atan2(player.aim_dir.x,player.aim_dir.z)
	player.spell_cast.connect(_release.unbind(3))
	show_model(true)


func show_model(active: bool) -> void:
	wizard.visible = active
	if not active and mode==2: change_view(0)
	for sprite: Sprite3D in _layers:
		sprite.layers = 0 if active else _layers[sprite][0]
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if active else _layers[sprite][1]
	if not active:
		wizard.idle.reset()
		_roll = 0.
		if player.equipped_weapon:
			player.staff_light.omni_range = player.equipped_weapon.light_range
		player._refresh_sprite()


func change_view(index: int) -> void:
	mode = index
	_turn = 0.
	if mode==2: show_model(true)
	rig.distance = [_normal.distance,6.45,1.64][mode]
	rig.pitch_deg = [_normal.pitch,14.,1.5][mode]
	rig.look_offset = [_normal.offset,Vector3.UP*1.06,Vector3.UP*1.67][mode]
	rig.camera.near = _normal.near if mode==0 else .10
	rig.global_position = player.global_position+rig.look_offset
	rig._update_offsets()
	player.camera_pitch_deg = rig.pitch_deg


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.physical_keycode:
		KEY_J: change_view((mode+1)%3)
		KEY_B:
			show_model(true)
			wizard.set_face_shape(wizard.face_shape%3+1)
			player.notice.emit("臉型　"+FACE_LABEL[wizard.face_shape])
		KEY_P: show_model(not wizard.visible)
		KEY_LEFT, KEY_RIGHT:
			if mode!=2: return
			_turn += PI/4. if event.physical_keycode==KEY_RIGHT else -PI/4.
		KEY_K:
			# 僅播放收身動作，沿用玩家的移動，不新增閃避位移、無敵幀或冷卻。
			if _roll==0. and _cast==0. and not _releasing and wizard.visible and player.physical.action==PhysicalCombat.IDLE:
				if mode==2: change_view(1)
				_roll = .001
		_: return
	get_viewport().set_input_as_handled()


func _release() -> void:
	if mode==2 and wizard.visible: change_view(1)
	# 短按縮小預備動作。蓄滿時從已抬起的手接續，連發沿用當前姿勢。
	if _cast==0.: wizard.draw_amount = .26
	_releasing = true


func _casting(delta: float) -> float:
	if _releasing:
		# 短按快速提杖，接著與蓄力共用送杖、回收的速度。
		var prep := minf(delta,maxf(.32-_cast,0.)/4.8)
		_cast += prep*4.8
		_cast = move_toward(_cast,.60,(delta-prep)*1.80)
		if _cast==.60: _releasing = false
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
	# 只用物理更新後的位移取樣。高更新率螢幕會在兩次物理更新間多畫幾幀。
	_sample_time += delta
	var frame := Engine.get_physics_frames()
	if frame==_sample_frame: return
	_sample_frame = frame
	var elapsed := _sample_time
	_sample_time = 0.
	var travel := player.global_position-_last
	_last = player.global_position
	travel.y = 0.
	var d := travel.length()
	if d>maxf(.7,elapsed*Player.SPEED*2.):
		wizard.idle.reset()
		_motion = 0.
		_roll = 0.
		return
	if d>.001:
		if mode==2: change_view(1)
		var direction := wizard.basis.orthonormalized().inverse()*(travel/d)
		var blend := 1. if _motion<.01 else 1.-exp(-elapsed*15.)
		wizard.travel_direction = wizard.travel_direction.lerp(direction,blend)
		_stride = fposmod(_stride+d*TAU/Wizard.Steps.STRIDE,TAU)
	var moving := smoothstep(0.,.20,d/maxf(elapsed*Player.SPEED,.001))
	_motion = lerpf(_motion,moving,1.-exp(-elapsed*18.))


func _process(delta: float) -> void:
	var aim := player.aim_dir
	if aim.length_squared()>.001:
		wizard.rotation.y = lerp_angle(wizard.rotation.y,atan2(aim.x,aim.z)+_turn,1.-exp(-delta*20.))
	_time += delta
	_walk(delta)
	if _roll>0.:
		_roll += delta/ROLL_SECONDS
		if _roll>=1.: _roll = 0.
	var cast := _casting(delta)
	if not wizard.visible: return
	var roll := _roll
	if player.physical.action==Player.Action.ROLL:
		roll = player.physical.elapsed/float(PhysicalCombat.MOVES[Player.Action.ROLL].total)
	var busy := mode==2 or _motion>.025 or cast>0. or roll>0. \
			or player.aim_input.length_squared()>.04 or player.move_input.length_squared()>.04 \
			or player.physical.action!=PhysicalCombat.IDLE or player.combat_state.health<=0. \
			or player.combat_state.is_immobilized()
	wizard.idle.advance(delta,_game.world,_game.time_of_day,player,busy)
	wizard.pose(_time,_stride,_motion,cast,roll)
	wizard.wand.visible = wizard.wand.visible and mode!=2
	player.staff_light.global_position = wizard.wand.tip()
	# 收杖時一起收光，避免空手撐地時地面突然被照亮。
	if player.equipped_weapon:
		player.staff_light.omni_range = maxf(.01,player.equipped_weapon.light_range*wizard.wand.scale.x)
	if mode==2:
		rig.global_position = wizard.j.head.to_global(Vector3(0,.210,.008))
