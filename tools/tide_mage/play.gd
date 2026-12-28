extends SceneTree
## godot --path . --script res://tools/tide_mage/play.gd
## 只載入森林和獨立角色，沒有正式角色、戰鬥、主選單或存讀檔。
## WASD／方向鍵走，空白鍵向前或左鍵朝游標施法，Shift 翻滾。
## B 墨藍短髮造型，F 臉部特寫，C 試裝，1–8 切換髮型、髮色、表情、軍帽、服裝、圍巾、靴子、法杖，9 切換臉型。
## T 切時段，Tab／輕按右鍵切景，右鍵拖曳環視，滾輪縮放，R 歸位，Esc 離開。

const Ambience := preload("res://src/world/route_ambience.gd")


func _init() -> void:
	_start.call_deferred()


func _start() -> void:
	if DisplayServer.get_name() != "headless":
		root.msaa_3d = Viewport.MSAA_4X
	var world := GameWorld.new(Scenes.make("forest", "summer"))
	root.add_child(world)
	MeshBatcher.batch(world, 64.0, true)
	var sky := TimeOfDay.new()
	root.add_child(sky)
	sky.apply_scene(world.def)
	sky.set_time("day", true)
	var actor := Pilot.new()
	actor.forest = world.def
	actor.sky = sky
	root.add_child(actor)
	if OS.get_cmdline_user_args().has("--test"):
		await _test(actor)
		return
	actor.fitting(true)
	actor._update_label()


class Pilot extends CharacterBody3D:
	const Hero := preload("res://tools/tide_mage/hero.gd")
	const Fitting := preload("res://tools/tide_mage/wardrobe.gd")
	const Staff := preload("res://tools/tide_mage/astrolabe.gd")
	const START := Vector3(4.0, 0.0, -0.5)
	const WALK_SPEED := 1.85
	const CYCLE_METERS := 1.42
	const ROLL_SECONDS := 0.64
	const CAST_SECONDS := 1.42
	const CLOSE := 5.1
	const NORMAL := 30.0
	const FACE_DISTANCE := 1.32
	const STEPS := [preload("res://assets/audio/footstep01.ogg"), preload("res://assets/audio/footstep04.ogg")]
	const CLOTH := preload("res://assets/audio/cloth2.ogg")
	const CHIME := preload("res://assets/audio/mage/pick_arcane.ogg")
	const STAR := preload("res://assets/audio/mage/cast_arcane.ogg")
	const BLOOM := preload("res://assets/audio/mage/hit_arcane.ogg")
	enum { FREE, CAST, ROLL }

	var hero := Hero.new()
	var forest: SceneDef
	var sky: TimeOfDay
	var rig := CameraRig.new()
	var ambience: Ambience
	var clock := 0.0
	var stride := 0.0
	var motion := 0.0
	var action := FREE
	var progress := 0.0
	var direction := Vector3.BACK
	var distance := CLOSE
	var yaw := 22.0
	var pitch := 15.0
	var drag := 0.0
	var menu := Fitting.new()
	var frame_shift := 0.0
	var portrait := false:
		set(active):
			if portrait == active: return
			portrait = active
			menu.close_up = active
			menu.queue_redraw()
	var face_pitch := 4.0
	var face_distance := FACE_DISTANCE
	var face_mix := 0.0

	func _ready() -> void:
		var collision := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.35
		capsule.height = 1.3
		collision.shape = capsule
		collision.position.y = capsule.height * 0.5
		add_child(collision)
		hero.scale = Vector3.ONE*Hero.SIZE
		add_child(hero)
		if DisplayServer.get_name() != "headless":
			ambience = Ambience.new()
			add_child(ambience)
		menu.model = hero
		menu.visible = false
		add_child(menu)
		menu.selected.connect(_select)
		rig.target = self
		rig.top_level = true
		add_child(rig)
		rig.camera.cull_mask &= ~TimeOfDay.REFLECTION_SUN_LAYER
		_reset()

	func fitting(on: bool) -> void:
		menu.visible = on
		if on:
			drag = 0.
			yaw = rad_to_deg(hero.rotation.y)
			menu.queue_redraw()


	func _update_label() -> void:
		get_window().title = "星潮小法師   C 試裝   B 墨藍短髮   F 臉部特寫   9 臉型（%s）   1–8 換裝   WASD 移動   空白鍵／左鍵 施法   Shift 翻滾   T 日夜   Tab 遠近   滾輪縮放   右鍵環視   R 歸位" % hero.face_name()


	func _toggle_face() -> void:
		if action != FREE: return
		portrait = not portrait
		if portrait:
			face_pitch = 4.0
			face_distance = FACE_DISTANCE
			yaw += wrapf(rad_to_deg(hero.rotation.y)-yaw,-180.,180.)


	func _select(item: int, step: int) -> void:
		match item:
			Fitting.Action.ZOOM:
				_toggle_face()
				return
			Fitting.Action.DEPART, Fitting.Action.CLOSE:
				if item == Fitting.Action.DEPART: portrait = false
				fitting(false)
				return
			Fitting.Action.SHAPE:
				hero.set_face_shape(posmod(hero.face_shape+step,Hero.Face.FORMS.size()))
				_update_label()
			Fitting.Action.BASE, Fitting.Action.DEFAULT:
				hero.dress(hero.DEFAULT if item==Fitting.Action.DEFAULT else hero.BASE)
			_:
				hero.cycle(Fitting.ORDER[item],step)
		_sound(CLOTH,-19.,1.23)
		menu.queue_redraw()


	func _reset() -> void:
		position = START
		velocity = Vector3.ZERO
		progress = 0.0
		action = FREE
		motion = 0.0
		stride = 0.0
		yaw = 22.0
		pitch = 15.0
		distance = CLOSE
		portrait = false
		_update_camera(1.0)
		rig.position = position + rig.look_offset
		rig._update_offsets()
		hero.rotation.y = rig.yaw()
		direction = hero.basis.z
		hero.pose(clock, stride, motion, 0.0, 0.0)

	func _update_camera(weight: float) -> void:
		# 近景蓄力時給星彈留出飛行空間，綻放後回到原本的觀察距離。
		var lead := 0.0
		if action == CAST:
			lead = smoothstep(0.12, Staff.RELEASE, progress) * (1.0 - smoothstep(0.91, 1.0, progress))
		var pull_back := maxf(distance, 11.2)
		frame_shift = lerpf(frame_shift,1.0 if menu.visible else 0.0,weight)
		face_mix = lerpf(face_mix,1. if portrait else 0.,weight)
		var stage := lerpf(distance,4.15,frame_shift)
		stage = lerpf(stage,face_distance*hero.scale.x,face_mix)
		rig.distance = lerpf(rig.distance, lerpf(stage, pull_back, lead), weight)
		rig.yaw_deg = lerpf(rig.yaw_deg, yaw, weight)
		rig.pitch_deg = lerpf(rig.pitch_deg, lerpf(lerpf(pitch,7.0,frame_shift),face_pitch,face_mix), weight)
		var zoom := smoothstep(CLOSE, NORMAL, rig.distance)
		rig.look_offset = Vector3(0, .72, 0).lerp(Vector3(0, 1, -2.2), zoom)
		rig.look_offset += Vector3(0,.026,0)*frame_shift
		# 各髮型與服裝共用眼線附近的追蹤點，尺寸改變後仍以臉為中心。
		var head: Node3D = hero.j.head
		rig.look_offset = rig.look_offset.lerp(head.to_global(Vector3(0,.210,.051))-global_position,face_mix)
		rig.look_offset += Vector3.RIGHT.rotated(Vector3.UP,rig.yaw()) * (.104*rig.distance*frame_shift)
		rig.look_offset += direction * (Staff.RANGE * 0.4 * lead * (1.0 - zoom))
		rig.camera.near = lerpf(1.,.24,face_mix)
		rig.focus_near = minf(.50*rig.distance,lerpf(lerpf(1.1, 3.5, zoom),.31,face_mix))
		rig.focus_far = lerpf(lerpf(1.3, 4.5, zoom),.38,face_mix)
		rig.follow_speed = lerpf(lerpf(13.0, 5.0, zoom),28.,face_mix)

	func _toggle_view() -> void:
		portrait = false
		distance = CLOSE if distance > 16.0 else NORMAL
		pitch = 15.0 if distance == CLOSE else 33.0
		yaw += wrapf(22.0 - yaw, -180.0, 180.0)

	func _zoom(factor: float) -> void:
		if portrait:
			face_distance = clampf(face_distance*factor,.95,2.6)
			return
		var z := smoothstep(CLOSE, NORMAL, distance)
		distance = clampf(distance * factor, 4.0, NORMAL)
		pitch = clampf(pitch + 18.0 * (smoothstep(CLOSE, NORMAL, distance) - z), 5.0, 65.0)

	func _move_direction() -> Vector3:
		var x := int(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) \
			- int(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		var z := int(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) \
			- int(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
		return Vector3(x, 0, z).normalized().rotated(Vector3.UP, rig.yaw())

	func _input(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.physical_keycode>=KEY_1 and event.physical_keycode<=KEY_9:
				_select(event.physical_keycode-KEY_1,1)
				return
			if menu.visible and event.physical_keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_TAB,KEY_SHIFT,KEY_SPACE]:
				fitting(false)
			match event.physical_keycode:
				KEY_C: fitting(not menu.visible)
				KEY_B:
					hero.dress(hero.INK_BOB)
					menu.queue_redraw()
				KEY_F: _toggle_face()
				KEY_ESCAPE:
					if portrait: portrait = false
					elif menu.visible: fitting(false)
					else: get_tree().quit()
				KEY_R: _reset()
				KEY_T: sky.next_time()
				KEY_TAB: _toggle_view()
				KEY_SHIFT: _begin(ROLL, _move_direction())
				KEY_SPACE: _begin(CAST, _move_direction())
		elif event is InputEventMouse and menu.visible and menu.get_global_rect().has_point(event.position):
			return
		elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			drag += event.relative.length()
			yaw -= event.relative.x * 0.25
			if portrait: face_pitch = clampf(face_pitch + event.relative.y*.18,-12.,40.)
			else: pitch = clampf(pitch + event.relative.y * 0.18, 5.0, 65.0)
		elif event is InputEventMouseButton:
			if menu.visible and event.button_index==MOUSE_BUTTON_LEFT:
				return
			if event.button_index == MOUSE_BUTTON_RIGHT:
				if event.pressed:
					drag = 0.0
				elif drag < 5.0 and not menu.visible:
					_toggle_view()
			elif event.pressed:
				match event.button_index:
					MOUSE_BUTTON_WHEEL_UP: _zoom(1.0 / 1.16)
					MOUSE_BUTTON_WHEEL_DOWN: _zoom(1.16)
					MOUSE_BUTTON_LEFT:
						var camera := rig.camera
						var ray := camera.project_ray_normal(event.position)
						var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(camera.project_ray_origin(event.position), ray)
						var aim: Vector3 = hit - position if hit != null else ray
						aim.y = 0.0
						_begin(CAST, aim.normalized())

	func _begin(next: int, aim: Vector3) -> void:
		if action != FREE:
			return
		portrait = false
		action = next
		progress = 0.0
		if not aim.is_zero_approx():
			direction = aim
		if action == ROLL:
			_sound(CLOTH, -13.0)
		else:
			_sound(CHIME, -14.0, 1.12)

	func _sound(clip: AudioStream, db: float, pitch_scale := 1.0) -> void:
		if not ambience:
			return
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voice.stream = clip
		voice.volume_db = db
		voice.pitch_scale = pitch_scale
		voice.finished.connect(voice.queue_free)
		voice.play()

	func _physics_process(delta: float) -> void:
		clock += delta
		var previous := progress
		var from := position
		if action == ROLL:
			progress = minf(1.0, progress + delta / ROLL_SECONDS)
			var step := 2.5 * (smoothstep(0.10, 0.84, progress) - smoothstep(0.10, 0.84, previous))
			if step > 0.0:
				move_and_collide(direction * step)
			if previous < 0.84 and progress >= 0.84:
				_sound(STEPS[1], -14.0, 0.92)
		elif action == CAST:
			progress = minf(1.0, progress + delta / CAST_SECONDS)
			if previous < Staff.RELEASE and progress >= Staff.RELEASE:
				_sound(STAR, -10.0, 1.12)
			if previous < Staff.IMPACT and progress >= Staff.IMPACT:
				_sound(BLOOM, -15.0, 1.06)
		else:
			var move := _move_direction()
			if not move.is_zero_approx():
				portrait = false
				direction = move
			velocity = move * WALK_SPEED
			move_and_slide()
		var distance_moved := from.distance_to(position) if action == FREE else 0.0
		var foot := floori(stride / PI)
		stride += TAU * distance_moved / (CYCLE_METERS*hero.scale.x)
		if floori(stride / PI) != foot:
			_sound(STEPS[foot % 2], -19.0, 1.07)
		motion = move_toward(motion, minf(distance_moved / (delta * WALK_SPEED), 1.0), delta * 9.0)
		hero.rotation.y = lerp_angle(hero.rotation.y, atan2(direction.x, direction.z), 1.0 - exp(-delta * (38.0 if action == ROLL else 18.0)))
		# 木橋的可見橋板高於全區共用的物理平面。
		var on_bridge := forest.on_bridge(Vector2(position.x, position.z))
		hero.position.y = move_toward(hero.position.y, 0.09 if on_bridge else 0.0, delta * 0.9)
		hero.pose(clock, stride, motion, progress if action == CAST else 0.0, progress if action == ROLL else 0.0)
		if portrait: hero.wand.hide()
		if progress >= 1.0:
			action = FREE
			progress = 0.0

	func _process(delta: float) -> void:
		_update_camera(1.0 - exp(-delta * 13.0))
		if ambience:
			ambience.update_mix(forest, position, delta, sky)


## --headless --fixed-fps 60 --script res://tools/tide_mage/play.gd -- --test
func _test(actor: Pilot) -> void:
	await physics_frame
	_key(KEY_D, true)
	for i in 15:
		await physics_frame
	_key(KEY_D, false)
	var walked := actor.position.distance_to(Pilot.START)
	actor.position = Vector3(-3.5, 0.0, 0.0)
	actor.direction = Vector3.RIGHT
	_key(KEY_SHIFT, true)
	_key(KEY_SHIFT, false)
	for i in 41:
		await physics_frame
	var along := actor.position
	actor._begin(Pilot.ROLL, Vector3.BACK)
	for i in 41:
		await physics_frame
	var across := actor.position
	_key(KEY_SPACE, true)
	_key(KEY_SPACE, false)
	_key(KEY_TAB, true)
	_key(KEY_TAB, false)
	var cast := actor.action == Pilot.CAST
	for i in 90:
		await physics_frame
	var ok := walked > .40 and walked < .54 and cast \
		and along.is_equal_approx(Vector3(-1.0, 0.0, 0.0)) and across.z > 0.5 and across.z < 1.0 \
		and actor.position.is_equal_approx(across) and actor.action == Pilot.FREE and actor.rig.distance > 29.9
	print("Walk ", walked, ", bridge roll ", along, ", railing ", across, ", cast ", cast, ", zoom ", actor.rig.distance)
	actor._reset()
	await process_frame
	var camera := actor.rig.camera
	var target := actor.position + camera.global_basis.x * 2.0
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = camera.unproject_position(target)
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		root.push_input(click, true)
	ok = ok and actor.action == Pilot.CAST and actor.direction.dot(camera.global_basis.x) > 0.99
	for i in 69:
		await physics_frame
	ok = ok and actor.rig.distance > 11.0
	for i in 45:
		await physics_frame
	ok = ok and actor.rig.distance < Pilot.CLOSE + 0.1
	print("Keyboard, collisions, click aim and camera: ", "PASS" if ok else "FAIL")
	actor._reset()
	_key(KEY_C,true)
	_key(KEY_C,false)
	for i in 55: await process_frame
	ok = ok and actor.menu.visible and actor.action == Pilot.FREE
	if DisplayServer.get_name() != "headless":
		await _snapshot("body_wardrobe")
	_press(actor.menu,Vector2(340,54))
	for i in 51: await process_frame
	ok = ok and actor.hero.face_shape==2
	for expected_shape in [0,1,2]:
		_key(KEY_9,true)
		_key(KEY_9,false)
		ok = ok and actor.hero.face_shape==expected_shape and actor.hero.style==actor.hero.DEFAULT
	# 左右箭頭、鍵盤共用同一個選項。選斜收後換裝，確認套裝不會重設臉型。
	var face_y := actor.menu._row(actor.menu.ROWS.find(Pilot.Fitting.Action.SHAPE))+20.
	_press(actor.menu,Vector2(184,face_y))
	ok = ok and actor.hero.face_shape==1
	_press(actor.menu,Vector2(431,face_y))
	ok = ok and actor.hero.face_shape==2
	_press(actor.menu,Vector2(184,face_y))
	ok = ok and actor.hero.face_shape==1 and actor.portrait and actor.action==Pilot.FREE
	print("Face shape keyboard, arrows and close-up: ", "PASS" if ok else "FAIL")
	_key(KEY_B,true)
	_key(KEY_B,false)
	await physics_frame
	ok = ok and actor.hero.style == actor.hero.INK_BOB and actor.hero.face_shape==1 and actor.portrait and actor.action == Pilot.FREE
	var head: Node3D = actor.hero.j.head
	# 無視窗時投影為正方形。以鏡頭內的實際位置和深度檢查，不假設螢幕長寬比。
	var target_face := camera.to_local(head.to_global(Vector3(0,.210,.23)))
	ok = ok and actor.portrait and actor.menu.close_up and actor.rig.distance < 1.15 and not actor.hero.wand.visible
	ok = ok and absf(target_face.x+.104*actor.rig.distance)<.012 and absf(target_face.y)<.02 and target_face.z < -.85
	if DisplayServer.get_name() != "headless": await _snapshot("silk_zoom")
	_press(actor.menu,Vector2(335,125))
	await physics_frame
	ok = ok and actor.hero.style == actor.hero.DEFAULT and actor.hero.face_shape==1 and actor.portrait
	var orbit := InputEventMouseMotion.new()
	orbit.position = Vector2(12,18)
	orbit.button_mask = MOUSE_BUTTON_MASK_RIGHT
	orbit.relative = Vector2(-208,28)
	root.push_input(orbit,true)
	for i in 40: await process_frame
	var anchor := camera.to_local(head.to_global(Vector3(0,.210,.051)))
	ok = ok and absf(actor.rig.yaw_deg-74.)<.1 and absf(anchor.x+.104*actor.rig.distance)<.02
	ok = ok and absf(anchor.y)<.017 and absf(anchor.z+actor.rig.distance)<.02
	actor.yaw = 22.
	_key(KEY_F,true)
	_key(KEY_F,false)
	for i in 45: await process_frame
	ok = ok and not actor.portrait and not actor.menu.close_up and actor.rig.distance > 4.0 and actor.hero.wand.visible
	print("Face tracking in fitting room ",target_face," ", "PASS" if ok else "FAIL")
	var initial: Array = actor.hero.style.duplicate()
	for idx in 8:
		_key(KEY_1+idx,true)
		_key(KEY_1+idx,false)
		var slot: int = actor.menu.ORDER[idx]
		ok = ok and actor.hero.style[slot]!=initial[slot] and actor.action==Pilot.FREE
		initial[slot] = actor.hero.style[slot]
		ok = ok and actor.hero.style==initial and actor.hero.face_shape==1
	# 測試選單內的實際滑鼠點擊，不讓同一個左鍵又對地面放法術。
	_press(actor.menu,Vector2(124,124))
	await process_frame
	ok = ok and actor.hero.style == actor.hero.BASE and actor.hero.face_shape==1 and actor.action == Pilot.FREE
	_press(actor.menu,Vector2(434,210))
	await process_frame
	ok = ok and actor.hero.style[0] == 1 and actor.action == Pilot.FREE
	for i in 6: await process_frame
	if DisplayServer.get_name() != "headless":
		await _snapshot("body_fitting")
	_press(actor.menu,Vector2(335,125))
	_press(actor.menu,Vector2(230,806))
	await process_frame
	ok = ok and not actor.menu.visible and actor.hero.style == actor.hero.DEFAULT and actor.action == Pilot.FREE
	_key(KEY_F,true)
	_key(KEY_F,false)
	ok = ok and actor.portrait and actor.hero.face_shape==1
	_key(KEY_9,true)
	_key(KEY_9,false)
	ok = ok and actor.hero.face_shape==2 and actor.portrait and not actor.menu.visible
	_key(KEY_SHIFT,true)
	_key(KEY_SHIFT,false)
	ok = ok and actor.action == Pilot.ROLL and not actor.portrait
	for i in 43: await physics_frame
	ok = ok and actor.action == Pilot.FREE and actor.hero.style == actor.hero.DEFAULT and actor.hero.face_shape==2
	print("Eight wardrobe slots, face retention, preset clicks, no stray casts and roll: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)


func _snapshot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test_output"))
	var error := root.get_texture().get_image().save_png("res://test_output/astral_"+tag+".png")
	if error != OK: push_error("Could not capture "+tag)


func _press(panel: Control, local: Vector2) -> void:
	for pressed in [true,false]:
		var click := InputEventMouseButton.new()
		click.position = panel.global_position+local
		click.global_position = click.position
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		root.push_input(click,true)


func _key(code: Key, pressed: bool) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.keycode = code
	key.pressed = pressed
	Input.parse_input_event(key)
	Input.flush_buffered_events()
