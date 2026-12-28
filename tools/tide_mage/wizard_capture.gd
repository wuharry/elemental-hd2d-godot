extends SceneTree
## 對照實際遊戲內的兩種外觀。-- --dev --scene=forest --season=summer --time=day
const Driver := preload("res://tools/tide_mage/wizard_driver.gd")
const Face := Driver.Wizard.Face
var game: Node
var driver: Driver
var player: Player
var rig: CameraRig
var failed := false


func _init() -> void:
	_run.call_deferred()


func _shot(tag: String, frames := 5) -> Image:
	for i in frames: await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img.save_png("res://test_output/wizard_"+tag+".png")!=OK:
		failed = true
	print("wizard_",tag)
	return img


func _face(degrees: float) -> void:
	var angle := rig.yaw()+deg_to_rad(degrees)
	if driver.mode==2:
		driver._turn = deg_to_rad(degrees)
	else:
		player.aim_dir = Vector3.BACK.rotated(Vector3.UP,angle)
	driver.wizard.rotation.y = angle


func _portrait_camera(fov: float) -> void:
	driver.set_process(false)
	# 停止更新後不會再按新俯角收回探索時的抬頭量。
	driver.wizard.presence.horizon = 0.
	rig.set_process(false)
	rig.distance = 1.15
	rig.pitch_deg = 1.5
	rig.camera.near = .1
	rig.fov = fov
	rig._update_offsets()


# 比較同一塊皮膚在螢幕上的相對亮度。以頭部座標定點，避開眼白、唇線和髮飾。
func _luma(img: Image, point: Vector3) -> float:
	var head: Node3D = driver.wizard.j.head
	# unproject_position 回傳的是遊戲畫布座標，輸出 PNG 則是實際視窗像素。
	var screen := rig.camera.unproject_position(head.to_global(point))
	var center := Vector2i((screen*Vector2(img.get_size())/root.get_visible_rect().size).round())
	var r := maxi(1,roundi(img.get_height()*.009))
	var total := 0.
	for y in range(center.y-r,center.y+r+1):
		for x in range(center.x-r,center.x+r+1):
			total += img.get_pixel(x,y).get_luminance()
	return total*255./((2*r+1)*(2*r+1))


# --tag=wizard_light 同一鏡位驗四時段。末排同步轉動鏡頭與角色，只改變入射光的相對方向。
func _lighting() -> void:
	_portrait_camera(19.6)
	var mage := driver.wizard
	var times := ["morning","day","dusk","night","day"]
	var angles := [0.,-36.,45.,146.,90.]
	var light_angles := [150.,80.,0.,-80.,-150.]
	var cheeks := {}
	var temples := {}
	var night_neck := 0.
	for row in times.size():
		game.time_of_day.set_time(times[row],true)
		for col in 5:
			var angle: float = angles[col]
			var look := Driver.Wizard.Look.VIOLET if col==0 else Driver.Wizard.Look.FEATHER
			if col==4: look = Driver.Wizard.Look.MOON
			if row==4:
				angle = 0.
				look = Driver.Wizard.Look.FEATHER
				rig.yaw_deg = game.time_of_day.sun.rotation_degrees.y-light_angles[col]
				rig._update_offsets()
			mage.change_costume(look)
			_face(angle)
			mage.pose(.37,.6,0.,0.,0.)
			mage.wand.hide()
			rig.global_position = mage.j.head.to_global(Vector3(0,.206,.018))
			player.staff_light.global_position = mage.wand.tip()
			var img := await _shot("light_%d"%(5*row+col),12 if col==0 else 4)
			if angle!=0.: continue
			var skin := Vector3(.088,Face.tall(.128),Face.surface(.088,.128))
			var left := _luma(img,skin*Vector3(-1,1,1))
			var right := _luma(img,skin)
			var key: String = times[row] if row<4 else str(int(light_angles[col]))
			cheeks[key] = Vector2(left,right)
			if row==4:
				temples[key] = Vector2(_luma(img,Vector3(-.211,.26,.122)),_luma(img,Vector3(.211,.26,.122)))
			if key=="night": night_neck = _luma(img,Vector3(0.,.008,.056))
			print("Cheeks %s: %.1f / %.1f"%[key,left,right])
	# 正面和側光時臉保持乾淨，光轉到背後才在遠側臉頰畫一塊影子，左右會換邊。
	# 夜間要變暗，頦下沒有突兀亮帶。保留數階餘量給不同 GPU。
	print("Night neck: %.1f"%night_neck)
	if cheeks["150"].y-cheeks["150"].x<5. or cheeks["-150"].x-cheeks["-150"].y<5.:
		push_error("Back light did not cross the face")
		failed = true
	for key in ["80","0","-80"]:
		if absf(cheeks[key].x-cheeks[key].y)>4.:
			push_error("Face is not clean in front light")
			failed = true
	print("Temples at -80 / 80: ",temples["-80"]," / ",temples["80"])
	if temples["-80"].x-temples["80"].x<3. or temples["80"].y-temples["-80"].y<3.:
		push_error("Side light did not cross the hair")
		failed = true
	if cheeks.night.x>=cheeks.day.x or night_neck>maxf(cheeks.night.x,cheeks.night.y)+5.:
		push_error("Check night skin and under-chin fill")
		failed = true


# --tag=wizard_faces 固定眼神和鏡位，逐套確認兩側眼尾、鼻唇線與帽口。
func _faces() -> void:
	_portrait_camera(18.)
	var mage := driver.wizard
	for look in mage.LOOKS.size():
		mage.change_costume(look)
		for angle in [0,-30,30,-45,45,-55,55,-60,60,-75,75,-90,90]:
			_face(angle)
			mage.pose(.37,.6,0.,0.,0.)
			mage.wand.hide()
			rig.global_position = mage.j.head.to_global(Vector3(0,.190,.060))
			player.staff_light.global_position = mage.wand.tip()
			await _shot("face_%d_%d"%[look,angle],8 if angle==0 else 3)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test_output"))
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	driver = Driver.new(game)
	root.add_child(driver)
	player = game.player
	rig = game.rig
	player.accept_keyboard = false
	if OS.get_cmdline_user_args().has("--tag=wizard_film"):
		await _film()
		driver.queue_free()
		game.queue_free()
		for i in 4: await process_frame
		quit(int(failed))
		return
	game._place_player(Vector2(22.2,-1.8))
	var lighting := OS.get_cmdline_user_args().has("--tag=wizard_light")
	if not lighting: await _shot("game",64)
	game.spell_runtime.set_physics_process(false)
	player.set_physics_process(false)
	if not lighting:
		driver.show_model(false)
		await _shot("pixel")
		driver.show_model(true)
	game.hud.hide()
	game._place_player(Vector2(22.8,-1.75))
	_face(0.)
	driver.change_view(1)
	if lighting or OS.get_cmdline_user_args().has("--tag=wizard_faces"):
		if lighting: await _lighting()
		else: await _faces()
		driver.queue_free()
		game.queue_free()
		for i in 4: await process_frame
		quit(int(failed))
		return
	driver._time = .05
	await _shot("full",20)
	_face(-42.)
	await _shot("angle")
	_face(154.)
	await _shot("back")
	_face(0.)
	driver.change_view(2)
	# 近拍重播同一幀，切換下顎時排除呼吸、眨眼和帽尖擺動的影響。
	driver.set_process(false)
	driver.wizard.pose(.26,0.,0.,0.,0.)
	driver.wizard.wand.hide()
	rig.look_offset = Vector3.UP*1.29
	rig.global_position = player.global_position+rig.look_offset
	driver._time = .21
	await _shot("front")
	_face(-55.)
	await _shot("three")
	_face(-90.)
	await _shot("profile")
	_face(-73.)
	await _shot("jaw")
	_face(-90.)
	driver.wizard.set_face_shape(Face.ROUND)
	await _shot("round")
	driver.wizard.set_face_shape(Face.SHARP)
	await _shot("sharp")
	driver.wizard.set_face_shape(Face.STANDARD)
	_face(90.)
	await _shot("other")
	driver.set_process(true)
	driver.change_view(1)
	_face(25.)
	game.time_of_day.set_time("night",true)
	await _shot("night",15)
	game.time_of_day.set_time("day",true)
	player.set_physics_process(true)
	player.move_input = Vector2(.74,.87).normalized()
	await _shot("walk",19)
	player.move_input = Vector2.ZERO
	player.queue.add(Elements.Type.FIRE)
	player.cast_queue(Vector3(.83,0,.55).rotated(Vector3.UP,rig.yaw()))
	await _shot("cast",14)
	for i in 36: await process_frame
	player.move_input = Vector2.RIGHT
	driver._roll = .001
	for i in 9: await _shot("roll_%s"%i,5)
	quit(int(failed))


# 錄影前半只轉動角色，讓下顎在相同方向的日光下轉到正側。後半交回遊戲更新遭遇。
func _film() -> void:
	game._place_player(Vector2(22.8,-1.75))
	game.spell_runtime.set_physics_process(false)
	game.hud.hide()
	driver.change_view(2)
	_face(0.)
	const frame_rate := 30 # --fixed-fps 30 --write-movie ...avi，另給 --tag=wizard_film
	var casts := [0]
	player.spell_cast.connect(func(_s,_o,_d): casts[0]+=1)
	for frame in range(-12,frame_rate*12):
		var t := maxf(0.,float(frame)/frame_rate)
		if t<4.6:
			var angle := -90.*smoothstep(.55,2.40,t)+105.*smoothstep(3.02,4.54,t)
			_face(angle)
		if frame==roundi(4.6*frame_rate):
			driver.change_view(1)
			game.spell_runtime.set_physics_process(true)
		if frame==roundi(5.5*frame_rate):
			player.move_input = Vector2(.92,.38)
		if frame==roundi(5.91*frame_rate):
			player.move_input = Vector2.ZERO
			_face(67.)
			player.queue.add(Elements.Type.FIRE)
		if frame==roundi(6.38*frame_rate):
			player.cast_queue(player.aim_dir)
		if frame==roundi(7.20*frame_rate):
			player.move_input = Vector2(-.54,-.27)
		if frame==roundi(7.43*frame_rate):
			driver._roll = .001
		if frame==roundi(8.2*frame_rate):
			player.move_input = Vector2.ZERO
			_face(-18.)
		if frame==roundi(8.98*frame_rate):
			driver.change_view(0)
			game.hud.show()
		if frame==roundi(9.4*frame_rate):
			player.move_input = Vector2(.93,.31)
		if frame==roundi(9.68*frame_rate):
			player.move_input = Vector2.ZERO
			if not game.spell_runtime.enemies.is_empty():
				var enemy: Node3D = game.spell_runtime.enemies.front()
				player.aim_dir = player.global_position.direction_to(enemy.global_position)
			player.queue.add(Elements.Type.FIRE)
		if frame==roundi(10.4*frame_rate):
			player.cast_queue(player.aim_dir)
		await process_frame
	failed = casts[0]!=2
	print("Forest spells released: ",casts[0])
