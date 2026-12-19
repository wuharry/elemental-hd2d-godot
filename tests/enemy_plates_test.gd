extends SceneTree
## godot --headless --fixed-fps 60 --path . --script res://tests/enemy_plates_test.gd
const Layout := preload("res://src/ui/enemy_plate_layout.gd")
var passed := 0
var failed := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label)


func _clear(plates: Array[Dictionary], vis: Rect2) -> bool:
	var taken: Array[Rect2] = []
	for plate in plates:
		var box: Rect2 = plate.bounds
		if not box.has_area():
			if plate.focus or plate.mark.has_area() or plate.tag.has_area():
				return false
			continue
		for part: Rect2 in [plate.bar, plate.mark, plate.tag]:
			if part.has_area() and not box.encloses(part):
				return false
		if not vis.encloses(box):
			return false
		for other in taken:
			if box.intersects(other):
				return false
		taken.append(box)
	return true


func _edges() -> void:
	var layout := Layout.new()
	var vis := Rect2(30, 30, 1860, 1020)
	var keys := Rect2(1450, 510, 320, 280)
	for point: Vector2 in [Vector2(31, 31), Vector2(1887, 1049), Vector2(1600, 640)]:
		layout.begin(vis)
		layout.occupied.append(keys)
		var rect := Rect2(point - Vector2(60, 40), Vector2(120, 72))
		rect.position += layout.place(1, rect, true)
		_check(vis.encloses(rect) and not keys.intersects(rect), "鎖定框須避開畫面邊界與技能區")
	layout.begin(vis)
	layout.occupied.append(vis)
	_check(not layout.place(2, Rect2(800, 400, 52, 18), false).is_finite(), "沒有空間時不把小血條硬塞進其他提示")


func _run() -> void:
	_edges()
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.switch_scene("forest")
	scene._place_player(Vector2(22.2, -1.8))
	var hero: Player = scene.player
	hero.accept_keyboard = false
	hero.set_physics_process(false)
	scene.spell_runtime.set_physics_process(false)
	for i in 12:
		await process_frame
	var hud: Node = scene.hud
	var vis := root.get_visible_rect().grow(-30)
	var enemies: Array[ElementalEnemy] = scene.spell_runtime.enemies
	for mob in enemies:
		mob.position.x += 80
	for i in 10:
		scene.spell_runtime._spawn_enemy({"kind": "mire_slime", "pos": Vector2(25.5, -4.0)})
		if i in [1, 2]:
			enemies.back().notice_time = 1.0
	var plates: Array[Dictionary] = hud._enemy_plates(vis)
	_check(plates.size() == 10 and plates.back().focus, "十隻怪只突出最上層目標")
	_check(_clear(plates, vis), "同一位置的血條、警戒與狀態都不能相交")
	_check(plates.filter(func(p: Dictionary) -> bool: return p.bounds.has_area()).size() >= 8, "密集群仍保留大部分血條")
	_check(plates.filter(func(p: Dictionary) -> bool: return p.mark.has_area()).size() == 2, "警戒符號優先保留")
	var target: ElementalEnemy = plates.back().enemy
	hero.physical.offer_execution(target.get_instance_id())
	plates = hud._enemy_plates(vis)
	_check(plates.back().enemy == target and plates.back().mark.has_area() and _clear(plates, vis), "處決圖示參與避讓")
	hero.physical.clear_window()
	hero.physical.toggle_sneak()
	hero.physical.offer_ambush(target.get_instance_id(), Vector3.RIGHT)
	plates = hud._enemy_plates(vis)
	_check(plates.back().enemy == target and plates.back().mark.has_area(), "背刺指向實際可刺殺目標")
	scene.free()
	await process_frame
	print("Enemy plates: %d passed, %d failed" % [passed, failed])
	quit(int(failed > 0))
