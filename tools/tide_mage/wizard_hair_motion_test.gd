extends SceneTree
## godot --headless --path . --script res://tools/tide_mage/wizard_hair_motion_test.gd
const Wizard := preload("res://tools/tide_mage/wizard.gd")
const LOCKS := [&"hair_fringe", &"hair_right", &"hair_left", &"hair_motion", &"hair_tips"]
const SHOULDERS := [&"hair_shoulder_r", &"hair_shoulder_l"]
var mage := Wizard.new()
var bob := mage.hair as Wizard.Bob
var failures := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _param(key: StringName) -> Vector4:
	return bob.hair_material.get_shader_parameter(key)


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
	for key in LOCKS:
		_check(_param(key)==Vector4.ZERO, "%s 跳轉清除彈簧" % key)


func _run() -> void:
	root.add_child(mage)
	_wind()
	for look in [Wizard.Look.VIOLET,Wizard.Look.MOON,Wizard.Look.FEATHER]:
		_pose(look)
	mage.free()
	print("Wizard hair motion: ", "PASS" if failures==0 else "FAIL "+str(failures))
	quit(int(failures!=0))
