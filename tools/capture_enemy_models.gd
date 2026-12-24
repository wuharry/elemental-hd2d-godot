extends SceneTree
## godot --path . --resolution 1600x900 --fixed-fps 60 --script res://tools/capture_enemy_models.gd
## 用實際森林和遊戲模型對照一般鏡頭與近景。只在這個腳本排列怪物。
const KINDS := ["mire_slime", "stone_golem", "frost_sentinel", "ember_sentinel"]
var scene: Node
var group: Array[ElementalEnemy] = []
var failed := false


func _init() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	_run.call_deferred()


func _shot(tag: String, frames := 6) -> void:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	var png := root.get_texture().get_image()
	var suffix := "_before" if "--before" in OS.get_cmdline_user_args() else ""
	var path := "res://test_output/creatures_%s_%d%s.png" % [tag, png.get_width(), suffix]
	if png.save_png(path) != OK:
		push_error("截圖失敗 " + path)
		failed = true
	print(path)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test_output"))
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.switch_scene("forest")
	var hero: Player = scene.player
	hero.accept_keyboard = false
	scene._place_player(Vector2(22.2, -1.8))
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
	await _shot("day")
	scene.time_of_day.set_time("night", true)
	await _shot("night")
	group[1].combat_state.reset()
	for i in group.size():
		var body := group[i]._body
		if i < 2:
			body.strike()
		body.pose(1.22, 0.016, 0.0, 0.94 if i >= 2 else 0.0)
	await _shot("attack")
	scene.time_of_day.set_time("day", true)
	scene.free()
	await process_frame
	quit(int(failed))
