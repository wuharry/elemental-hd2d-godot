extends SceneTree
## 全 3D 試作的對照圖：和 tools/capture_enemy_models.gd 同一個森林鏡位，主角與四種怪物換成 3D 模型。
## godot --path . --screen 0 --resolution 1600x900 --fixed-fps 60 --script res://tools/lab_3d/capture_soft.gd
## 輸出 test_output/lab3d_*.png。像素紙片版的同鏡位圖是 test_output/creatures_day_1600.png，
## 有那張時會另外疊成 lab3d_compare.png（上像素、下 3D）。
const Driver := preload("res://tools/lab_3d/lab_driver.gd")
const KINDS := ["mire_slime", "stone_golem", "frost_sentinel", "ember_sentinel"]
const BAND := Rect2i(0, 190, 1600, 480)
var scene: Node
var group: Array[ElementalEnemy] = []
var failed := false


func _init() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	_run.call_deferred()


func _grab(frames: int) -> Image:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _save(image: Image, tag: String) -> void:
	var path := "res://test_output/lab3d_%s.png" % tag
	if image.save_png(path) != OK:
		push_error("截圖失敗 " + path)
		failed = true
	print(path)


func _shot(tag: String, frames := 6) -> Image:
	var image: Image = await _grab(frames)
	_save(image, "%s_%d" % [tag, image.get_width()])
	return image


## 把幾張圖的中段各裁一條，由上往下疊在一起。
func _stack(images: Array, tag: String, shrink := 1) -> void:
	var strip := BAND.size / shrink
	var sheet := Image.create_empty(strip.x, strip.y * images.size(), false, Image.FORMAT_RGB8)
	for i in images.size():
		var piece: Image = (images[i] as Image).get_region(BAND)
		piece.convert(Image.FORMAT_RGB8)
		piece.resize(strip.x, strip.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(piece, Rect2i(Vector2i.ZERO, strip), Vector2i(0, strip.y * i))
	_save(sheet, tag)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test_output"))
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	root.add_child(Driver.new(scene))
	scene.switch_scene("forest")
	var hero: Player = scene.player
	hero.accept_keyboard = false
	scene._place_player(Vector2(22.2, -1.8))
	# 一般遊戲鏡頭：森林原本的遭遇，角色在畫面上有多大就是多大。
	await _shot("battle", 74)
	scene.spell_runtime.set_physics_process(false)
	hero.set_physics_process(false)
	for mob: ElementalEnemy in scene.spell_runtime.enemies:
		mob.position.x += 80
	scene.hud.hide()
	var rig: CameraRig = scene.rig
	var center := Vector2(26.5, -3.12)
	var offsets := [Vector2(-1.46, 0.25), Vector2(-2.99, -0.26), Vector2(1.58, 0.16), Vector2(3.2, 0.20)]
	scene._place_player(center)
	hero.aim_dir = Vector3(0.3, 0, 1).rotated(Vector3.UP, rig.yaw()).normalized()
	for i in KINDS.size():
		var spawn: Vector2 = center + offsets[i].rotated(-rig.yaw())
		scene.spell_runtime._spawn_enemy({"kind": KINDS[i], "pos": spawn})
		var mob: ElementalEnemy = scene.spell_runtime.enemies.back()
		group.append(mob)
		mob._body.rotation.y = rig.yaw() + (0.38 if i < 2 else -0.38)
	rig.look_offset = Vector3.UP * 0.80
	rig.position = hero.position + rig.look_offset
	rig.distance = 11.8
	rig._update_offsets()
	var day: Image = await _shot("day", 30)
	var before := Image.load_from_file(ProjectSettings.globalize_path("res://test_output/creatures_day_1600.png"))
	if before != null and before.get_size() == day.get_size():
		_stack([before, day], "compare")

	# 動作連拍：主角原地繞圈走，軟泥跳、岩衛走、魔眼蓄能，每 6 幀取一張。
	hero.set_physics_process(true)
	var frames: Array = []
	for shot in 6:
		for tick in 6:
			var t := (shot * 6 + tick) / 60.0
			hero.move_input = Vector2.RIGHT.rotated(t * 5.0)
			group[0]._time = t
			group[0]._body.pose(t, 1.0 / 60.0, 0.03, 0.0)
			group[1]._body.pose(t, 1.0 / 60.0, 0.035, 0.0)
			for i in [2, 3]:
				group[i]._body.pose(t, 1.0 / 60.0, 0.0, minf(t * 1.8, 1.0))
			await process_frame
		frames.append(await _grab(0))
	_stack(frames, "motion", 2)
	hero.move_input = Vector2.ZERO
	hero.set_physics_process(false)
	scene._place_player(center)
	hero.aim_dir = Vector3(0.3, 0, 1).rotated(Vector3.UP, rig.yaw()).normalized()
	for mob in group:
		mob._body.pose(0.0, 1.0, 0.0, 0.0)

	scene.time_of_day.set_time("night", true)
	await _shot("night", 30)
	# 出手與蓄能：軟泥撲出、岩衛卸甲揮拳、兩隻魔眼張翼變亮。
	group[1].combat_state.reset()
	for i in group.size():
		var body := group[i]._body
		if i < 2:
			body.strike()
		body.pose(1.22, 0.016, 0.0, 0.94 if i >= 2 else 0.0)
	await _shot("attack", 3)
	scene.time_of_day.set_time("day", true)
	# 轉身與走路：怪物各轉一個方向，主角先朝鏡頭走，再背對鏡頭走，看側面、背面與走路姿勢。
	for i in group.size():
		group[i]._body.pose(0.4, 0.5, 0.0, 0.0)
		group[i]._body.rotation.y = rig.yaw() + [1.9, -1.5, 2.6, -2.4][i]
	hero.set_physics_process(true)
	hero.move_input = Vector2(-0.35, 1.0).normalized()
	await _shot("walk_front", 15)
	hero.move_input = Vector2(0.45, -1.0).normalized()
	await _shot("walk_back", 21)
	hero.move_input = Vector2.ZERO
	scene.free()
	await process_frame
	quit(int(failed))
