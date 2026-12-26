extends "res://tools/tide_mage/hero.gd"
## 森林實機試穿。沿用試衣間的臉與關節，另做握杖、踏步和翻滾。
const Idle := preload("res://tools/tide_mage/wizard_idle.gd")
const Steps := preload("res://tools/tide_mage/wizard_steps.gd")
const Hat := preload("res://tools/tide_mage/wizard_hat.gd")
const Robe := preload("res://tools/tide_mage/wizard_robe.gd")
const Amber := preload("res://tools/tide_mage/amber_wand.gd")
const Bob := preload("res://tools/tide_mage/wizard_hair.gd")
const ROUND := Hair.Features.ROUND
var idle := Idle.new()
var feet := Steps.new()
var travel_direction := Vector3.BACK
var draw_amount := 1.
var hat := Hat.new()
var robe := Robe.new()


func _init() -> void:
	hair = Bob.new()


func _build_look(torso: Array, legs: Array) -> void:
	face_shape = ROUND
	hair.build(j.head,face_shape)
	hair.face.set_shader_parameter("forest_wizard",true)
	for index in ROUND+1:
		necks.append(_neck(index))
	j.head.add_child(hat)
	hat.build()
	robe.build(_anchors([],torso+legs))
	_equip_wand(Amber.new())
	idle.build(self)


func set_proportions(use_fitted: bool) -> void:
	super.set_proportions(use_fitted)
	head_size = Vector3.ONE*.64


func pose(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	(hair as Bob).travel = travel_direction
	var curl := smoothstep(0.,.192,roll)*(1.-smoothstep(.818,1.,roll))
	super(t,stride,motion*(1.-curl),cast,roll)


# 兩肩反向跟著腳步擺。起手先帶肩，送杖後才由手腕壓下杖頭。
func _pose_body(wave: float, stride: float, motion: float, cast: float, _weight: float, tuck: float, roll: float) -> Basis:
	var land := smoothstep(.65,.80,roll)*(1.-smoothstep(.80,.984,roll))
	if roll>0.:
		# 先蹬地再橫過右肩。中途維持角速度，落腳時減速。
		var u := clampf((roll-.048)/.789,0.,1.)
		var spin := (u*u-pow(maxf(0.,u-.24),2)-pow(maxf(0.,u-.76),2))/(2.*.24*.76)
		j.pivot.basis = Basis(Vector3.BACK,.56*tuck)*Basis(Vector3.RIGHT,TAU*spin)
	var step := cos(stride)*motion
	var load := smoothstep(0.,.36,cast)*(1.-smoothstep(.36,.57,cast))*draw_amount*(1.-tuck)
	var shoot := smoothstep(.32,.555,cast)*(1.-smoothstep(.62,.98,cast))*(1.-tuck)
	var reach_out := smoothstep(.365,.59,cast)*(1.-smoothstep(.66,1.,cast))*(1.-tuck)
	var flick := smoothstep(.402,.617,cast)*(1.-smoothstep(.647,.965,cast))*(1.-tuck)
	var rest := (1.-motion)*(1.-smoothstep(0.,.35,cast)*(1.-smoothstep(.66,1.,cast)))
	j.body.position = feet.stance(stride,motion,load,shoot,tuck,land,wave)+idle.hips
	j.body.rotation = Vector3(0,.045*step,.010*sin(stride)*motion)
	j.chest.rotation = Vector3(.009*wave+.117*motion-.078*load+.126*shoot+1.27*tuck+.203*land,
			.10*rest-.18*step*(1.-shoot)-.36*load+.39*shoot,-.023*rest+.007*wave+.068*load-.058*shoot+.12*tuck)+idle.shoulders
	j.skirt.rotation.x = .055*motion+.036*load-.59*tuck
	feet.apply(self,stride,motion,travel_direction,cast,tuck)
	var swing := cos(stride-.17)*motion*travel_direction.z
	var left := Vector3(.365,-.231+.046*swing,.104+.250*swing)
	left = left.lerp(Vector3(.381+.009*wave,-.312,.091),1.-motion)
	left = left.lerp(Vector3(.42,.016,.386),load).lerp(Vector3(.51,-.14,-.18),reach_out)
	var brace := smoothstep(.005,.151,roll)*(1.-smoothstep(.197,.355,roll))
	left = left.lerp(idle.left,idle.reach)
	# 抬手時先往前送，讓手腕繞過肩膀，再轉成揮手或托星的姿勢。
	left.z += .12*sin(PI*idle.reach)*smoothstep(.30,.41,idle.left.y)
	left = left.lerp(Vector3(.402,-.15,.326),tuck)
	var elbow := Vector3(.38,-.30,-1.).lerp(Vector3(.65,-1.,-.48),idle.reach)
	_arm(1.,left.lerp(Vector3(.495,.143,.58),brace),elbow)
	j.hand_l.rotation = Vector3(.095-.12*swing-.22*load,.28,.105-.24*rest)
	if idle.palm>0. or idle.wave>0.:
		var fore: Basis = j.body.basis*j.chest.basis*j.arm_l.basis*j.fore_l.basis
		var open := Basis(Vector3.UP,.68)*Basis(Vector3.RIGHT,-.22)*Basis(Vector3.BACK,-PI/2)*Basis(Vector3.RIGHT,-PI/2)
		if idle.wave>0.:
			open = Basis(Vector3.BACK,PI-.31*sin(9.*idle.elapsed-.36))*Basis(Vector3.UP,1.25)
		var blend := maxf(idle.palm,smoothstep(.32,.92,idle.wave))
		j.hand_l.basis = j.hand_l.basis.slerp(fore.inverse()*open,blend)
	var grip := Vector3(-.421,-.089+.011*wave,.310)
	grip += Vector3(-.019*motion,-.028*motion+.028*swing,.063*motion-.1*swing)
	grip = grip.lerp(Vector3(-.472,.123,.222),load).lerp(Vector3(-.302,.152,.631),reach_out)
	grip.y += .085*sin(PI*reach_out)
	grip += idle.grip
	var pitch := .102-.183*motion+.082*motion*cos(stride-.41)
	pitch = lerpf(lerpf(pitch,-.34,load),.955,flick)
	var tilt := .156+.012*wave+.032*motion+.095*load-.196*flick
	var shaft := Basis(Vector3.BACK,tilt+idle.angle.y)*Basis(Vector3.RIGHT,pitch+idle.angle.x)
	_hold_staff(grip,shaft,tuck,reach_out,brace)
	return Basis.from_euler(Vector3(-.018+.006*wave+.027*motion-.034*load+.049*shoot,
			-.016*step+.054*load-.047*shoot,.023*load)+idle.head)


# 杖軸通過掌心，腕骨在握點後方。先求腕骨，再將手掌相對前臂旋轉，避免轉腕時握點畫圈。
func _hold_staff(grip: Vector3, shaft: Basis, tuck: float, reach_out: float, brace: float) -> void:
	const WRIST := .055
	var chest_space: Basis = (j.body.basis*j.chest.basis).inverse()
	var hand := chest_space*shaft*Basis(Vector3.RIGHT,-PI/2)
	var palm := (chest_space*grip).lerp(Vector3(-.44,-.16,.322)*torso_size,tuck)
	palm = palm.lerp(Vector3(-.464,.235,.566),brace)
	hand = hand.slerp(Basis(Vector3.RIGHT,-PI/2),tuck)
	var pole := Vector3(-.58,-.86,-1.).lerp(Vector3(-.91,.59,-.36),reach_out)
	var wrist := palm+hand.y*WRIST
	_arm(-1.,wrist/torso_size,pole)
	j.hand_r.basis = (j.arm_r.basis*j.fore_r.basis).inverse()*hand
	j.hand_r.position = Vector3.DOWN*PALM*reach-j.hand_r.basis.y*WRIST


# 視線先到，眉梢與上瞼稍後跟上。朝下看時收瞼，抬眼時略提眉，施法或翻滾中止側看。
func _pose_expression(t: float, weight: float, cast: float, roll: float) -> void:
	var cycle := fposmod(t,8.3)
	var left := smoothstep(1.49,1.59,cycle)*(1.-smoothstep(2.44,2.57,cycle))
	var right := smoothstep(5.25,5.36,cycle)*(1.-smoothstep(5.96,6.09,cycle))
	var settle := smoothstep(1.78,1.88,cycle)
	var gaze := Vector2(-.157+.034*settle,-.062+.023*settle)*left+Vector2(.119,.045)*right
	var soften := smoothstep(1.60,1.81,cycle)*(1.-smoothstep(2.48,2.82,cycle))
	var perk := smoothstep(5.33,5.52,cycle)*(1.-smoothstep(6.01,6.35,cycle))
	var feeling := Vector2(perk-.60*soften,.057*perk-.046*soften)*weight
	var focus := smoothstep(.06,.32,cast)*(1.-smoothstep(.63,.94,cast))
	var release := smoothstep(.43,.55,cast)*(1.-smoothstep(.59,.78,cast))
	var blink := maxf(_blink(cycle-1.43),_blink(cycle-5.10))
	var tuck := smoothstep(.02,.23,roll)*(1.-smoothstep(.73,.96,roll))
	# 起手時先定睛，頭偏轉時眼睛反向補償。放出法術時短暫睜大再放鬆。
	feeling.y += .088*release+.053*idle.accent
	feeling.x += .28*idle.accent
	gaze = gaze*(1.-minf(1.,idle.gaze.length()*10.+idle.reach))+idle.gaze
	hair.face.set_shader_parameter("feeling",feeling)
	hair.face.set_shader_parameter("glance",gaze*weight+Vector2(-.072*focus+.137*release,.016*focus+.032*release))
	hair.face.set_shader_parameter("blink",maxf(maxf(blink,idle.squint)*(1.-focus),tuck))
	hair.face.set_shader_parameter("focus",focus)
	hair.face.set_shader_parameter("release",release)


# 合眼比睜眼快，最低點停留約兩幀。
func _blink(dt: float) -> float:
	return smoothstep(-.077,-.016,dt)*(1.-smoothstep(.018,.132,dt))


func _pose_gear(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	robe.pose(t,stride,motion,cast,roll,idle.reach)
	hat.pose(t,stride,motion,cast,roll)
	wand.pose(t,cast,roll)
	idle.finish(self)


# 每 4% 一個高度控制點。用帽簷、肩披、袖口、靴底的接地高度校準。
# 三次 B 樣條在交接時平順過渡，不會在最低點從帽簷換到肩膀時整個人彈起。
func _ground(_tuck: float, roll: float) -> void:
	const HEIGHT := [.680,.685,.669,.646,.659,.611,.571,.584,.457,.416,.345,.223,.374,
			.469,.560,.657,.686,.681,.750,.825,.753,.684,.644,.680,.680,.680]
	var p := roll*(HEIGHT.size()-1)
	var i := mini(floori(p),HEIGHT.size()-2)
	var u := p-i
	var v := 1.-u
	var y: float = HEIGHT[maxi(i-1,0)]*v*v*v + HEIGHT[i]*(4.-6.*u*u+3.*u*u*u)
	y += HEIGHT[i+1]*(4.-6.*v*v+3.*v*v*v) + HEIGHT[mini(i+2,HEIGHT.size()-1)]*u*u*u
	j.pivot.position.y = y/6.
