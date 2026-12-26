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
	# 真正的正面是左右對稱。另量轉 45° 後，頦底相對於內外眼角平均深度的投影。
	# 以眼線到頦底為 100，兩份公開參考的頦底都在雙眼中點前約 6。
	for side: float in [-1.,1.]:
		var orbit := .5*(_depth(points,side*.044,.210)+_depth(points,side*.125,.210))
		var projected := (_section(points,low).y-orbit)*sin(PI/4.)*100./(.210-low)
		_check(projected>4. and projected<8.,"chin in front of orbit at 45 degrees")
		_check(orbit>lower-.053 and orbit<lower-.04,"orbital depth")
		# 眼角平均值看不出眼窩中央過度後收，另量虹膜下方的曲面。
		var eye_depth := _depth(points,side*.0865,.210)
		_check(eye_depth>orbit+.005 and eye_depth<orbit+.010,"rounded eye surface")
	var root_z := _depth(points,0.,.210)
	_check(root_z>_depth(points,.044,.21)+.019 and root_z<.215,"bridge follows recessed eyes")
	_check(lower>_section(points,.0905).y and _section(points,.101).y>lower,"lip seam")
	# 下唇前緣向下轉圓，最突出處仍在上唇後方。
	var rim := _section(points,.082).y
	_check(rim>.212 and rim<lower and lower<.215,"lower lip curve")
	# 用眼線至頦底作單位，沿面部截面取唇峰。保留上下唇的前後差，避免兩唇變成同一平面。
	var scale := .210-low
	var lip_peak := -INF
	for p in points:
		if p.y>=.096 and p.y<=.111: lip_peak = maxf(lip_peak,p.z)
	var lip_gap := (lip_peak-lower)/scale
	var lip_setback := (_section(points,.144).y-lip_peak)/scale
	print("Lip separation %.3f, upper lip setback %.3f" % [lip_gap,lip_setback])
	_check(lip_gap>.070 and lip_gap<.085 and lip_setback>.112 and lip_setback<.126,"lip projection")
	var center := _depth(points,0.,.101)
	for side: float in [-1.,1.]:
		_check(_depth(points,side*.009,.101)>center+.0002,"upper lip peak")
		var wing := _depth(points,side*.016,.137)
		var outside := _depth(points,side*.025,.137)
		_check(wing>_depth(points,side*.016,.132)+.005 and wing>outside+.007,"nasal wing")
		_check(outside>_depth(points,side*.036,.137) and outside<.214,"outer wing blends into cheek")


# 只量正面寬度看不出眼窩下方外凸。斜側投影要從眼尾往鼻翼收，兩邊相同。
func _oblique(mesh: Mesh) -> void:
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for angle: float in [45.,55.,60.,68.,75.,82.,90.]:
		var projected := PackedVector3Array()
		var axis := Vector3(cos(deg_to_rad(angle)),0.,sin(deg_to_rad(angle)))
		for p in points:
			projected.append(Vector3(p.dot(axis),p.y,Vector3(-p.x,p.y,p.z).dot(axis)))
		# 同時檢查兩側剪影。鼻下先內收再接上唇，唇縫需在下唇前緣之後。
		if angle>=60.:
			var tip := _section(projected,.144)
			var hollow := _section(projected,.114)
			var lip := _section(projected,.106)
			var seam := _section(projected,.0905)
			var lower := _section(projected,.085)
			for i in 2:
				_check(tip[i]>lip[i]+.015 and lip[i]>hollow[i]+.001,"philtrum at %s side %s"%[angle,i])
				_check(lip[i]>lower[i]+.005 and lower[i]>seam[i]+.001,"lip silhouette at %s side %s"%[angle,i])
			continue
		var upper := _section(projected,.210)
		var cheek := _section(projected,.177)
		var nose := _section(projected,.144)
		# 45° 眼線、頰、鼻尖的外緣近乎垂直，55° 鼻尖應開始超過遠側面頰。
		for i in 2:
			if angle==45.:
				_check(absf(upper[i]-cheek[i])<.005 and absf(cheek[i]-nose[i])<.005,"straight far cheek at 45")
			else:
				_check(nose[i]>cheek[i]+.001 and nose[i]<cheek[i]+.011,"nose clears cheek at 55")
				_check(absf(upper[i]-cheek[i])<.006,"no cheek shelf at 55")
		_check(absf(cheek.x-cheek.y)<.0001 and absf(upper.x-upper.y)<.0001 and absf(nose.x-nose.y)<.0001,"symmetrical oblique projection")


# 用相同頭部網格重播待機、蓄力與收杖，避免視線或口型卡在上一個動作。
func _expression(mage: Driver.Wizard) -> void:
	var face := mage.hair.face
	var mesh := mage.hair.portrait.mesh
	_check(face.get_shader_parameter("forest_wizard")==true,"wizard eye material")
	_check(face.get_shader_parameter("eye_region")==Vector4(.0865,.210,.045,.036),"front eye placement and size")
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
	var spring := Driver.Wizard.Bob.Spring.new()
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
	var neck := mage.necks[mage.face_shape]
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
		_check(mage.necks[mage.face_shape]==neck and neck.is_visible_in_tree(),"costume keeps neck")
		_check(staff.visible==(look<Look.MOON) and mage.wand.visible,"only active weapon visible")
	for slots: Array in mage.mounts.values():
		_check(slots.size()==Driver.Wizard.LOOKS.size(),"one mount per outfit after wrap")
	_check(mage.wand is Driver.Wizard.Blade and mage.wand.get_parent()==mage.j.hand_r,"auto equip blade")
	# 真實普攻的命中幀，刀尖應已由身旁揮到正前方。
	_check(player.request_physical(Player.Action.ATTACK),"physical attack request")
	var move: Dictionary = PhysicalCombat.MOVES[Player.Action.ATTACK]
	for i in roundi(move.hit*60.): await physics_frame
	_check(mage.sword_action==Player.Action.ATTACK and mage.combo==1,"shadow follows physical combo")
	_check(mage.to_local(mage.wand.tip()).z>1. and not staff.visible,"blade reaches forward at hit")
	for i in ceili(move.total*60.): await process_frame
	_check(mage.sword_action==PhysicalCombat.IDLE,"attack recovery")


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
	_oblique(face)
	_expression(mage)
	_movement(mage)
	_casting(driver)
	_hair_turn(mage)
	_throat(mage.necks[3],mage.j.head)
	_idles(driver,game)
	var pitch := rig.pitch_deg
	var distance := rig.distance
	var light_range := player.staff_light.omni_range
	var original_aim := player.aim_dir
	var aim := Vector3.BACK.rotated(Vector3.UP,rig.yaw()+1.17)
	player.aim_dir = aim
	_tap(KEY_J)
	_tap(KEY_J)
	_check(driver.mode==2,"portrait")
	for i in 5: await process_frame
	_check(absf(angle_difference(mage.rotation.y,rig.yaw()))<.001 and aim==player.aim_dir,"portrait ignores previous aim")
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
		_check(game.world.def.id==destination and driver.wizard==mage and mage.face_shape==3 and mage.visible,"travel and retain wizard")
	await _wardrobe(driver)
	# 近戰試玩沿用角色本身的翻滾時長，不另啟 K 的原地預覽。
	_check(player.request_physical(Player.Action.ROLL),"physical roll request")
	for i in 7: await process_frame
	_check(driver._roll==0. and mage.wand.visible and mage.wand.scale.is_equal_approx(Vector3.ONE) \
			and mage.wand.tip().distance_to(mage.j.hand_r.global_position)>.68,"physical roll keeps full blade")
	for i in 16: await process_frame
	_check(mage.wand.visible and player.physical.action==PhysicalCombat.IDLE,"physical roll recovery")
	var blade := mage.wand
	player.set_physical_enabled(false)
	for i in 2: await process_frame
	_check(mage.costume==Driver.Wizard.Look.VIOLET and mage.wand.visible and not blade.visible,"switch back to staff")
	print("Wizard integration: ","PASS" if failures==0 else "FAIL "+str(failures))
	quit(int(failures!=0))
