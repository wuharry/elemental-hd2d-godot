extends Node
## 把場上的潮汐軟泥換成三渲二模型，其他怪物不動。只讀遊戲狀態，碰撞、判定、尋路和數值照舊。
## 像素紙片只是隱藏，show_models(false) 會原樣還回去。
const Slime := preload("res://tools/anime_mage/anime_slime.gd")
const Sheet := preload("res://src/world/creature_sprite.gd")
const State := EnemyAwareness.State
const KIND := "mire_slime"
const HOP_RATE := 8.5  # 和 creature_sprite.gd 的跳躍同一個節拍
const HOP_RISE := .16
const TURN := 13.
const WINDUP := .30

var active := true
var _game: Node
var _slimes := {}  # ElementalEnemy → 狀態
var _melting: Array[Slime] = []


func _init(game: Node) -> void:
	name = "SlimeLayer"
	process_priority = 101
	_game = game


func _exit_tree() -> void:
	show_models(false)
	for mob: Variant in _slimes:
		if is_instance_valid(mob) and is_instance_valid(_slimes[mob].model): _slimes[mob].model.queue_free()
	for model in _melting:
		if is_instance_valid(model): model.queue_free()


func show_models(shown: bool) -> void:
	active = shown
	for mob: Variant in _slimes:
		if not is_instance_valid(mob): continue
		_swap(_slimes[mob])
		# 看著像素版的時候發生的事不補演。
		_slimes[mob].health = mob.combat_state.health
		_slimes[mob].last = mob.global_position
		_slimes[mob].yaw = mob._body.rotation.y
	for model in _melting:
		if is_instance_valid(model): model.visible = shown


func model_of(mob: ElementalEnemy) -> Slime:
	return _slimes[mob].model if _slimes.has(mob) else null


func _swap(entry: Dictionary) -> void:
	var card: Sprite3D = entry.card
	if not is_instance_valid(card): return
	card.layers = 0 if active else entry.layers
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if active else entry.shadow
	# 遊戲的冰柱不透明，會把整隻蓋住，換成腳邊的冰晶。
	for pillar: MeshInstance3D in entry.pillar: pillar.layers = 0 if active else entry.pillar[pillar]
	entry.model.visible = active


func _adopt(mob: ElementalEnemy) -> void:
	var card: Sprite3D = mob._body.sprite
	var model := Slime.new()
	mob._body.add_child(model)
	var yaw := mob._body.rotation.y
	var pillar := {}
	for part in mob._freeze_root.find_children("*","MeshInstance3D",true,false): pillar[part] = part.layers
	_slimes[mob] = {"pillar":pillar,"rise":0.,"model":model,"card":card,"layers":card.layers,"shadow":card.cast_shadow,
			"yaw":yaw,"health":mob.combat_state.health,"last":mob.global_position,"drift":Vector2.ZERO}
	mob.defeated.connect(_fallen)
	_swap(_slimes[mob])


## 被打倒的那一刻把模型留在原地癱掉，怪物本身照原本的流程消失。
func _fallen(mob: ElementalEnemy, by_fall: bool) -> void:
	if not _slimes.has(mob): return
	var model: Slime = _slimes[mob].model
	_slimes.erase(mob)
	if by_fall or not active or not is_instance_valid(model) or not model.is_inside_tree(): return
	var place := Transform3D(Basis(Vector3.UP,model.global_rotation.y),Vector3(model.global_position.x,0,model.global_position.z))
	var home: Node3D = _game.world
	model.get_parent().remove_child(model)
	home.add_child(model)
	model.global_transform = place
	model.melt()
	_melting.append(model)


func _process(delta: float) -> void:
	var runtime: Node = _game.spell_runtime
	if not is_instance_valid(runtime): return
	for mob: Variant in _slimes.keys():
		if not is_instance_valid(mob): _slimes.erase(mob)
	for mob: ElementalEnemy in runtime.enemies:
		if not is_instance_valid(mob) or mob.kind!=KIND or mob._body==null or mob._body.sprite==null: continue
		if not _slimes.has(mob): _adopt(mob)
		if active: _follow(mob,_slimes[mob],delta)
	for i in range(_melting.size()-1,-1,-1):
		var model := _melting[i]
		if not is_instance_valid(model):
			_melting.remove_at(i)
			continue
		model.advance(delta,-1.,0.,0.,Vector2.ZERO)
		if model.finished():
			model.queue_free()
			_melting.remove_at(i)


func _follow(mob: ElementalEnemy, entry: Dictionary, delta: float) -> void:
	var model: Slime = entry.model
	var body: Sheet = mob._body
	var state := mob.combat_state
	var player: Player = _game.player
	model.coat = body._coating as Slime.Coat
	model.frozen = state.has_status("frozen")
	model.shocked = state.has_status("paralyzed")
	model.held = model.frozen or model.shocked or state.has_status("petrified")
	var stuck := state.is_immobilized()
	var step: Vector3 = mob.global_position-entry.last
	entry.last = mob.global_position
	var loss: float = entry.health-state.health
	if loss>.001 and loss<.8:
		model.ache()
	elif loss>=.8:
		# 往施力的反方向凹：受擊的傾斜由遊戲的 recoil 帶著整隻走，這裡只加果凍的反應。
		var away := mob.global_position-player.global_position
		var local := away.rotated(Vector3.UP,-entry.yaw)
		model.hit(Vector2(local.x,local.z),clampf(loss/16.,.35,1.4))
	entry.health = state.health
	if mob._falling:
		model.position = Vector3.ZERO
		model.rotation.y = 0.
		model.advance(delta,-1.,0.,0.,Vector2.ZERO)
		return
	# 紙片一瞬間就換面，模型要轉過去。
	if not model.held:
		entry.yaw = lerp_angle(entry.yaw,body.rotation.y,1.-exp(-delta*TURN))
	model.rotation.y = angle_difference(body.rotation.y,entry.yaw)
	var column := body.sprite.frame_coords.x
	var hop := -1.
	if not stuck and column>=Sheet.MOVE and column<Sheet.WINDUP:
		# 更新率高於物理步時補上中間的零頭，跳起來才順。
		var now := mob._time+Engine.get_physics_interpolation_fraction()/Engine.physics_ticks_per_second
		hop = fmod(now*HOP_RATE,PI)/PI
	var chasing := mob.awareness.state==State.CHASE
	var toward := player.global_position-mob.global_position
	var windup := 0.
	if chasing and not stuck and hop<0. and body._impact<=0. and Vector2(toward.x,toward.z).length()<=mob._melee_range+.10:
		windup = smoothstep(WINDUP,0.,mob._attack_cd)
	if state.has_status("sleep"): model.mood = Slime.Mood.ASLEEP
	elif state.has_status("confused"): model.mood = Slime.Mood.DIZZY
	elif chasing: model.mood = Slime.Mood.ANGRY
	elif mob.awareness.state==State.SUSPICIOUS or mob.awareness.state==State.SEARCH: model.mood = Slime.Mood.WARY
	else: model.mood = Slime.Mood.CALM
	var seen := chasing or mob.awareness.state==State.SUSPICIOUS
	model.gaze = clampf(angle_difference(entry.yaw,atan2(toward.x,toward.z))*1.3,-1.,1.) if seen else sin(mob._time*.7)*.35
	var speed := Vector3(step.x,0,step.z)/maxf(delta,.0001)
	var drift := speed.rotated(Vector3.UP,-entry.yaw)
	entry.drift = (entry.drift as Vector2).lerp(Vector2(drift.x,drift.z).limit_length(5.),1.-exp(-delta*12.))
	# 半空中停下來要落回地面，不是一格就貼地。
	entry.rise = HOP_RISE*sin(hop*PI) if hop>=0. else move_toward(entry.rise,0.,delta*1.6)
	# 遊戲在警覺時把紙片整張抬高 9 公分；立體的身體改成踮高張望，腳底留在地上。
	model.position = Vector3(0,entry.rise-body.position.y,0)
	model.position += Vector3(sin(model.rotation.y),0,cos(model.rotation.y))*body._impact*body._impact*.18
	model.advance(delta,hop,body._impact,windup,entry.drift)
