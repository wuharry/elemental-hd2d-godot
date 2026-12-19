extends SceneTree
## godot --path . --resolution 1600x900 --fixed-fps 60 --script res://tools/capture_enemy_hud.gd
## 在森林重現擁擠遭遇。只調整這次執行的角色和怪物，不寫入場景或存檔。
const KINDS := ["stone_golem", "mire_slime", "mire_slime", "frost_sentinel", "ember_sentinel",
	"mire_slime", "stone_golem", "mire_slime", "mire_slime"]
const OFFSETS := [Vector2(1.9, -0.6), Vector2(2.3, 0.55), Vector2(3.3, 0.3), Vector2(2.8, -1.9),
	Vector2(4.1, -1.6), Vector2(1.1, -2.1), Vector2(4.8, -0.15), Vector2(4.3, 1.1), Vector2(3.1, 1.65)]
var scene: Node
var hero: Player
var pack: Array[ElementalEnemy] = []
var failed := false


func _init() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	_run.call_deferred()


func _shot(tag: String, expected: ElementalEnemy = null) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	if expected != null and scene.hud._focus_id != expected.get_instance_id():
		push_error(tag + " 鎖定對象錯誤")
		failed = true
	if tag == "execute" and hero.physical.prompt_id() == 0:
		push_error("處決鍵尚未就緒")
		failed = true
	var png := root.get_texture().get_image()
	var suffix := "_before" if "--before" in OS.get_cmdline_user_args() else ""
	var path := "res://test_output/enemy_%s_%d%s.png" % [tag, png.get_width(), suffix]
	if png.save_png(path) != OK:
		push_error("截圖失敗 " + path)
		failed = true
	print(path)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test_output"))
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.switch_scene("forest")
	hero = scene.player
	hero.accept_keyboard = false
	scene._place_player(Vector2(22.2, -1.8))
	for i in 85:
		await process_frame
	await _shot("field")
	scene.spell_runtime.set_physics_process(false)
	hero.set_physics_process(false)
	for mob: ElementalEnemy in scene.spell_runtime.enemies:
		mob.position.x += 80
	var center := Vector2(hero.position.x, hero.position.z)
	for i in KINDS.size():
		scene.spell_runtime._spawn_enemy({"kind": KINDS[i], "pos": center + OFFSETS[i].rotated(-scene.rig.yaw())})
		var mob: ElementalEnemy = scene.spell_runtime.enemies.back()
		pack.append(mob)
		mob.combat_state.health *= 0.36 + float((i * 37 + 30) % 62) * 0.01
		if i in [2, 3, 5]:
			mob.awareness.state = EnemyAwareness.State.CHASE if i != 3 else EnemyAwareness.State.SUSPICIOUS
			mob.notice_time = 1.0
	hero.queue.add(Elements.Type.WATER)
	hero.queue.add(Elements.Type.FIRE)
	await _shot("crowd", pack[0])
	hero.aim_dir = (pack[3].position - hero.position).normalized()
	hero.aim_input = OFFSETS[3].normalized()
	await _shot("aim", pack[3])
	hero.aim_input = Vector2.ZERO
	hero.queue.clear()
	hero.set_physical_enabled(true)
	hero.equip_outfit(Player.PaperDoll.SHADOW_DEFAULT)
	pack[1].position = hero.position + (pack[1].position - hero.position).normalized() * 1.5
	pack[1].combat_state.health = 5
	hero.physical.offer_execution(pack[1].get_instance_id())
	scene.time_of_day.set_time("night", true)
	await _shot("execute", pack[1])
	scene.free()
	await process_frame
	quit(1 if failed else 0)
