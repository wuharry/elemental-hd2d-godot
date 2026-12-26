extends Node
## 視覺層跟著實際 Player，切回紙片時還原原本的陰影和發光點。
const Wizard := preload("res://tools/tide_mage/wizard.gd")
const SIZE := .90
const FACE_LABEL := ["","斜收","柔弧","圓頦"]
const ROLL_SECONDS := .64
var player: Player
var rig: CameraRig
var wizard: Wizard
var mode := 0
var _normal: Dictionary
var _layers := {}
var _time := 0.
var _stride := 0.
var _motion := 0.
var _cast := 0.
var _roll := 0.
var _turn := 0.
var _last := Vector3.ZERO


func _init(game: Node) -> void:
	name = "WizardPreview"
	process_priority = 100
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
		_roll = 0.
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
			if _roll==0. and _cast==0. and wizard.visible:
				if mode==2: change_view(1)
				_roll = .001
		_: return
	get_viewport().set_input_as_handled()


func _release() -> void:
	if mode==2 and wizard.visible: change_view(1)
	_cast = .48
	_roll = 0.


func _process(delta: float) -> void:
	var travel := player.global_position-_last
	_last = player.global_position
	travel.y = 0.
	var d := travel.length()
	if d>maxf(.7,delta*Player.SPEED*2.):
		d = 0.
		_motion = 0.
		_roll = 0.
	if mode==2 and d>.001: change_view(1)
	var aim := player.aim_dir
	if aim.length_squared()>.001:
		wizard.rotation.y = lerp_angle(wizard.rotation.y,atan2(aim.x,aim.z)+_turn,1.-exp(-delta*20.))
	_time += delta
	_stride = fposmod(_stride+d*TAU/1.75,TAU)
	_motion = lerpf(_motion,clampf(d/maxf(delta*Player.SPEED,.001),0.,1.),1.-exp(-delta*24.))
	if _roll>0.:
		_roll += delta/ROLL_SECONDS
		if _roll>=1.: _roll = 0.
	if _cast>0.:
		_cast += delta*1.45
		if _cast>=1.: _cast = 0.
	var cast := _cast
	if player.charge_progress>0.:
		cast = .14+.25*player.charge_progress
	elif player.physical.action==Player.Action.HEAVY:
		cast = player.physical.elapsed/float(PhysicalCombat.MOVES[Player.Action.HEAVY].total)
	if not wizard.visible: return
	wizard.pose(_time,_stride,_motion,cast,_roll)
	wizard.wand.visible = wizard.wand.visible and mode!=2
	player.staff_light.global_position = wizard.wand.tip()
	if mode==2:
		rig.global_position = wizard.j.head.to_global(Vector3(0,.210,.008))
