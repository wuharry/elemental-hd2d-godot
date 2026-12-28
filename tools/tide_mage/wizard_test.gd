extends "res://tools/tide_mage/wizard_game.gd"
## godot --headless --path . --fixed-fps 60 --script res://tools/tide_mage/wizard_test.gd -- --dev --scene=forest
const Face := Driver.Wizard.Face
const Toon := preload("res://tools/anime_mage/anime_toon.gdshader")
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


# 臉型共用的標準。鼻尖在正中央最前面，下巴比臉頰窄，左右對稱。
func _shape(mage: Driver.Wizard, label: String) -> void:
	var data := mage.hair.portrait.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var region: Vector4 = mage.hair.face.get_shader_parameter("eye_region")
	var bands := {"chin":Face.tall(.050),"cheek":Face.tall(.200)}
	var wide := {"chin":Vector2.ZERO,"cheek":Vector2.ZERO}
	var tip := Vector3.ZERO
	var lashes := 0
	var eye := Rect2()
	for i in points.size():
		var p := points[i]
		# 睫毛是臉上突出的網格，頂點色 R 為 1。
		if colors[i].r>.5:
			if lashes==0: eye = Rect2(absf(p.x),p.y,0,0)
			eye = eye.expand(Vector2(absf(p.x),p.y))
			lashes += 1
			continue
		if p.z>tip.z: tip = p
		for key: String in bands:
			if absf(p.y-bands[key])<.006: wide[key] = Vector2(minf(wide[key].x,p.x),maxf(wide[key].y,p.x))
	_check(lashes>100 and eye.position.x<region.x and eye.end.x>region.x and eye.end.y>Face.tall(region.y),"lashes wrap the painted eye "+label)
	_check(absf(tip.x)<.004 and tip.y>Face.tall(.10) and tip.y<Face.tall(.15),"nose tip leads the profile "+label)
	for key: String in wide: _check(absf(wide[key].x+wide[key].y)<.002,"symmetric "+key+" "+label)
	_check(wide.chin.y<wide.cheek.y*.55,"small chin "+label)
	# 眼白之間略窄於一個眼寬，眼尾留在臉的輪廓以內。
	var gap := (region.x-region.z)/region.z
	_check(gap>.65 and gap<.85 and region.x+region.z<wide.cheek.y*.86,"eye spacing "+label)


# 沒有漏換到動漫材質的零件，否則會出現一塊舊式漸層。
func _materials(mage: Driver.Wizard) -> void:
	var count := 0
	for mesh: MeshInstance3D in mage.find_children("*","MeshInstance3D",true,false):
		var surface := mesh.material_override as ShaderMaterial
		if not surface: continue
		_check(surface.shader!=Driver.Wizard.Geo.Toon,"flat shading on every part: "+str(mesh.get_path()))
		if surface.shader==Toon: count += 1
	_check(count>20,"anime material in use")


func _expression(mage: Driver.Wizard) -> void:
	var face := mage.hair.face
	var mesh := mage.hair.portrait.mesh
	mage.idle.scene = mage.idle.Scene.TOWN
	mage.idle._sample(2.85,1.)
	mage.pose(.37,0.,0.,0.,0.)
	var grin: Vector4 = face.get_shader_parameter("lip_shape")
	_check(grin.x>19. and grin.y>4. and face.get_shader_parameter("blink")>.99,"smiling wave")
	_check(face.next_pass.get_shader_parameter("lip_shape")==grin,"outline follows smile")
	mage.idle.reset()
	mage.idle.accent = 1.
	mage.pose(.37,0.,0.,0.,0.)
	var wonder: Vector2 = face.get_shader_parameter("feeling")
	var part: float = face.get_shader_parameter("release")
	_check(wonder.y>.28 and part>.15 and part<.3 and part==face.next_pass.get_shader_parameter("release"),"surprise opens eyes and parts lips")
	mage.idle.reset()
	mage.presence.exhale = 1.
	mage.pose(.37,0.,0.,0.,0.)
	var breath: Vector4 = face.get_shader_parameter("lip_shape")
	_check(breath.w==1. and breath.x<8. and face.get_shader_parameter("release")<.3,"rounded breath")
	mage.presence.exhale = 0.
	mage.pose(.37,0.,0.,0.,0.)
	var rest: Vector2 = face.get_shader_parameter("response")
	_check(is_zero_approx(rest.y),"resting eye and lip corners level")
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
	var shout: Vector4 = face.get_shader_parameter("lip_shape")
	_check(shout.x>14. and shout.w==0. and shout==face.next_pass.get_shader_parameter("lip_shape"),"cast mouth and outline")
	_check(face.next_pass.get_shader_parameter("release")==face.get_shader_parameter("release"),"jaw and contour open together")
	var lifted: Vector2 = face.get_shader_parameter("feeling")
	_check(lifted.y>0. and lifted.x==0.,"release opens upper lids")
	mage.pose(3.,0.,0.,0.,.46)
	_check(face.get_shader_parameter("blink")>.99 and face.get_shader_parameter("release")==0.,"roll protects eyes")
	_check(face.next_pass.get_shader_parameter("release")==0.,"roll closes the lip silhouette")
	mage.pose(3.42,0.,0.,0.,0.)
	_check(face.get_shader_parameter("focus")==0. and face.get_shader_parameter("blink")==0.,"relaxed after action")
	_check(face.get_shader_parameter("feeling")==Vector2.ZERO,"lids relax after release")
	_check(face.get_shader_parameter("lip_shape")==face.next_pass.get_shader_parameter("lip_shape"),"outline relaxes with lip corners")
	_check(mage.hair.portrait.mesh==mesh,"expression keeps face mesh")


func _hair_turn(mage: Driver.Wizard) -> void:
	var yaw := mage.rotation.y
	var mat := mage.hair.hair_material
	mage.rotation.y = PI-.02
	mage.pose(0.,0.,0.,0.,0.)
	mage.rotation.y = -PI+.02
	mage.pose(1./60.,0.,0.,0.,0.)
	var lag: Vector4 = mat.get_shader_parameter("hair_motion")
	var tips: Vector4 = mat.get_shader_parameter("hair_tips")
	_check(lag.x<0. and lag.x>-.018,"hair trails short arc across PI")
	_check(tips.x<0. and tips.x>lag.x,"fine strands start later")
	_check(mat.next_pass.get_shader_parameter("hair_motion")==lag,"hair and outline follow together")
	_check(mat.next_pass.get_shader_parameter("hair_tips")==tips,"fine strands and outline follow together")
	for frame in range(2,32):
		mage.pose(frame/60.,0.,0.,0.,0.)
	var rest: Vector4 = mat.get_shader_parameter("hair_motion")
	tips = mat.get_shader_parameter("hair_tips")
	_check(absf(rest.x)<.0001 and absf(tips.x)<.0004,"turn settles")
	mage.rotation.y = yaw
	mage.pose(.31,0.,0.,0.,0.)
	_check(mat.get_shader_parameter("hair_tips")==Vector4.ZERO,"timeline jump clears spring")
	var spring := Driver.Wizard.Hair.Spring.new()
	var target := Vector4(-.08,.02,.01,.03)
	spring.advance(target,.1,15.,10.2)
	var single := spring.offset
	spring.reset()
	for i in 12: spring.advance(target,1./120.,15.,10.2)
	_check(spring.offset.is_equal_approx(single),"hair spring independent of frame subdivision")


func _idles(driver: Driver, game: Node) -> void:
	const Place := Driver.Wizard.Idle.Scene
	var player := driver.player
	var idle := driver.wizard.idle
	var before := player.position
	var sky: TimeOfDay = game.time_of_day
	var weather := sky.weather
	sky.weather = "clear"
	var locations := {Vector2(-2,0):Place.BRIDGE, Vector2(6.4,4):Place.FIRE,
			Vector2(8.7,-8.65):Place.ALTAR, Vector2(1.05,-2.65):Place.BANK, Vector2(22.8,-1.75):Place.FOREST}
	for location: Vector2 in locations:
		player.position = Vector3(location.x,0.,location.y)
		_check(idle._choose(game.world,sky,player)==locations[location],"place reaction %s"%location)
	sky.weather = "rain"
	_check(idle._choose(game.world,sky,player)==(Place.COLD if sky.is_snowing() else Place.RAIN),"weather idle")
	sky.weather = weather
	player.position = before
	var aim := player.aim_dir
	var queued := player.queue.slots.duplicate()
	idle.reset()
	idle._rng.seed = 227
	idle.advance(1.7,game.world,sky,player,false)
	_check(idle.elapsed<0. and idle.head==Vector3.ZERO,"pause before gesture")
	idle.advance(1.2,game.world,sky,player,false)
	_check(idle.head.length()>.2 and idle.reach==0.,"look around first")
	idle.advance(1.9,game.world,sky,player,false)
	_check(idle.reach>.99 and not idle.special,"place gesture after looking")
	idle.advance(2.4,game.world,sky,player,false)
	_check(idle.elapsed<0. and idle.reach==0.,"rest between chains")
	idle._rng.seed = 227
	idle.advance(-idle.elapsed+5.4,game.world,sky,player,false)
	idle.advance(-idle.elapsed+6.5,game.world,sky,player,false)
	driver.wizard.pose(6.5,0.,0.,0.,0.)
	_check(idle.special and idle._star.visible and idle.palm>.99,"star follows two ordinary chains")
	_check(player.position==before and player.aim_dir==aim and queued==player.queue.slots,"idle leaves game controls intact")
	idle.advance(2.3,game.world,sky,player,false)
	idle.advance(-idle.elapsed+3.,game.world,sky,player,false)
	_check(not idle.special and not idle._star.visible,"no consecutive specials")
	idle.advance(.04,game.world,sky,player,true)
	_check(idle.reach>0. and idle.reach<1.,"interruption blends out")
	idle.advance(.10,game.world,sky,player,false)
	_check(idle.reach==0. and idle.elapsed<0.,"gesture cancelled even after short input")
	idle._last_bonus = false


func _start_star(driver: Driver) -> void:
	var idle := driver.wizard.idle
	idle.reset()
	idle._rng.seed = 0
	idle.advance(8.3,driver._game.world,driver._game.time_of_day,driver.player,false)
	driver.wizard.pose(8.3,0.,0.,0.,0.)
	_check(idle._star.visible,"special idle playing")


# 連續檢查走路與出手的手腕、杖向。用前臂長度求腕端，不依賴握點的位置。
func _movement(mage: Driver.Wizard) -> void:
	var j := mage.j
	var forward := mage.global_basis.z.normalized()
	var max_bend := 0.
	for motion: float in [0.,1.]:
		for phase in 61:
			var t := phase/60.
			mage.pose(t,t*TAU,motion,t,0.)
			var wrist: Vector3 = j.fore_r.to_global(Vector3.DOWN*mage.PALM*mage.reach)
			_check(wrist.distance_to(j.hand_r.to_global(Vector3(0,.055,0)))<.0001,"wrist meets grip")
			_check(mage.wand.global_position.distance_to(j.hand_r.global_position)<.0001,"staff stays in palm")
			max_bend = maxf(max_bend,j.fore_r.global_basis.y.angle_to(j.hand_r.global_basis.y))
			if phase==36:
				_check(mage.wand.global_basis.y.normalized().dot(forward)>.76,"casts point forward")
	_check(max_bend<deg_to_rad(45.),"wrist angle")
	# 踩實地面期間，角色往前移的距離應被靴底相對身體的後移抵消。
	mage.pose(0.,TAU*.20,1.,0.,0.)
	var planted: Vector3 = j.foot_r.global_position
	mage.pose(.05,TAU*.30,1.,0.,0.)
	var travel := forward*Driver.Wizard.Steps.STRIDE*.10
	_check((j.foot_r.global_position+travel).distance_to(planted)<.001,"right boot planted")
	# 比較相鄰兩幀的升降量，避免在帽簷換肩膀、肩膀換袖口時重心突然急折。
	var last_y := .68
	var dy := 0.
	var height_change := 0.
	var frames := roundi(60.*Driver.ROLL_SECONDS)
	for frame in frames+1:
		var phase := float(frame)/frames
		mage.pose(frame/60.,phase*TAU,1.,0.,phase)
		var y: float = j.pivot.position.y
		height_change = maxf(height_change,absf(y-last_y-dy))
		dy = y-last_y
		last_y = y
	_check(height_change<.08 and mage.wand.visible,"roll support transitions")
	print("Max wrist angle %.1f deg, roll height second difference %.3f" % [rad_to_deg(max_bend),height_change])


func _casting(driver: Driver) -> void:
	const DT := 1./60.
	driver.player.charge_progress = 1.
	var first := driver._casting(DT)
	_check(first>0. and first<.05,"start charge without snapping")
	for i in 24: driver._casting(DT)
	var held := driver._cast
	driver.player.charge_progress = 0.
	_check(driver._casting(DT)<held and driver._cast>0.,"cancel lowers arm")
	driver._release()
	var release := driver._casting(DT)
	_check(release>held-.03 and release<held+.05,"release from current charge")
	for i in 45: driver._casting(DT)
	_check(driver._cast==0.,"return to idle")


func _wardrobe(driver: Driver) -> void:
	const Look := Driver.Wizard.Look
	var mage := driver.wizard
	var player := driver.player
	var face := mage.hair.portrait.mesh
	var material := mage.hair.face
	var neck := mage.neck
	var staff := mage.wand
	for look in [Look.FOREST,Look.TIDE,Look.VIOLET,Look.MOON,Look.FEATHER,Look.MOON]:
		# 首次進入影職只切換職業，不按試穿鍵。
		if look==Look.MOON and not player.physical_enabled:
			player.set_physical_enabled(true)
		else:
			_tap(KEY_H)
		await process_frame
		await physics_frame
		_check(mage.costume==look and player.physical_enabled==(look>=Look.MOON),"costume cycle %d"%look)
		for index in mage._closet:
			for part: Node3D in mage._closet[index].parts:
				_check(part.is_visible_in_tree()==(index==look),"only current outfit visible %d"%look)
		_check(mage.hair.portrait.mesh==face and mage.hair.portrait.material_override==material,"costume keeps face")
		_check(mage.neck==neck and neck.is_visible_in_tree(),"costume keeps neck")
		_check(staff.visible==(look<Look.MOON) and mage.wand.visible,"only active weapon visible")
	for slots: Array in mage.mounts.values():
		_check(slots.size()==Driver.Wizard.LOOKS.size(),"one mount per outfit after wrap")
	_check(mage.wand is Driver.Wizard.Blade and mage.wand.get_parent()==mage.j.hand_r,"auto equip blade")
	# 真實普攻的命中幀，刀尖應已由身旁揮到正前方。
	_check(player.request_physical(Player.Action.ATTACK),"physical attack request")
	var move: Dictionary = PhysicalCombat.MOVES[Player.Action.ATTACK]
	for i in roundi(move.hit*60.): await physics_frame
	_check(mage.sword_action==Player.Action.ATTACK and mage.combo==1,"shadow follows physical combo")
	_check(driver._trail.visible and driver._game.spell_runtime.melee._trail.layers==0,"draw only the blade path")
	_check(mage.to_local(mage.wand.tip()).z>1. and not staff.visible,"blade reaches forward at hit")
	for i in ceili(move.total*60.): await process_frame
	_check(mage.sword_action==PhysicalCombat.IDLE,"attack recovery")


func _carry(driver: Driver) -> void:
	var p := driver.player
	var mage := driver.wizard
	var before := p.kit.stock.duplicate()
	var forward := p.aim_dir
	_check(p.begin_item(FieldKit.Item.MOUSE,"test"),"hold decoy")
	p.kit.aim = Vector3.LEFT*.6
	for i in 16: await physics_frame
	_check(p.aim_dir==forward and p.look_direction()==Vector3.LEFT,"aim decoy without overwriting heading")
	_check(driver._held!=null and driver._held.global_position.distance_to(mage.palm.global_position)<.0001 \
			and mage.hands.carry==1. and mage.wand.visible,"left palm carries decoy, right hand keeps blade")
	driver.show_model(false)
	_check(driver._held==null and p.item_socket==null and not p.motion_3d and not p.gadget_model.is_valid(),"pixel keeps original kit")
	_check(not driver._contacts_patch.visible and not driver._trail.visible and driver._game.spell_runtime.melee._trail.layers!=0,
			"switching back removes boot contacts and restores original slash")
	driver.show_model(true)
	for i in 10: await physics_frame
	_check(driver._held!=null and p.motion_3d and driver._held.item==FieldKit.Item.MOUSE,"return to 3D with same item")
	p.kit.cancel()
	for i in 14: await physics_frame
	_check(mage.hands.carry==0. and driver._held==null and p.kit.stock==before,"cancel lowers empty hand")
	_check(p.begin_item(FieldKit.Item.SMOKE,"test"),"hold smoke")
	# 朝前投才能在脫手後量到獨立飛行。腳下煙幕在第八幀已引爆。
	p.kit.aim = forward*.65
	for i in 12: await physics_frame
	var bottle := driver._held
	p.kit.release("test")
	for i in 2: await physics_frame
	_check(bottle.get_child(0).global_position.distance_to(mage.palm.global_position)<.002,"bottle follows fingers while pushing off")
	for i in 4: await physics_frame
	_check(is_instance_valid(bottle) and bottle.get_parent() is FieldGadgets,"same bottle now in flight")
	_check(driver._held==null and mage.hands.toss>.7 and p.kit.stock[FieldKit.Item.SMOKE]==before[FieldKit.Item.SMOKE]-1,
			"throw from raised hand once")
	for i in 3: await physics_frame
	_check(is_instance_valid(bottle) and bottle.get_child(0).transform.is_equal_approx(Transform3D.IDENTITY),
			"flight no longer follows palm")
	for i in 22: await physics_frame
	_check(mage.hands.toss==0. and mage.hands.carry==0. and mage.hands.lag.length()<.002,"settle after release")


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
	_check(mage.face_shape==Face.STANDARD,"standard face on entry")
	var face := mage.hair.portrait.mesh
	for shape in Face.FORMS.size():
		mage.set_face_shape(shape)
		_shape(mage,mage.face_name())
	_check(mage.hair.portrait.mesh==face,"shape order ends on the standard face")
	_materials(mage)
	_expression(mage)
	_movement(mage)
	_casting(driver)
	_hair_turn(mage)
	_idles(driver,game)
	var pitch := rig.pitch_deg
	var distance := rig.distance
	var light_range := player.staff_light.omni_range
	var original_aim := player.aim_dir
	var aim := Vector3.BACK.rotated(Vector3.UP,rig.yaw()+1.17)
	player.aim_dir = aim
	mage.presence.frame_face(33.,0.,1.)
	_check(mage.presence.horizon>.15,"exploration lifts head")
	_tap(KEY_J)
	_tap(KEY_J)
	_check(driver.mode==2,"portrait")
	_check(is_zero_approx(mage.presence.horizon),"portrait clears exploration tilt")
	for i in 5: await process_frame
	_check(absf(angle_difference(mage.rotation.y,rig.yaw()))<.001 and aim==player.aim_dir,"portrait ignores previous aim")
	_tap(KEY_LEFT)
	_tap(KEY_LEFT)
	for i in 24: await process_frame
	_check(absf(angle_difference(mage.rotation.y,rig.yaw()-PI*.5))<.01 and aim==player.aim_dir,"profile without re-aim")
	# 施法出手時胸口大幅扭轉，凍結這幀換臉，檢查前頸仍對準下巴。
	mage.pose(.31,0.,0.,.58,0.)
	for i in Face.FORMS.size():
		_tap(KEY_B)
		_check(mage.face_shape==i and mage.hair.portrait.mesh==mage.hair.face_meshes[i],"B cycles the face shape")
		_check(mage.hair.face.get_shader_parameter("eye_region")==Face.FORMS[i].eye,"painted eyes follow the face shape")
		var head: Node3D = mage.j.head
		_check(mage.neck.basis.orthonormalized().is_equal_approx(head.basis.orthonormalized()),"throat follows jaw")
		_check((mage.neck.transform*(head.position/mage.torso_size)).is_equal_approx(head.position),"neck pivot")
	_check(mage.hair.portrait.mesh==face,"cached jaw")
	_tap(KEY_J)
	_check(rig.pitch_deg==pitch and rig.distance==distance,"normal view")
	_check(absf(angle_difference(mage.rotation.y,rig.yaw()+1.17))<.001 and aim==player.aim_dir,"exit restores aim heading")
	player.aim_dir = original_aim
	_tap(KEY_P)
	_check(not mage.visible and player.sprite.layers==2 and player.hand_sprite.layers==2,"pixel")
	_tap(KEY_P)
	_start_star(driver)
	_tap(KEY_K)
	for i in 15: await process_frame
	_check(not mage.idle._star.visible and mage.idle.reach==0.,"roll cancels star")
	_check(not mage.wand.visible and driver._roll>0. and player.physical.action==PhysicalCombat.IDLE,"animated roll")
	_check(player.staff_light.omni_range<.02,"folded staff dims")
	for i in 31: await process_frame
	_check(before.distance_to(player.position)<.001 and mage.wand.visible,"no added displacement")
	_check(is_equal_approx(player.staff_light.omni_range,light_range),"staff light restored")
	_tap(KEY_K)
	for i in 20: await process_frame
	var head_before: Vector3 = mage.j.head.global_position
	driver._release()
	await process_frame
	_check(driver._roll>.40 and head_before.distance_to(mage.j.head.global_position)<.5,"interrupt preview without snapping upright")
	for i in 45: await process_frame
	_check(driver._roll==0. and mage.wand.visible,"interrupted roll recovers")
	_start_star(driver)
	player.move_input = Vector2.RIGHT
	for i in 14: await process_frame
	_check(not mage.idle._star.visible and mage.idle.reach==0.,"walking cancels star")
	_check(player.position.distance_to(before)>.25 and driver._motion>.7,"travel")
	player.move_input = Vector2.ZERO
	for i in 18: await process_frame
	_start_star(driver)
	_tap(KEY_2)
	_tap(KEY_SPACE)
	for i in 5: await process_frame
	_check(driver._cast>0. and driver._cast<.48 and player.queue.is_empty(),"fire")
	# process_frame 在 _process 回呼之前，等到這一幀所有渲染姿勢和燈位都同步後再比對。
	await physics_frame
	_check(player.staff_light.global_position.distance_to(mage.wand.tip())<.0001,"staff light")
	for i in 5: await process_frame
	_check(not mage.idle._star.visible and mage.idle.reach==0.,"spell cancels star")
	for destination in ["village","forest"]:
		game.switch_scene(destination)
		for i in 5: await process_frame
		_check(game.world.def.id==destination and driver.wizard==mage and mage.face_shape==Face.STANDARD and mage.visible,"travel and retain wizard")
	await _wardrobe(driver)
	_materials(mage)
	await _carry(driver)
	# 近戰試玩沿用角色本身的翻滾時長，不另啟 K 的原地預覽。
	_check(player.request_physical(Player.Action.ROLL),"physical roll request")
	for i in 7: await process_frame
	_check(driver._roll==0. and mage.wand.visible and mage.wand.scale.is_equal_approx(Vector3.ONE) \
			and mage.wand.tip().distance_to(mage.j.hand_r.global_position)>.75*Driver.SIZE,"physical roll keeps full blade")
	for i in 16: await process_frame
	_check(mage.wand.visible and player.physical.action==PhysicalCombat.IDLE,"physical roll recovery")
	var blade := mage.wand
	player.set_physical_enabled(false)
	for i in 2: await process_frame
	_check(mage.costume==Driver.Wizard.Look.VIOLET and mage.wand.visible and not blade.visible,"switch back to staff")
	print("Wizard integration: ","PASS" if failures==0 else "FAIL "+str(failures))
	quit(int(failures!=0))
