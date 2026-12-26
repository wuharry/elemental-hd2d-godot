extends SceneTree
## Godot --headless --path . --script res://tools/tide_mage/wizard_polish_test.gd
const Wizard := preload("res://tools/tide_mage/wizard.gd")
const Cloth := preload("res://tools/tide_mage/wizard_cloth.gd")
var passed := 0
var failed := 0


func _init() -> void:
	_run.call_deferred()


func _check(test: bool, label: String) -> void:
	if test:
		passed += 1
	else:
		push_error(label)
		failed += 1


func _wind(hz: int) -> Vector2:
	var cloth := Cloth.new()
	var dt := 1./hz
	for i in hz:
		cloth.advance(Vector3.ZERO,Vector3.ZERO,0.,0.,.44,dt,true,false)
	var mild := cloth.wind
	cloth.advance(Vector3.ZERO,Vector3.ZERO,PI,0.,.44,dt,true,false)
	_check(mild.x>.2 and (mild+cloth.wind).length()<.00001,"outdoor wind in local space")
	cloth.reset()
	for i in hz:
		cloth.advance(Vector3.ZERO,Vector3.BACK*Player.SPEED,0.,0.,1.,dt,false,false)
	_check(cloth.wind.is_zero_approx() and cloth.hem.angle.x>.05,"running indoors")
	for i in hz/10:
		cloth.advance(Vector3.ZERO,Vector3.ZERO,0.,0.,1.,dt,false,false)
	var after := Vector2(cloth.hem.angle.x,cloth.tail.angle.x)
	_check(after.x<-.01 and after.y<after.x,"stopping throws the long sash farther forward")
	for i in hz:
		cloth.advance(Vector3.ZERO,Vector3.ZERO,0.,0.,1.,dt,false,false)
	_check(cloth.tail.angle.length()<.0003,"sash settles")
	return after


func _breath(hz: int) -> void:
	var expr := Wizard.Presence.new()
	var dt := 1./hz
	for i in hz:
		expr.advance(dt,1.,0.,false,0.,0.)
	_check(expr.exertion>.7,"run builds up breath")
	for i in hz/10:
		expr.advance(dt,0.,dt*6.,true,0.,0.)
	_check(expr.inspect>.95 and expr.lead>.08,"look at item and into the turn")
	for i in hz:
		expr.advance(dt,0.,0.,true,0.,0.)
	_check(expr.inspect==0. and expr.lead<.00001 and expr.exertion>.24,"focus returns to target, breath carries on")
	var landings := 0
	for i in 3*hz/10:
		expr.advance(dt,0.,0.,false,i*dt/.3,0.)
		if expr.landed: landings += 1
	var bend := 0.
	for i in 5*hz:
		expr.advance(dt,0.,0.,false,0.,0.)
		bend = maxf(bend,expr.settle)
	_check(landings==1 and bend>.56 and expr.settle==0.,"one landing, knee flex and rest")
	_check(expr.exertion<.02,"breath settles")


func _face(mage: Wizard) -> void:
	var face := mage.hair.face
	mage.pose(.37,0.,0.,0.,0.)
	var rest: Vector2 = face.get_shader_parameter("response")
	var chin: Vector3 = mage.j.head.global_basis.z.normalized()
	mage.pose(5.82,0.,0.,0.,0.)
	var alert: Vector2 = face.get_shader_parameter("response")
	_check(alert.x>rest.x and alert.y<rest.y,"brows and mouth react to a glance")
	mage.pose(5.82,0.,0.,.36,0.)
	_check(face.get_shader_parameter("response")==Vector2.ZERO,"focused cast releases both mouth corners")
	mage.pose(5.82,0.,0.,0.,.48)
	_check(face.get_shader_parameter("response")==Vector2.ZERO,"no lingering smile during roll")
	mage.presence.frame_face(33.,0.,1.)
	mage.pose(.37,0.,0.,0.,0.)
	var forward: Vector3 = mage.j.head.global_basis.z.normalized()
	_check(forward.y>chin.y+.10 and forward.angle_to(chin)<.17,"game view clears brim without turning to camera")
	mage.presence.frame_face(33.,PI,1.)
	_check(mage.presence.horizon<.001,"facing away keeps normal posture")
	mage.presence.frame_face(1.5,0.,1.)
	mage.pose(.37,0.,0.,0.,0.)
	_check(chin.distance_to(mage.j.head.global_basis.z.normalized())<.0001,"portrait restores normal posture")
	mage.change_costume(Wizard.Look.MOON)
	mage.pose(.37,0.,0.,0.,0.)
	var quiet: Vector2 = face.get_shader_parameter("response")
	_check(quiet.x>0. and quiet.x<rest.x,"shadow rests with a more reserved expression")
	mage.change_costume(Wizard.Look.VIOLET)


func _run() -> void:
	var reference := _wind(60)
	for hz in [30,60,120]:
		_breath(hz)
		if hz!=60: _check(_wind(hz).distance_to(reference)<.002,"similar inertia at %s Hz"%hz)
	var mage := Wizard.new()
	root.add_child(mage)
	_face(mage)
	mage.pose(1.43,0.,0.,0.,0.)
	var face := mage.hair.face
	_check(face.get_shader_parameter("blink")>.99,"first blink")
	mage.pose(9.73,0.,0.,0.,0.)
	_check(face.get_shader_parameter("blink")<.01,"blink spacing changes")
	for look in Wizard.LOOKS.size():
		mage.change_costume(look)
		for i in 18:
			mage.cloth.advance(Vector3.ZERO,Vector3.LEFT*4.,.2,.03,i/60.,1./60.,true,true)
		mage.pose(.3,1.2,.72,.24,0.)
		var hem := mage.robe._hem.transform
		var crown := mage.hat._crown.transform
		for i in 20: mage.pose(.3,1.2,.72,.24,0.)
		_check(hem.is_equal_approx(mage.robe._hem.transform) and crown.is_equal_approx(mage.hat._crown.transform),
				"no accumulating transforms on %s"%look)
		mage.reset_motion()
		_check(mage.cloth.tail.angle.is_zero_approx() and mage.cloth.wind.is_zero_approx(),"reset clears wind")
	mage.hands.start_throw(FieldKit.Item.MOUSE)
	mage.hands.toss = .05
	_check(mage.hands.grip()==1.,"quick release starts with closed fingers")
	mage.free()
	print("Cloth and expressions: %d passed, %d failed"%[passed,failed])
	quit(int(failed!=0))
