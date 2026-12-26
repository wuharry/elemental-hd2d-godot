extends "res://tools/tide_mage/wizard_game.gd"
## godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_test.gd -- --dev --scene=forest
var failures := 0


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func _tap(code: Key) -> void:
	for pressed in [true,false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		root.push_input(e,true)


# 取同一高度的整圈頂點。只看前半臉會漏掉眼線兩側的最寬點。
func _section(points: PackedVector3Array, y: float) -> Vector2:
	var nearest := INF
	var result := Vector2.ZERO
	for p in points:
		var d := absf(p.y-y)
		if d>nearest: continue
		if d<nearest:
			nearest = d
			result = Vector2.ZERO
		result = result.max(Vector2(absf(p.x),p.z))
	return result


# 取指定位置附近的正面頂點，分辨整段唇面隆起和成對的唇峰。
func _depth(points: PackedVector3Array, x: float, y: float) -> float:
	var target := Vector2(x,y)
	var distance := INF
	var depth := -INF
	for p in points:
		if p.z<=0.: continue
		var d := target.distance_squared_to(Vector2(p.x,p.y))
		if d<distance:
			distance = d
			depth = p.z
	return depth


# 正面用兩款動漫試作的收尖範圍。側面另以鼻尖到頦底為 1，量頦前點後退量。
func _profile(mesh: Mesh) -> void:
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var low := mesh.get_aabb().position.y
	var temples := _section(points,.210).x
	var chin := _section(points,.061).x/temples
	var jaw := _section(points,.106).x/temples
	var cheek := _section(points,.136).x/temples
	var tip := _section(points,.039).y
	var crest := _section(points,.055).y
	var setback := (_section(points,.144).y-crest)/(.144-low)
	var lower := _section(points,.085).y
	print("Chin setback / nose height %.3f, chin / upper face width %.3f" % [setback,chin])
	_check(absf(setback-.445)<.005,"profile setback")
	_check(absf(chin-.337)<.005 and jaw>.61 and jaw<.68,"jaw taper")
	_check(cheek>.72 and cheek<.735,"cheek width at nose")
	_check(crest>tip+.002 and crest<tip+.007,"rounded chin")
	_check(lower>_section(points,.0905).y and _section(points,.101).y>lower,"lip seam")
	# 下唇前緣向下轉圓，最突出處仍在上唇後方。
	var rim := _section(points,.082).y
	_check(rim>.212 and rim<lower and lower<.215,"lower lip curve")
	var center := _depth(points,0.,.101)
	for side: float in [-1.,1.]:
		_check(_depth(points,side*.009,.101)>center+.0002,"upper lip peak")
		var wing := _depth(points,side*.016,.137)
		var outside := _depth(points,side*.025,.137)
		_check(wing>_depth(points,side*.016,.132)+.005 and wing>outside+.007,"nasal wing")
		_check(outside>_depth(points,side*.036,.137) and outside<.214,"outer wing blends into cheek")


# 用相同頭部網格重播待機、蓄力與收杖，避免視線或口型卡在上一個動作。
func _expression(mage: Driver.Wizard) -> void:
	var face := mage.hair.face
	var mesh := mage.hair.portrait.mesh
	_check(face.get_shader_parameter("forest_wizard")==true,"wizard eye material")
	mage.pose(1.43,0.,0.,0.,0.)
	_check(face.get_shader_parameter("blink")>.99,"resting blink")
	mage.pose(1.59,0.,0.,0.,0.)
	var first: Vector2 = face.get_shader_parameter("glance")
	_check(first.x<-.14 and face.get_shader_parameter("feeling")==Vector2.ZERO,"eyes lead brow")
	mage.pose(2.16,0.,0.,0.,0.)
	var glance: Vector2 = face.get_shader_parameter("glance")
	_check(glance.x<-.09 and face.get_shader_parameter("blink")==0.,"glance after blink")
	var relaxed: Vector2 = face.get_shader_parameter("feeling")
	_check(glance.x>first.x and relaxed.x<0. and relaxed.y<0.,"glance settles with lids")
	mage.pose(5.68,0.,0.,0.,0.)
	var alert: Vector2 = face.get_shader_parameter("feeling")
	_check(alert.x>0. and alert.y>0.,"brow follows upward glance")
	mage.pose(5.68,0.,1.,0.,0.)
	_check(face.get_shader_parameter("feeling")==Vector2.ZERO and face.get_shader_parameter("glance")==Vector2.ZERO,"running cancels glance")
	mage.pose(1.43,0.,0.,.35,0.)
	_check(face.get_shader_parameter("focus")>.99 and face.get_shader_parameter("blink")==0.,"focus holds through blink")
	_check(face.get_shader_parameter("release")==0.,"lips closed during preparation")
	mage.pose(1.60,0.,0.,.56,0.)
	_check(face.get_shader_parameter("release")>.99,"release expression")
	var lifted: Vector2 = face.get_shader_parameter("feeling")
	_check(lifted.y>0. and lifted.x==0.,"release opens upper lids")
	mage.pose(3.,0.,0.,0.,.46)
	_check(face.get_shader_parameter("blink")>.99 and face.get_shader_parameter("release")==0.,"roll protects eyes")
	mage.pose(3.42,0.,0.,0.,0.)
	_check(face.get_shader_parameter("focus")==0. and face.get_shader_parameter("blink")==0.,"relaxed after action")
	_check(face.get_shader_parameter("feeling")==Vector2.ZERO,"lids relax after release")
	_check(mage.hair.portrait.mesh==mesh,"expression keeps face mesh")


func _hair_turn(mage: Driver.Wizard) -> void:
	var yaw := mage.rotation.y
	var mat := mage.hair.hair_material
	mage.rotation.y = PI-.02
	mage.pose(0.,0.,0.,0.,0.)
	mage.rotation.y = -PI+.02
	mage.pose(1./60.,0.,0.,0.,0.)
	var lag: Vector4 = mat.get_shader_parameter("hair_motion")
	_check(lag.x<0. and lag.x>-.018,"hair trails short arc across PI")
	_check(mat.next_pass.get_shader_parameter("hair_motion")==lag,"hair and outline follow together")
	for frame in range(2,32):
		mage.pose(frame/60.,0.,0.,0.,0.)
	var rest: Vector4 = mat.get_shader_parameter("hair_motion")
	_check(absf(rest.x)<.0001,"turn settles")
	mage.rotation.y = yaw
	mage.pose(.31,0.,0.,0.,0.)


# 將實際前頸轉到頭部座標，從領口往上量。接近頦下時應更快地向前轉彎。
func _throat(neck: MeshInstance3D, head: Node3D) -> void:
	var local := head.global_transform.affine_inverse()*neck.global_transform
	var points := PackedVector3Array()
	for vertex: Vector3 in neck.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var p := local*vertex
		if absf(p.x)<.0001 and p.z>0.: points.append(p)
	var collar := _section(points,-.040).y
	var mid := _section(points,.0).y
	var upper := _section(points,.020).y
	var throat := _section(points,.033).y
	_check(collar<mid and mid<upper and upper<throat,"throat slope")
	_check(mid>.080 and mid<.093 and throat>.100 and throat<.113,"throat reach")
	_check((throat-upper)/.013 > (mid-collar)/.040,"throat curvature")


func _start() -> void:
	super()
	await process_frame
	var driver: Driver = root.get_node("WizardPreview")
	var player := driver.player
	var mage := driver.wizard
	var game := player.get_parent()
	var rig := driver.rig
	var before := player.position
	_check(game.world.def.id=="forest" and not game._persist_profile,"fresh forest game")
	_check(mage.visible and player.sprite.layers==0 and player.weapon.sprite.layers==0,"no paper doll")
	_check(mage.face_shape==3 and mage.hair.face.get_shader_parameter("hair_tone")==3,"black bob")
	var face := mage.hair.portrait.mesh
	_profile(face)
	_expression(mage)
	_hair_turn(mage)
	_throat(mage.necks[3],mage.j.head)
	var pitch := rig.pitch_deg
	var distance := rig.distance
	var aim := player.aim_dir
	_tap(KEY_J)
	_tap(KEY_J)
	_check(driver.mode==2,"portrait")
	_tap(KEY_LEFT)
	_tap(KEY_LEFT)
	for i in 24: await process_frame
	_check(absf(angle_difference(mage.rotation.y,rig.yaw()-PI*.5))<.01 and aim==player.aim_dir,"profile without re-aim")
	# 施法出手時胸口大幅扭轉，凍結這幀換臉，檢查前頸仍對準下巴。
	mage.pose(.31,0.,0.,.58,0.)
	for i in [1,2,3]:
		_tap(KEY_B)
		_check(mage.face_shape==i and mage.necks[i].visible and mage.hair.portrait.mesh==mage.hair.face_meshes[i],"shape and neck")
		_check(mage.hair.face.next_pass.get_shader_parameter("soften_features")==(i==3),"feature outline follows face")
		var head: Node3D = mage.j.head
		var neck := mage.necks[i]
		_check(neck.basis.orthonormalized().is_equal_approx(head.basis.orthonormalized()),"throat follows jaw")
		_check((neck.transform*(head.position/mage.torso_size)).is_equal_approx(head.position),"neck pivot")
	_check(mage.hair.portrait.mesh==face,"cached jaw")
	_tap(KEY_J)
	_check(rig.pitch_deg==pitch and rig.distance==distance,"normal view")
	_tap(KEY_P)
	_check(not mage.visible and player.sprite.layers==2 and player.hand_sprite.layers==2,"pixel")
	_tap(KEY_P)
	_tap(KEY_K)
	for i in 15: await process_frame
	_check(not mage.wand.visible and driver._roll>0. and player.physical.action==PhysicalCombat.IDLE,"animated roll")
	for i in 31: await process_frame
	_check(before.distance_to(player.position)<.001 and mage.wand.visible,"no added displacement")
	player.move_input = Vector2.RIGHT
	for i in 14: await process_frame
	_check(player.position.distance_to(before)>.25 and driver._motion>.7,"travel")
	player.move_input = Vector2.ZERO
	_tap(KEY_2)
	_tap(KEY_SPACE)
	for i in 5: await process_frame
	_check(driver._cast>0. and player.queue.is_empty(),"fire")
	# process_frame 在 _process 回呼之前，等到這一幀所有渲染姿勢和燈位都同步後再比對。
	await physics_frame
	_check(player.staff_light.global_position.distance_to(mage.wand.tip())<.0001,"staff light")
	for destination in ["village","forest"]:
		game.switch_scene(destination)
		for i in 5: await process_frame
		_check(game.world.def.id==destination and driver.wizard==mage and mage.face_shape==3 and mage.visible,"travel and retain wizard")
	print("Wizard integration: ","PASS" if failures==0 else "FAIL "+str(failures))
	quit(int(failures!=0))
