extends "res://tools/tide_mage/wizard_robe.gd"
## 雲汐禮裙沿用試衣間的珠繡、七瓣短襬和流羽輕靴。握杖點與森林巫師共用。

class Silk:
	extends "res://tools/tide_mage/mantle.gd"

	func _glove(_hand: Node3D, _side: int) -> void:
		pass


var _silk := Silk.new()


func build(j: Dictionary) -> void:
	_silk.build(j)
	Boots.new().build_silk(j)
	_hand(j.hand_r,true)
	_hand(j.hand_l,false)
	_hips.append(j.thigh_r.get_parent())
	_hips.append(j.thigh_l.get_parent())
	_skirt_joint = j.skirt.get_parent()
	# 內襯固定在腰封，外襬跟膝蓋抬起時仍能接住上衣和長襪。
	j.body.add_child(_hem)
	var lining := Geo.new(_hem)
	cut._profile(lining,[[-.097,.141,.094],[-.047,.184,.119],[.017,.186,.127],
			[.081,.158,.115],[.136,.141,.111]], [Silk.INK,Silk.NIGHT,Silk.NIGHT,Silk.INK,Silk.INK])
	lining.finish()


func pose(t: float, stride: float, motion: float, cast: float, roll: float, gesture := 0.) -> void:
	_silk.sway(t,stride,motion,cast,roll)
	# 只抬起短襬，後方四條披片仍由禮裙的收束動作控制。
	var rise := 0.
	for hip in _hips:
		var leg := -hip.basis.y
		rise = maxf(rise,atan2(leg.z,-leg.y))
	_silk.pleats.rotation.x = -maxf(0.,rise-.49)-_skirt_joint.rotation.x
	_silk.pleats.scale.x = 1.08+.045*motion
	_silk.pleats.scale.z = 1.04+.08*motion
	_silk.cuffs[1].scale.y -= .13*gesture
