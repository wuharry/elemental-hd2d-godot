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


func _gaze(mage: Wizard) -> void:
	var face := mage.hair.face
	mage.pose(.78,0.,0.,0.,0.)
	var resting: Vector2 = face.get_shader_parameter("glance")
	mage.pose(.98,0.,0.,0.,0.)
	_check(resting.length()>.01 and resting.length()<.05 and resting==face.get_shader_parameter("glance"),
			"small refocus holds still between saccades")
	mage.pose(.98,0.,1.,0.,0.)
	_check(face.get_shader_parameter("glance")==Vector2.ZERO,"run interrupts resting fixation")
	mage.change_costume(Wizard.Look.FEATHER)
	mage.hands.item = FieldKit.Item.MOUSE
	mage.hands.carry = 1.
	for i in 5: mage.presence.advance(1./60.,0.,0.,true,0.,0.)
	mage.pose(.37,0.,0.,0.,0.)
	var start: Vector3 = mage.j.head.global_basis.z.normalized()
	_check(mage.presence.inspect>.99 and start.x<.12,"eyes lead neck on pickup")
	for i in 7: mage.presence.advance(1./60.,0.,0.,true,0.,0.)
	mage.pose(.37,0.,0.,0.,0.)
	var low: Vector2 = face.get_shader_parameter("glance")
	var lowered: Vector3 = mage.j.head.global_basis.z.normalized()
	mage.hands.item = FieldKit.Item.STAR
	mage.hands.high = true
	mage.pose(.37,0.,0.,0.,0.)
	var high: Vector2 = face.get_shader_parameter("glance")
	var raised: Vector3 = mage.j.head.global_basis.z.normalized()
	_check(lowered.x>.27 and raised.y>lowered.y+.02,"neck follows grip height after gaze")
	_check(low.x>0. and high.x>0. and low.y+.025<high.y and high.y<0.,"eyes follow different palm heights")
	_check(face.get_shader_parameter("near_focus")==1.,"convergence on pickup")
	mage.hands.toss = 1.
	mage.presence.advance(1./60.,0.,0.,false,0.,0.)
	mage.pose(.37,0.,0.,0.,0.)
	_check(face.get_shader_parameter("glance")==Vector2.ZERO and face.get_shader_parameter("near_focus")==0.,
			"throw releases near focus")
	_check(mage.presence.inspect_turn>0.,"neck eases out on early release")
	for i in 7: mage.presence.advance(1./60.,0.,0.,false,0.,0.)
	_check(mage.presence.inspect_turn==0.,"neck back to neutral")
	mage.reset_motion()
	mage.change_costume(Wizard.Look.VIOLET)
	mage.pose(.37,0.,0.,.34,0.)
	var load: Vector2 = face.get_shader_parameter("glance")
	mage.pose(.37,0.,0.,.56,0.)
	var shoot: Vector2 = face.get_shader_parameter("glance")
	_check(load.x<-.04 and shoot.x>.04,"eyes counter head turn from windup to release")


func _mantle(mage: Wizard) -> void:
	mage.reset_motion()
	mage.pose(.37,.6,0.,0.,0.)
	var waist := mage.robe._hem.transform
	var cape := mage.robe._cape
	_check(cape.size()>=2,"violet mantle has fabric and trim")
	if cape.size()<2: return
	var rest := cape[0].get_blend_shape_value(0)
	mage.pose(.37,.6,0.,.58,0.)
	_check(cape[0].get_blend_shape_value(0)>rest+.4,"casting arm lifts the mantle")
	for part in cape:
		var vertices: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for side in 2:
			var weight := part.get_blend_shape_value(side)
			_check(is_equal_approx(weight,cape[0].get_blend_shape_value(side)),"trim follows fabric")
			var delta: PackedVector3Array = part.mesh.surface_get_blend_shape_arrays(0)[side][Mesh.ARRAY_VERTEX]
			var fixed := true
			var base := Vector2(INF,-INF)
			var raised := Vector2(INF,-INF)
			for i in vertices.size():
				var p := vertices[i]
				var x := p.x*(2*side-1)
				if x<.08 and not delta[i].is_zero_approx(): fixed = false
				if x<.31: continue
				var y := p.y+delta[i].y
				base = Vector2(minf(base.x,p.y),maxf(base.y,p.y))
				raised = Vector2(minf(raised.x,y),maxf(raised.y,y))
			_check(fixed,"neck and opposite shoulder stay anchored")
			_check(base.y>base.x and raised.x>base.x and raised.y-raised.x>.38*(base.y-base.x),
					"raised mantle keeps its curved profile")
	mage.pose(.37,.6,0.,0.,.42)
	mage.pose(.37,.6,0.,0.,0.)
	_check(waist.is_equal_approx(mage.robe._hem.transform),"skirt returns to belt after tuck")


func _buckle(mage: Wizard) -> void:
	# 對照腰釦下尖的空間，含抬膝後的布片和金線。
	for stride in [.47,3.38]:
		mage.pose(.37,stride,1.,0.,0.)
		var front := -INF
		for part in mage.robe._skirt_panels:
			var vertices: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var delta: PackedVector3Array = part.mesh.surface_get_blend_shape_arrays(0)[0][Mesh.ARRAY_VERTEX]
			var weight := part.get_blend_shape_value(0)
			var rel: Transform3D = mage.j.body.global_transform.affine_inverse()*part.global_transform
			for i in vertices.size():
				var p := rel*(vertices[i]+weight*delta[i])
				if absf(p.x)<.048 and p.y>.070: front = maxf(front,p.z)
		_check(front>0. and front<.138,"raised skirt clears the belt buckle at stride %s"%stride)


func _run() -> void:
	var reference := _wind(60)
	for hz in [30,60,120]:
		_breath(hz)
		if hz!=60: _check(_wind(hz).distance_to(reference)<.002,"similar inertia at %s Hz"%hz)
	var mage := Wizard.new()
	root.add_child(mage)
	_face(mage)
	_gaze(mage)
	_mantle(mage)
	_buckle(mage)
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
