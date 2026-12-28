extends SceneTree
## godot --path . --resolution 320x240 --script res://tools/tide_mage/wizard_contacts_test.gd
## 加 --headless 只驗腳底位置與淡出，不讀回畫面。
const Contacts := preload("res://tools/tide_mage/wizard_contacts.gd")
const Wizard := preload("res://tools/tide_mage/wizard.gd")
var _passed := 0
var _failed := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		_passed += 1
	else:
		push_error(label)
		_failed += 1


func _frame(viewport: SubViewport) -> Image:
	await process_frame
	RenderingServer.force_sync()
	RenderingServer.force_draw(false)
	return viewport.get_texture().get_image()


# 等色平面取樣，驗森林平地、架高的木橋和板縫下方。人物網格不參與亮度差。
func _render(viewport: SubViewport, contacts: Contacts) -> void:
	var camera := Camera3D.new()
	viewport.add_child(camera)
	camera.position = Vector3(0,.62,2.15)
	camera.look_at(Vector3.ZERO)
	var plane := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(10.,.02,10.)
	plane.mesh = box
	var gray := StandardMaterial3D.new()
	gray.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gray.albedo_color = Color(.67,.67,.67)
	plane.material_override = gray
	viewport.add_child(plane)
	camera.fov = 25.
	for y: float in [0.,.09,-.4]:
		plane.position.y = y-.01
		contacts.hide()
		await _frame(viewport)
		var off := await _frame(viewport)
		contacts.show()
		await _frame(viewport)
		var on := await _frame(viewport)
		var maximum := 0.
		var darkened := 0
		for row in on.get_height():
			for x in on.get_width():
				var dim := off.get_pixel(x,row).r-on.get_pixel(x,row).r
				maximum = maxf(maximum,dim)
				if dim>.01: darkened += 1
		print("Floor y=%.2f, %d shaded pixels, largest red-channel change %.3f"%[y,darkened,maximum])
		if y>=0.:
			_check(darkened>100 and maximum>.02 and maximum<.15,"subtle contact on visible floor")
		else:
			_check(darkened==0,"no floating patch over gap")


func _run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(320,240)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var floor_plane := WorldBoundaryShape3D.new()
	shape.shape = floor_plane
	ground.add_child(shape)
	viewport.add_child(ground)
	var player := Player.new()
	player.motion_3d = true
	player.accept_keyboard = false
	viewport.add_child(player)
	var wizard := Wizard.new()
	wizard.scale = Vector3.ONE*Wizard.SIZE
	player.add_child(wizard)
	for part: GeometryInstance3D in player.find_children("*","GeometryInstance3D",true,false):
		part.layers = 0
	var contacts := Contacts.new()
	player.add_child(contacts)
	var patch: MeshInstance3D = contacts.get_node("Right")
	var other: MeshInstance3D = contacts.get_node("Left")
	for i in 4: await physics_frame
	contacts.advance(wizard,player,0.)
	_check(patch.visible and other.visible and contacts.get_child_count()==2,"two boots planted")
	_check(patch.layers==2 and patch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"character layer only")
	if DisplayServer.get_name()!="headless":
		await _render(viewport,contacts)
	else:
		print("NOT RUN: floor pixels (headless)")
	var boot: Node3D = wizard.j.foot_r
	var rest := boot.position
	var toe := boot.to_global(Contacts.TOE)
	boot.rotation.x += .38
	boot.global_position += toe-boot.to_global(Contacts.TOE)
	contacts.advance(wizard,player,0.)
	var weights: Vector3 = patch.material_override.get_shader_parameter("sole")
	_check(weights.x<.18 and weights.y>.95,"toe bears weight after heel rises")
	boot.position.y += .2
	contacts.advance(wizard,player,0.)
	_check(not patch.visible and other.visible,"raised foot fades independently")
	boot.position = rest
	wizard.pose(0.,0.,0.,0.,0.)
	contacts.advance(wizard,player,.4)
	_check(not patch.visible and not other.visible,"shoulder roll")
	player.gliding = true
	contacts.advance(wizard,player,0.)
	_check(not patch.visible and not other.visible,"glide")
	player.gliding = false
	var normal := Vector3(0,1,.62).normalized()
	floor_plane.plane = Plane(normal,0.)
	player.position.y = .13
	for i in 20: await physics_frame
	wizard.feet.follow_floor(normal,1.)
	wizard.pose(0.,0.,0.,0.,0.)
	contacts.advance(wizard,player,0.)
	weights = patch.material_override.get_shader_parameter("sole")
	for foot: Node3D in [boot,wizard.j.foot_l]:
		for point: Vector3 in [Contacts.HEEL,Contacts.TOE]:
			_check(absf(normal.dot(foot.to_global(point)-player.global_position))<.002,"boot rests on incline")
	_check(patch.visible and patch.global_basis.y.dot(normal)>.999 and weights.x<.8,"incline alignment and fade")
	_check(absf(normal.dot(patch.global_position-player.global_position))<.001,"contact on support plane")
	player.motion_3d = false
	contacts.advance(wizard,player,0.)
	_check(not patch.visible and not other.visible,"hidden in pixel mode")
	viewport.free()
	print("Boot contacts: %d passed, %d failed"%[_passed,_failed])
	quit(int(_failed>0))
