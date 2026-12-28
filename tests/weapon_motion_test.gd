extends SceneTree
## godot --headless --path . --script res://tests/weapon_motion_test.gd
## 森林 3D 模式。量手腕與手掌的連接、武器慣性，以及模型離手前後的位置和朝向。
const Wizard := preload("res://tools/tide_mage/wizard.gd")
const Prop := preload("res://tools/tide_mage/wizard_prop.gd")
const Item := FieldKit.Item
var passed := 0
var failed := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL ",label)


func _weapons(mage: Wizard, player: Player, hz: int) -> void:
	var dt := 1.0 / hz
	var peaks := []
	for shadow: bool in [false,true]:
		mage.change_costume(Wizard.Look.MOON if shadow else Wizard.Look.VIOLET)
		player.set_physical_enabled(shadow)
		mage.hands.reset()
		var peak := 0.0
		var error := 0.0
		for i in hz:
			player.velocity = Vector3.BACK * Player.SPEED if i < hz / 5 else Vector3.ZERO
			var phase := smoothstep(0.4,0.95,i * dt)
			mage.hands.advance(player,0.,0.,dt,phase)
			mage.pose(i * dt,i * dt * TAU,float(i < hz / 5),phase,0.)
			var wrist: Vector3 = mage.j.fore_r.to_global(Vector3.DOWN * mage.PALM * mage.reach)
			error = maxf(error,wrist.distance_to(mage.j.hand_r.to_global(Vector3.UP * .055)))
			error = maxf(error,mage.wand.global_position.distance_to(mage.j.hand_r.global_position))
			peak = maxf(peak,mage.hands.lag.length())
		_check(error < .0001,"握點與前臂保持相連")
		_check(peak > .05 and peak <= .136 and mage.hands.lag.length() < .0001,"武器有慣性且能穩定收回")
		peaks.append(peak)
	_check(peaks[0] > peaks[1],"同樣加速時長杖晚於短刀收穩")


func _items(mage: Wizard, player: Player) -> void:
	for id in FieldKit.NAMES.size():
		var prop: Prop = Prop.make(id)
		mage.add_child(prop)
		mage.grip_item(id)
		player.kit.selected = id
		for i in 16:
			mage.hands.advance(player,.51,0.,1./60.,0.)
			mage.pose(i/60.,0.,0.,0.,0.)
			prop.carry(mage.palm,.51,mage.hands.lag.x)
		var held := prop.global_transform
		var mesh := prop.get_child(0).get_child(0) as MeshInstance3D
		_check(mesh.layers==2 and mesh.mesh.get_surface_count()==1 and held.origin.distance_to(mage.palm.global_position)<.0001,"掌心立體模型")
		mage.remove_child(prop)
		root.add_child(prop)
		prop.global_position = mage.palm.global_position
		prop.fly(Vector3.RIGHT,0.,0.)
		_check(held.is_equal_approx(prop.global_transform),"離手首幀沒有位移、旋轉、縮放跳變")
		prop.fly(Vector3.RIGHT,.24,1.)
		_check(is_equal_approx(prop.global_basis.determinant(),1.),"投出後大小不變")
		if id >= Item.POISON:
			_check(prop.global_basis.z.dot(Vector3.RIGHT)>.999,"鏢尖沿著飛行方向")
		if id == Item.MOUSE:
			prop.settle(.7)
			_check(absf(float(prop.get_meta("clearance"))+(mesh.transform*mesh.get_aabb()).position.y)<.001,"發條鼠的腳接地")
		prop.free()
		player.kit.cancel()


func _run() -> void:
	var player := Player.new()
	var mage := Wizard.new()
	mage.scale = Vector3.ONE * .90
	root.add_child(mage)
	player.motion_3d = true
	for hz: int in [30,60,120]:
		_weapons(mage,player,hz)
	_items(mage,player)
	mage.free()
	player.free()
	print("3D weapon motion: %d passed, %d failed" % [passed,failed])
	quit(int(failed > 0))
