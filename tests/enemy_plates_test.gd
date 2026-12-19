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
		for area: Rect2 in [box, plate.pointer]:
			if not area.has_area():
				continue
			if not vis.encloses(area):
				return false
			for other in taken:
				if area.intersects(other):
					return false
			taken.append(area)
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
	var pack: Array[ElementalEnemy] = []
	for i in 10:
		scene.spell_runtime._spawn_enemy({"kind": "mire_slime", "pos": Vector2(25.5, -4.0)})
		pack.append(enemies.back())
		if i in [1, 2]:
			enemies.back().notice_time = 1.0
	var plates: Array[Dictionary] = hud._enemy_plates(vis)
	_check(plates.size() == 10 and plates.back().focus, "十隻怪只突出最上層目標")
	_check(_clear(plates, vis), "同一位置的血條、警戒、狀態與金箭頭都不能相交")
	_check(plates.filter(func(p: Dictionary) -> bool: return p.bounds.has_area()).size() >= 8, "密集群仍保留大部分血條")
	_check(plates.filter(func(p: Dictionary) -> bool: return p.mark.has_area()).size() == 2, "警戒符號優先保留")
	var target: ElementalEnemy = plates.back().enemy
	var other := pack[0] if pack[0] != target else pack[1]
	other.position.x -= 0.1
	_check(hud._enemy_plates(vis).back().enemy == target, "輕微交錯維持原目標")
	other.position = hero.position + Vector3.BACK * 3.5
	other.combat_state.statuses.clear()
	other.notice_time = 0.0
	hero.aim_dir = Vector3.BACK
	hero.aim_input = Vector2.DOWN
	plates = hud._enemy_plates(vis)
	_check(plates.back().enemy == other and plates.back().bar.has_area(), "瞄準無狀態滿血怪仍顯示血條")
	hero.physical.offer_execution(target.get_instance_id())
	plates = hud._enemy_plates(vis)
	_check(plates.back().enemy == target and plates.back().mark.has_area() and _clear(plates, vis), "處決圖示優先於瞄準並參與避讓")
	hero.physical.clear_window()
	hero.physical.toggle_sneak()
	hero.physical.offer_ambush(target.get_instance_id(), Vector3.RIGHT)
	plates = hud._enemy_plates(vis)
	_check(plates.back().enemy == target and plates.back().mark.has_area(), "背刺指向實際可刺殺目標")
	hud._sync_focus_ring()
	_check(hud._focus_ring.visible and hud._focus_ring.position.distance_to(target.position) < 0.1, "地面標記緊貼目標")
	hud.hide()
	_check(not hud._focus_ring.visible, "選單隱藏 HUD 同步收起地面標記")
	hud.show()
	for mob in pack:
		mob.combat_state.health = 0.0
	_check(hud._enemy_plates(vis).is_empty() and hud._focus_id == 0, "目標死亡後清除鎖定")
	hud._sync_focus_ring()
	_check(not hud._focus_ring.visible, "沒有敵人時不殘留選取環")
	scene.free()
	await process_frame
	print("Enemy plates: %d passed, %d failed" % [passed, failed])
	quit(int(failed > 0))
