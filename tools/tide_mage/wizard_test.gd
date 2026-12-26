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


# 用生成後的輪廓驗收。鼻尖到頦底為 1，頦前點在從底部往上約四分之一處。
func _profile(mesh: Mesh) -> void:
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var low := mesh.get_aabb().position.y
	var widths := []
	var depths := []
	for y in [.039,.055,.061,.085,.0905,.101,.144,.210]:
		var section := Vector2.ZERO
		for p in points:
			if absf(p.y-y)<.0014 and p.z>.106:
				section.x = maxf(section.x,absf(p.x))
				section.y = maxf(section.y,p.z)
		widths.append(section.x)
		depths.append(section.y)
	var setback: float = (depths[6]-depths[1])/(.144-low)
	var chin: float = widths[2]/widths[7]
	print("Chin setback / nose height %.3f, chin / upper face width %.3f" % [setback,chin])
	_check(setback>.41 and setback<.48,"profile setback")
	_check(chin>.45 and chin<.54 and widths[0]<widths[2] and widths[2]<widths[4],"jaw taper")
	_check(depths[3]>depths[4] and depths[5]>depths[3],"lip seam")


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
