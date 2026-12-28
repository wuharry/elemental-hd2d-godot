extends SceneTree
## 驗證兩種顯示在同一局切換時，投物的離手點、運動、落地和命中各自延續。

const Item := FieldKit.Item
const Prop := preload("res://tools/tide_mage/wizard_prop.gd")
var passed := 0
var failed := 0
var player := Player.new()
var runtime := SpellRuntime.new()
var gadgets: FieldGadgets


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label)


func _launch(item: int, aim: Vector3) -> Node3D:
	_check(player.begin_item(item, "throw"), "拿起" + FieldKit.NAMES[item])
	player.kit.aim = aim
	player.kit.landing = gadgets._landing()
	player.kit.release("throw")
	gadgets._throw()
	var flight := gadgets._throws.back() as Dictionary
	return flight.model if flight.motion_3d else flight.sprite


func _step_modes() -> void:
	_check(not player.motion_3d, "一般開局維持像素模式")
	for i in 6:
		player.position.x += 0.08
		gadgets._footsteps(1.0 / 60.0)
	_check(gadgets._foot == 1, "像素原有 0.45 m 第一腳")
	player.motion_3d = true
	for i in 20:
		player.position.x += 0.08
		gadgets._footsteps(1.0 / 60.0)
	_check(gadgets._foot == 1 and gadgets._until_step > 1.5, "3D 保留腳步警戒，不重播像素聲")
	player.motion_3d = false
	player.position.x += 0.08
	gadgets._footsteps(1.0 / 60.0)
	_check(gadgets._foot == 1, "切回像素不重放上一步")
	for i in 19:
		player.position.x += 0.08
		gadgets._footsteps(1.0 / 60.0)
	_check(gadgets._foot == 0, "下一腳恢復原音效輪替")


func _pixel_throw() -> void:
	var start := player.position + Vector3.UP * 0.95
	var end := Vector3(-4, 0.04, -2.5)
	var mouse := _launch(Item.MOUSE, Vector3.FORWARD) as Sprite3D
	_check(mouse != null and mouse.global_position.is_equal_approx(start) and player.throw_left == 0.0,
		"像素投物沿用原始起點，不觸發 3D 出手")
	_check(is_equal_approx(mouse.pixel_size, 1.0 / 32.0) and mouse.billboard == BaseMaterial3D.BILLBOARD_ENABLED,
		"像素投物沿用 19px 圖示和看板")
	player.motion_3d = true
	gadgets._tick_throw(0, 0.17)
	_check(mouse.global_position.distance_to(start.lerp(end, 0.5) + Vector3.UP * 1.175) < 0.001,
		"飛行中切 3D 不改原始拋物線")
	gadgets._tick_throw(0, 0.40)
	var lift := 0.25 + 0.05 * absf(sin(0.57 * 18.0))
	_check(mouse.global_position.distance_to(end + Vector3.UP * lift) < 0.001,
		"落地保留像素發條鼠原本起伏")
	gadgets._tick_throw(0, 2.5)


func _run() -> void:
	var def := SceneDef.new()
	def.id = "throw_fixture"
	def.world_size = 20
	def.play_half = Vector2(8, 8)
	def.grass_count = 0
	def.flower_count = 0
	def.backdrop["kind"] = "none"
	def.ambient = {}
	def.training_targets.assign([Vector2(0.80, 0.15), Vector2(0, 2.04)])
	var world := GameWorld.new(def)
	root.add_child(world)
	var lighting := TimeOfDay.new()
	root.add_child(lighting)
	lighting.apply_scene(def)
	player.set_physical_enabled(true)
	player.accept_keyboard = false
	root.add_child(player)
	player.set_physics_process(false)
	player.item_socket = Node3D.new()
	player.add_child(player.item_socket)
	player.item_socket.position = Vector3(0.78, 1.08, 0.08)
	world.add_child(runtime)
	runtime.setup(player, lighting, player.knowledge)
	gadgets = runtime.melee._gadgets
	gadgets.set_physics_process(false)
	Build.collider(world, Vector3(3, 2, 0.04), Vector3(0, 1, 2))
	Build.collider(world, Vector3(3, 0.2, 6), Vector3(-4, 1.5, 0))
	await physics_frame
	await physics_frame

	_step_modes()
	player.gadget_model = Prop.make
	player.position = Vector3(-4, 1.6, 2.5)
	_pixel_throw()
	var mouse := _launch(Item.MOUSE, Vector3.FORWARD)
	var hand := player.item_socket.global_position
	_check(mouse.global_position.is_equal_approx(hand) and player.throw_left > 0.0,
		"投出瞬間從掌心交給飛行模型")
	_check(not mouse is Sprite3D and not mouse.find_children("*", "MeshInstance3D", true, false).is_empty(),
		"立體道具由實體模型呈現")
	var contact := Vector3(-4, 1.6 + float(mouse.get_meta("clearance")), -2.5)
	player.motion_3d = false
	gadgets._tick_throw(0, 0.17)
	_check(mouse.global_position.distance_to(hand.lerp(contact, 0.5) + Vector3.UP * 1.05) < 0.001,
		"飛行中切回像素仍以實際出手與支撐面為準")
	gadgets._tick_throw(0, 0.1699)
	_check(mouse.global_position.distance_to(contact) < 0.003, "落地前無高度斷差")
	gadgets._tick_throw(0, 0.0701)
	_check(absf(mouse.global_position.y - contact.y - 0.06) < 0.001, "落地只微幅回彈")
	gadgets._tick_throw(0, 0.15)
	_check(mouse.global_position.distance_to(contact) < 0.001, "發條鼠腳底停在樓板")
	gadgets._tick_throw(0, 2.5)
	_check(gadgets._throws.is_empty(), "發條鼠到期回收")
	player.motion_3d = true
	_launch(Item.SMOKE, Vector3.ZERO)
	gadgets._tick_throw(0, 0.12)
	_check(runtime.zones.size() == 1 and absf(runtime.zones[0].node.global_position.y - 1.64) < 0.001,
		"腳下煙幕在同層生效")

	player.position = Vector3.ZERO
	player.kit.buy(Item.STAR)
	var health := runtime.targets[0].combat_state.health
	_check(gadgets._first_target(Vector3(0, 2.35, 0), Vector3(0, 2.35, 3), true) == null,
		"經過上層的直線投物不會命中樓下目標")
	_check(gadgets._first_target(Vector3(0, 2.35, 0), Vector3(0, 2.35, 3), false) == runtime.targets[1],
		"像素直線投物保留原有水平判定")
	var star := _launch(Item.STAR, Vector3.BACK)
	var start := star.global_basis
	gadgets._tick_throw(0, 1.0 / 60.0)
	_check(not star.global_basis.is_equal_approx(start), "手裡劍離手後旋轉")
	gadgets._tick_throw(0, 0.20)
	_check(runtime.targets[0].combat_state.health == health, "手部視覺偏移不會命中側面木樁")
	_check(runtime.targets[1].combat_state.health == health, "判定半徑不能穿過薄牆")
	Build.collider(world, Vector3(0.04, 2, 2), Vector3(0.40, 1, 0))
	await physics_frame
	await physics_frame
	player.kit.gold = 20
	player.kit.buy(Item.POISON)
	player.camera_yaw = deg_to_rad(22.0)
	var carried := Prop.make(Item.POISON)
	player.add_child(carried)
	carried.call("carry", player.item_socket, 0.35, 0.07)
	var grip := carried.global_basis
	player.gadget_model = func(_id: int) -> Node3D:
		player.remove_child(carried)
		return carried
	var dart := _launch(Item.POISON, Vector3.FORWARD)
	_check(dart == carried and dart.global_basis.is_equal_approx(grip), "同一枚鏢從握持角度離手")
	_check(dart.global_position.x < 0.38, "靠牆投擲時掌心偏移不把模型放到牆外")
	gadgets._tick_throw(0, 0.1)
	_check(dart.global_position.distance_to(Vector3(0, 0.75, -1.3)) < 0.001, "鏢回到原來的水平飛行線")
	_check(dart.global_basis.z.dot(Vector3.FORWARD) > 0.999, "鏢尖沿投擲方向前進")
	gadgets._tick_throw(0, 0.30)

	player.motion_3d = false
	player.gadget_model = Prop.make
	var flat := _launch(Item.POISON, Vector3.FORWARD) as Sprite3D
	_check(flat != null and flat.global_position.is_equal_approx(Vector3.UP * 0.75) and player.throw_left == 0.0,
		"像素模式有模型工廠時仍從胸前出鏢")
	player.motion_3d = true
	gadgets._tick_throw(0, 0.1)
	_check(flat.global_position.distance_to(Vector3(0, 0.75, -1.3)) < 0.001 and flat.global_basis == Basis.IDENTITY,
		"像素飛鏢保持原速度、無自轉")
	world.free()
	lighting.free()
	player.free()
	print("Field gadgets: %d passed, %d failed" % [passed, failed])
	quit(int(failed > 0))
