extends "res://tools/tide_mage/hero.gd"
## 森林實機試穿。沿用試衣間的臉、關節和動作，只製作這套衣裝會用到的網格。
const Hat := preload("res://tools/tide_mage/wizard_hat.gd")
const Robe := preload("res://tools/tide_mage/wizard_robe.gd")
const Amber := preload("res://tools/tide_mage/amber_wand.gd")
const Bob := preload("res://tools/tide_mage/wizard_hair.gd")
const ROUND := Hair.Features.ROUND
var hat := Hat.new()
var robe := Robe.new()
var _last_yaw := 0.
var _pose_time := -1.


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


func set_proportions(use_fitted: bool) -> void:
	super.set_proportions(use_fitted)
	head_size = Vector3.ONE*.64


# 先由身體轉速求髮尾的慣性，跨越 ±π 走短弧。跳到另一個拍攝時間點時重設。
func pose(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	var bob := hair as Bob
	var dt := t-_pose_time
	if dt>0. and dt<.15:
		var speed := angle_difference(_last_yaw,rotation.y)/dt
		bob.turn_lag = lerpf(bob.turn_lag,clampf(speed/3.5,-1.,1.),1.-exp(-dt*11.))
	else:
		bob.turn_lag = 0.
	_last_yaw = rotation.y
	_pose_time = t
	super(t,stride,motion,cast,roll)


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
	feeling.y += .088*release
	hair.face.set_shader_parameter("feeling",feeling)
	hair.face.set_shader_parameter("glance",gaze*weight+Vector2(-.072*focus+.137*release,.016*focus+.032*release))
	hair.face.set_shader_parameter("blink",maxf(blink*(1.-focus),tuck))
	hair.face.set_shader_parameter("focus",focus)
	hair.face.set_shader_parameter("release",release)


# 合眼比睜眼快，最低點停留約兩幀。
func _blink(dt: float) -> float:
	return smoothstep(-.077,-.016,dt)*(1.-smoothstep(.018,.132,dt))


func _pose_gear(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	robe.pose(t,stride,motion,cast,roll)
	hat.pose(t,stride,motion,cast,roll)
	wand.pose(t,cast,roll)


func _hat_low(low: float) -> float:
	for p: Vector3 in [Vector3(-.51,.32,0),Vector3(.51,.47,0),Vector3(0,.48,.46),
			Vector3(0,.34,-.48),Vector3(-.19,.94,-.039),Vector3(-.41,.67,-.039)]:
		low = minf(low,to_local(hat.to_global(p)).y-.021)
	return low
