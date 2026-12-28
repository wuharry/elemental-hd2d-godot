extends SceneTree
## godot --headless --path . --script res://tools/tide_mage/wizard_hair_motion_test.gd
const Wizard := preload("res://tools/tide_mage/wizard.gd")
const LOCKS := [&"hair_fringe", &"hair_right", &"hair_left", &"hair_motion", &"hair_tips"]
const SHOULDERS := [&"hair_shoulder_r", &"hair_shoulder_l"]
var mage := Wizard.new()
var bob: Wizard.Hair = mage.hair
var failures := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _param(key: StringName) -> Vector4:
	return bob.hair_material.get_shader_parameter(key)


# 束寬和相位經過網格的 8 位元量化後仍要留著，擺動的快慢才會有差別。內層不能染到髮尾色。
func _strand_data() -> void:
	var geo := Wizard.Hair.Geo.new(null,"hair")
	var path := [Vector3(.04,.52,.06),Vector3(-.03,.42,.21),Vector3(-.16,.31,.17),Vector3(-.18,.19,.07)]
	bob._strand(geo,path,[.004,.042,.030,.0001],Vector3(.2,.1,1.),.3,true)
	bob._strand(geo,path,[.004,.021,.015,.0001],Vector3(.2,.1,1.),.3,false)
	var colors: PackedColorArray = geo.bake().surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var wide := colors[0]
	var thin := colors[-1]
	_check(absf(wide.b-.6)<.005 and absf(thin.b-.3)<.005,"束寬保留到網格")
	_check(wide.r==1. and thin.r==0. and wide.a==thin.a,"內外層分色，相位相同")


# 固定頭部，取兩種相反風向的差去掉呼吸造成的擺動。
func _sample(wind: Vector2, hz: int) -> Array[Vector4]:
	bob.wind = wind
	for frame in range(hz/15+1):
		bob.sway(float(frame)/hz,0.,0.,0.,0.)
	var result: Array[Vector4] = []
	for key in LOCKS:
		result.append(_param(key))
	return result


func _gust(hz: int) -> Array[Vector4]:
	var positive := _sample(Vector2(.6,.8),hz)
	var negative := _sample(Vector2(-.6,-.8),hz)
	for i in LOCKS.size():
		positive[i] -= negative[i]
	return positive


func _wind() -> void:
	var gust := _gust(60)
	for i in LOCKS.size():
		_check(gust[i].y>0. and gust[i].w<0., "%s 沿局部風向偏移" % LOCKS[i])
		if i>0:
			_check(gust[i-1].y>gust[i].y, "%s 比前一區晚跟上" % LOCKS[i])
	for hz in [30,120]:
		var other := _gust(hz)
		for i in LOCKS.size():
			_check(other[i].is_equal_approx(gust[i]), "%s %d Hz 同時刻風偏" % [LOCKS[i],hz])
	bob.wind = Vector2.ZERO
	for i in range(5,65):
		bob.sway(i/60.,0.,0.,0.,0.)
	for key in LOCKS:
		_check(absf(_param(key).w)<.0001, "%s 停風回穩" % key)


func _pose(look: int) -> void:
	mage.change_costume(look)
	mage.pose(0.,0.,0.,0.,0.)
	mage.rotation.y += .12
	mage.pose(.03,.4,1.,.5,0.)
	_check(bob.face.get_shader_parameter("fringe_motion")==_param(&"hair_fringe"),"前額投影跟隨瀏海")
	for key in LOCKS:
		_check(_param(key).length()>0., "%s 有轉身反應" % key)
	for key in LOCKS+SHOULDERS:
		_check(_param(key)==bob.hair_material.next_pass.get_shader_parameter(key),
			"%s 填色與描邊一致" % key)
	var head: Node3D = mage.j.head
	for i in 2:
		var arm: Node3D = mage.j.arm_r if i==0 else mage.j.arm_l
		arm.rotation = Vector3.ZERO
		bob.sway(.04+.02*i,0.,0.,0.,0.)
		var low := _param(SHOULDERS[i])
		var center := head.transform*Vector3(low.x,low.y,low.z)
		_check(center.is_equal_approx(arm.position), "肩線跟隨實際關節")
		arm.rotation.x = PI/2.
		bob.sway(.05+.02*i,0.,0.,0.,0.)
		var high := _param(SHOULDERS[i])
		var raised := head.transform*Vector3(high.x,high.y,high.z)
		_check(raised.y>center.y and high.w>low.w, "抬臂時擴大袖山範圍")
	mage.pose(.08,0.,0.,0.,.5)
	for key in LOCKS+SHOULDERS:
		_check(_param(key).is_finite(), "%s 翻滾數值穩定" % key)
	mage.position.x += 4.
	mage.pose(.10,0.,0.,0.,0.)
	_check(bob.face.get_shader_parameter("fringe_motion")==Vector4.ZERO,"跳轉後清掉額前偏移")
	for key in LOCKS:
		_check(_param(key)==Vector4.ZERO, "%s 跳轉清除彈簧" % key)


func _run() -> void:
	root.add_child(mage)
	_strand_data()
	var shade: Texture2D = bob.face.get_shader_parameter("bangs_map")
	_check(shade!=null and shade.get_width()==Wizard.Hair.MASK.x and shade.get_height()==Wizard.Hair.MASK.y,"額前遮擋取樣")
	_wind()
	for look in [Wizard.Look.VIOLET,Wizard.Look.MOON,Wizard.Look.FEATHER]:
		_pose(look)
		_check(bob.face.get_shader_parameter("bangs_map")==shade,"換裝共用短髮投影")
	mage.free()
	print("Wizard hair motion: ", "PASS" if failures==0 else "FAIL "+str(failures))
	quit(int(failures!=0))
