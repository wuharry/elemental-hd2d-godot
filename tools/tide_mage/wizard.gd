extends "res://tools/tide_mage/hero.gd"
## 森林實機試穿。沿用試衣間的臉、關節和動作，只製作這套衣裝會用到的網格。
const Hat := preload("res://tools/tide_mage/wizard_hat.gd")
const Robe := preload("res://tools/tide_mage/wizard_robe.gd")
const Amber := preload("res://tools/tide_mage/amber_wand.gd")
const ROUND := Hair.Features.ROUND
var hat := Hat.new()
var robe := Robe.new()


func _init() -> void:
	hair = preload("res://tools/tide_mage/wizard_hair.gd").new()


func _build_look(torso: Array, legs: Array) -> void:
	face_shape = ROUND
	hair.build(j.head,face_shape)
	for index in ROUND+1:
		necks.append(_neck(index))
	j.head.add_child(hat)
	hat.build()
	robe.build(_anchors([],torso+legs))
	_equip_wand(Amber.new())


func set_proportions(use_fitted: bool) -> void:
	super.set_proportions(use_fitted)
	head_size = Vector3.ONE*.64


func _pose_gear(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	robe.pose(t,stride,motion,cast,roll)
	hat.pose(t,stride,motion,cast,roll)
	wand.pose(t,cast,roll)


func _hat_low(low: float) -> float:
	for p: Vector3 in [Vector3(-.51,.32,0),Vector3(.51,.47,0),Vector3(0,.48,.46),
			Vector3(0,.34,-.48),Vector3(-.19,.94,-.039),Vector3(-.41,.67,-.039)]:
		low = minf(low,to_local(hat.to_global(p)).y-.021)
	return low
