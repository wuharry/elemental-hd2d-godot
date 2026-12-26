extends SceneTree
## 對照實際遊戲內的兩種外觀。-- --dev --scene=forest --season=summer --time=day
const Driver := preload("res://tools/tide_mage/wizard_driver.gd")
var game: Node
var driver: Driver
var player: Player
var rig: CameraRig
var failed := false


func _init() -> void:
	_run.call_deferred()


func _shot(tag: String, frames := 5) -> void:
	for i in frames: await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img.save_png("res://test_output/wizard_"+tag+".png")!=OK:
		failed = true
	print("wizard_",tag)


func _face(degrees: float) -> void:
	var angle := rig.yaw()+deg_to_rad(degrees)
	if driver.mode==2:
		driver._turn = deg_to_rad(degrees)
	else:
		player.aim_dir = Vector3.BACK.rotated(Vector3.UP,angle)
	driver.wizard.rotation.y = angle


# --tag=wizard_faces 固定眼神和鏡位，逐套確認兩側眼尾、鼻唇線與帽口。
func _faces() -> void:
	var mage := driver.wizard
	driver.set_process(false)
	rig.set_process(false)
	rig.distance = 1.64
	rig.pitch_deg = 1.5
	rig.camera.near = .1
	rig._update_offsets()
	rig.camera.fov = 18.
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
	await _shot("game",64)
	game.spell_runtime.set_physics_process(false)
	player.set_physics_process(false)
	driver.show_model(false)
	await _shot("pixel")
	driver.show_model(true)
	game.hud.hide()
	game._place_player(Vector2(22.8,-1.75))
	_face(0.)
	driver.change_view(1)
	if OS.get_cmdline_user_args().has("--tag=wizard_faces"):
		await _faces()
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
	rig.look_offset = Vector3.UP*1.67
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
	driver.wizard.set_face_shape(2)
	await _shot("moon")
	driver.wizard.set_face_shape(1)
	await _shot("sun")
	driver.wizard.set_face_shape(3)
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
