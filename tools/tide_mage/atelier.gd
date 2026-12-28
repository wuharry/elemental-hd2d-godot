extends SceneTree
## 人物比例研究用的獨立轉台。載入與試衣間相同的頭部曲面和臉部材質。
const Face := preload("res://tools/tide_mage/features.gd")
const Hair := preload("res://tools/tide_mage/study_hair.gd")
const Sun := preload("res://tools/tide_mage/sun_costume.gd")
const Moon := preload("res://tools/tide_mage/moon_costume.gd")
const HEIGHT := [2.14,1.04,.482]
# 臉部鏡頭跟著頸部接點抬高，以同一眼線高度檢查輪廓。
const NECK_RISE := .022
const CENTER := [1.01,1.505+NECK_RISE*.5,1.774+NECK_RISE]
var backdrop := ShaderMaterial.new()
var camera := Camera3D.new()
var spin := Node3D.new()
var person := 1
var mode := 1
var drag := false
var prefix := "atelier"
var yaw := 0.
var pitch := 0.
var zoom := 1.
var capture := false
var portrait: ShaderMaterial
var clock := 0.


class Controls extends Node:
	var dispatch: Callable

	func _input(event:InputEvent) -> void:
		dispatch.call(event)


func _init() -> void:
	_setup.call_deferred()


func _joint(parent:Node3D, key:String, xyz:Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = key
	parent.add_child(pivot)
	pivot.position = xyz
	return pivot


func _model(id:int) -> void:
	for child in spin.get_children():
		child.free()
	person = id
	var j := {}
	j.body = _joint(spin,"body",Vector3(0,1.045,0))
	j.chest = _joint(j.body,"chest",Vector3(0,.225,0))
	j.head = _joint(j.chest,"head",Vector3(0,.373+NECK_RISE,0))
	# 頸部上端略向前，留出喉部與下顎之間的距離。
	j.head.position.z = .005 if id==1 else .002
	j.head.scale = Vector3.ONE*.508
	for s in [-1,1]:
		var d := "_r" if s<0 else "_l"
		j["arm"+d] = _joint(j.chest,"arm"+d,Vector3(s*.185,.269,0))
		j["fore"+d] = _joint(j["arm"+d],"fore"+d,Vector3(0,-.301,0))
		j["hand"+d] = _joint(j["fore"+d],"hand"+d,Vector3(0,-.28,0))
		j["thigh"+d] = _joint(j.body,"thigh"+d,Vector3(.088*s,0,0))
		j["shin"+d] = _joint(j["thigh"+d],"shin"+d,Vector3(0,-.464,0))
		j["foot"+d] = _joint(j["shin"+d],"foot"+d,Vector3(0,-.464,0))
	portrait = Face.attach(j.head,person)
	portrait.set_shader_parameter("hair_tone",2)
	portrait.set_shader_parameter("glance",Vector2(-.045,0.) if id==1 else Vector2(.21,.02))
	j.head.rotation_degrees = Vector3(2.,5.,-1.) if id==1 else Vector3(-3.,4.,3.)
	if id==1:
		Sun.new().build(j)
	else:
		Moon.new().build(j)
	Hair.new().fit(j,id)
	_reset()


func _reset() -> void:
	yaw = 7. if person==1 else -33.
	pitch = 0.
	zoom = 1.
	_view()


func _view() -> void:
	spin.rotation_degrees.y = yaw
	camera.size = HEIGHT[mode]*zoom
	backdrop.set_shader_parameter("desert",person==1)
	backdrop.set_shader_parameter("framing",Vector2(camera.size,CENTER[mode]*cos(pitch)))
	var center := Vector3(0,CENTER[mode],.06 if mode==2 else 0.)
	camera.position = center + Vector3(0,4.*sin(pitch),4.*cos(pitch))
	camera.look_at(center)


func _setup() -> void:
	var args := OS.get_cmdline_user_args()
	capture = args.has("--snap") or args.has("--film") or args.has("--test")
	for arg in args:
		if arg.begins_with("--prefix="): prefix = arg.trim_prefix("--prefix=").validate_filename()
	root.title = "1  坎蒂絲     2  夜蘭       F  遠近       滑鼠拖曳  旋轉       滾輪  縮放       R  復位"
	root.msaa_3d = Viewport.MSAA_4X
	var controls := Controls.new()
	controls.dispatch = _input_event
	root.add_child(controls)
	root.add_child(spin)
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("c1c9d7")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff4f3")
	env.ambient_light_energy = .46
	camera.environment = env
	var screen := MeshInstance3D.new()
	screen.mesh = QuadMesh.new()
	screen.mesh.size = Vector2(2,2)
	backdrop.shader = preload("res://tools/tide_mage/backdrop.gdshader")
	screen.material_override = backdrop
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.position.z = -6.
	screen.extra_cull_margin = 8.
	camera.add_child(screen)
	var key := DirectionalLight3D.new()
	root.add_child(key)
	key.rotation_degrees = Vector3(-33,-29,0)
	key.light_color = Color("fff5ee")
	key.light_energy = 1.18
	_model(2 if args.has("--two") else 1)
	if args.has("--film"):
		await _film()
		quit()
	elif args.has("--test"):
		await _check()
	elif capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test_output"))
		for i in 8: await process_frame
		var front := -5. if person==1 else -4.
		var views := [
			["face",2,yaw],["bust",1,yaw],["body",0,yaw],
			["front",2,front],["profile",2,front-89.],["back",0,158.],["side",0,-76.]
		]
		if args.has("--eyes"):
			views.append_array([
				["jaw",2,front-62.],["opposite",2,front+78.],
				["midblink",2,yaw,.5],["closed",2,yaw,1.]
			])
		if args.has("--turns"):
			for angle in [45,75,90,103]:
				views.append(["left%d"%angle,2,front-angle])
				views.append(["right%d"%angle,2,front+angle])
		for view in views:
			mode = view[1]
			yaw = view[2]
			portrait.set_shader_parameter("blink",view[3] if view.size()>3 else 0.)
			_view()
			for i in 3: await process_frame
			await RenderingServer.frame_post_draw
			var file := "res://test_output/%s_%s.png"%[prefix,view[0]]
			if root.get_texture().get_image().save_png(file)!=OK:
				quit(1)
				return
			print(file)
		quit()


func _blink(t:float) -> void:
	var phase := fposmod(t+1.65,4.131)
	portrait.set_shader_parameter("blink",smoothstep(3.93,4.01,phase)*(1.-smoothstep(4.01,4.13,phase)))


func _process(delta:float) -> bool:
	if not capture and portrait:
		clock += delta
		_blink(clock)
	return Input.is_action_just_pressed("ui_cancel")


# 保持人物的關節姿勢，只有鏡頭、眨眼和轉台在動。
func _film() -> void:
	var first := yaw
	var side := -93. if person==2 else -94.
	for i in 750:
		var t := i/60.-.4
		var far := smoothstep(4.55,6.25,t)
		var arc := smoothstep(.62,2.81,t)-smoothstep(3.22,5.04,t)
		yaw = lerpf(first,side,arc)+360.*smoothstep(6.58,11.22,t)
		spin.rotation_degrees.y = yaw
		camera.size = lerpf(.48,2.14,far)
		camera.position = Vector3(0,lerpf(CENTER[2],CENTER[0],far),4.)
		backdrop.set_shader_parameter("framing",Vector2(camera.size,camera.position.y))
		_blink(t)
		await process_frame


func _check() -> void:
	capture = false
	for i in 5: await process_frame
	var initial := mode
	for key in [KEY_2,KEY_F,KEY_R,KEY_1]:
		for pressed in [true,false]:
			var e := InputEventKey.new()
			e.keycode = key
			e.pressed = pressed
			root.push_input(e)
			await process_frame
		if key==KEY_2 and person!=2:
			push_error("第二個人物切換失敗")
			quit(1)
			return
	var ok := person==1 and mode==(initial+1)%3 and is_equal_approx(yaw,7.) and spin.get_child_count()==1
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = true
	root.push_input(button)
	var move := InputEventMouseMotion.new()
	move.relative = Vector2(43,-26)
	root.push_input(move)
	var scroll := InputEventMouseButton.new()
	scroll.button_index = MOUSE_BUTTON_WHEEL_UP
	scroll.pressed = true
	root.push_input(scroll)
	ok = ok and yaw>7. and pitch<0. and zoom<1.
	print("Turntable and framing: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)


func _input_event(event:InputEvent) -> void:
	if capture: return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: _model(1)
			KEY_2: _model(2)
			KEY_R: _reset()
			KEY_F:
				mode = (mode+1)%3
				zoom = 1.
	if event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: drag = event.pressed
		if event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP: zoom = maxf(.52,zoom*.91)
			if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(1.6,zoom/.91)
	if event is InputEventMouseMotion and drag:
		yaw += event.relative.x*.36
		pitch = clampf(pitch+event.relative.y*.005,-1.12,1.12)
	_view()
