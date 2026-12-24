extends SceneTree
## 真正 main/HUD/工坊入口；涵蓋長按、取消、秘術書與獨立快捷綁定。

const AdventureRoute := preload("res://tests/adventure_route_test.gd")

var passed := 0
var failed := 0
var cast_spells: Array[Dictionary] = []


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: " + message)


func frames(count: int = 3) -> void:
	for i in count:
		await process_frame


func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func touch(index: int, position: Vector2, down: bool, cancel: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = root.get_final_transform() * position
	event.pressed = down
	event.canceled = cancel
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func widget(hud: Node, kind: String, slot: int = 0) -> Dictionary:
	for item: Dictionary in hud._widgets:
		if item.kind == kind and item.get("slot", 0) == slot:
			return item
	return {}


func _check_marks() -> void:
	const Marks := preload("res://src/ui/status_marks.gd")
	var atlas := preload("res://assets/ui/status_marks.png").get_image()
	var state := CombatState.new()
	for key: String in Marks.EXTRA:
		var col := Marks.EXTRA.find(key)
		var tile := atlas.get_region(Rect2i(col * 19, 0, 19, 19))
		check(tile.get_used_rect().has_area(), "%s 像素圖示已匯入" % key)
	for key: String in Marks.ORDER:
		check(Marks.ELEMENTS.has(key) or key in Marks.EXTRA, "%s 戰鬥狀態有對應圖示" % key)
	state.statuses = {"wet": 2.0, "frozen": 1.0, "slow": 2.0}
	check(Marks.active(state) == ["frozen"], "冰凍時不重複提示潮濕與減速")
	state.tick(1.1)
	check(Marks.active(state) == ["slow"], "解凍後呈現剩餘減速")
	state.statuses = {"poisoned": 2.0, "wet": 1.0, "sleep": 1.0}
	check(Marks.active(state) == ["sleep", "poisoned", "wet"], "控制與持續傷害提示優先")
	state.reset()
	state.is_concealed = true
	check(Marks.active(state) == ["mist"], "霧中隱蔽使用霧圖示，不冒充潮濕")
	state.is_concealed = false
	check(Marks.active(state).is_empty(), "解除狀態沒有殘留圖示")


func _run() -> void:
	_check_marks()
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await frames(6)
	var player: Player = main.player
	var hud: Node = main.hud
	player.spell_cast.connect(func(spell: Dictionary, _origin: Vector3, _direction: Vector3) -> void: cast_spells.append(spell))
	check(not main._persist_profile, "測試入口不讀寫正式存檔")
	check(is_equal_approx(player.shield_hold_seconds, 1.5), "預設長按1.5秒")
	key(KEY_1, true)
	await create_timer(0.15).timeout
	key(KEY_1, false)
	await frames()
	check(player.queue.slots == [Elements.Type.WATER], "鍵盤短按加入一格")
	key(KEY_2, true)
	await create_timer(1.62).timeout
	check(player.combat_state.shield_element == Elements.Type.FIRE, "鍵盤未放開已啟動火盾")
	check(hud._toast_time == 0, "開盾由護盾與量表呈現，不跳出招式名稱")
	var remaining := player.combat_state.shield_remaining
	await create_timer(0.2).timeout
	check(player.combat_state.shield_remaining < remaining, "持續按住不反覆刷新盾")
	key(KEY_2, false)
	await frames()
	check(player.queue.slots == [Elements.Type.WATER], "開盾與放開都保留原佇列")
	key(KEY_3, true)
	key(KEY_3, false)
	await frames()
	check(player.queue.slots == [Elements.Type.WATER, Elements.Type.LIGHTNING] and player.combat_state.shield_remaining > 0, "維持護盾可繼續組招")
	player.combat_state.reset()
	var fire := widget(hud, "element", 1)
	touch(8, fire.c, true)
	await create_timer(0.2).timeout
	touch(8, fire.c, false, true)
	await create_timer(1.5).timeout
	check(player.combat_state.shield_remaining == 0 and player.queue.slots.size() == 2, "取消觸控不開盾亦不加元素")
	key(KEY_1, true)
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	key(KEY_1, false)
	await frames()
	check(player.queue.slots.size() == 2 and player._element_holds.is_empty(), "失去焦點取消鍵盤長按")
	main._open_workshop(true)
	await frames()
	check(paused and main.workshop.is_open() and not player.accept_keyboard, "設定開啟時暫停戰鬥並清理輸入")
	var slider: HSlider = main.workshop.find_child("ShieldHoldSeconds", true, false)
	slider.value = 2.3
	check(is_equal_approx(player.shield_hold_seconds, 2.3), "設定滑桿改變真正長按門檻")
	key(KEY_ESCAPE, true)
	key(KEY_ESCAPE, false)
	await frames()
	check(not paused and not main.workshop.is_open() and player.accept_keyboard, "Escape只關閉設定並恢復操作")
	main.switch_scene("forest")
	await frames(5)
	var altar: Vector2 = main.world.def.element_altars[Elements.Type.EARTH]
	player.position = Vector3(altar.x, 0, altar.y)
	await frames()
	key(KEY_3, true)
	player.position.z += 3.0
	await frames()
	player.position = Vector3(altar.x, 0, altar.y)
	await frames()
	key(KEY_3, false)
	await frames()
	check(player.loadout[2] == Elements.Type.LIGHTNING, "按住鍵盤離開祭壇再回來放開，不執行舊換裝")
	var point: Vector2 = main.world.def.interactions.rain_book
	player.position = Vector3(point.x, 0, point.y)
	await frames()
	key(KEY_E, true)
	key(KEY_E, false)
	await frames()
	check(player.knowledge.is_unlocked("rain"), "在真正書本互動點按E解鎖降雨")
	var recipe: Array[int] = [Elements.Type.MIST, Elements.Type.WATER, Elements.Type.WATER]
	check(player.knowledge.manual_spell(recipe).id == "rain", "學會後相同配方預設具名秘術")
	for i in SpellKnowledge.PROTOTYPE_MASTERY_USES:
		player.knowledge.record_use("rain")
	point = main.world.def.interactions.go_workshop
	main._place_player(point)
	await frames()
	key(KEY_E, true)
	key(KEY_E, false)
	await AdventureRoute.wait_for_transition(main)
	await frames()
	check(main.world.def.id == "workshop" and not main.workshop.is_open(), "穿越森林西岸結界進入獨立工坊")
	point = main.world.def.interactions.mage_workshop
	player.position = Vector3(point.x, 0, point.y)
	await frames()
	key(KEY_E, true)
	key(KEY_E, false)
	await frames()
	check(main.workshop.is_open(), "靠近實際工坊透過E開啟")
	var manual: OptionButton = main.workshop.find_child("ManualSpell", true, false)
	manual.select(0)
	manual.item_selected.emit(0)
	var quick: OptionButton = main.workshop.find_child("Shortcut0", true, false)
	var rain_index := -1
	for i in quick.item_count:
		var data: Dictionary = quick.get_item_metadata(i)
		if data.get("id") == "rain":
			rain_index = i
	check(rain_index >= 0, "工坊列出已學會降雨")
	if rain_index >= 0:
		quick.select(rain_index)
		quick.item_selected.emit(rain_index)
	check(player.knowledge.manual_spell(recipe).kind == "ordinary" and player.knowledge.shortcut_spell(0).id == "rain", "工坊能手動霧水水＋快捷降雨，互不覆蓋")
	main.workshop.close()
	key(KEY_Z, true)
	key(KEY_Z, false)
	key(KEY_SPACE, true)
	key(KEY_SPACE, false)
	check(player.knowledge.cooldown_left("rain") == 0 and player.armed_shortcut == -1, "屋內無法引雨，取消快捷不扣冷卻")
	check(hud._toast_time > 0 and hud._toast.contains("室內"), "室內限制保留必要說明")
	main._place_player(main.world.def.interactions.go_forest)
	await frames()
	key(KEY_E, true)
	key(KEY_E, false)
	await AdventureRoute.wait_for_transition(main)
	await frames()
	check(hud._toast_time == 0, "過圖後不再顯示上張地圖的施法限制")
	check(main.world.def.id == "forest" and main._nearby_action.is_empty(), "回到古石環，離開結界互動範圍")
	player.queue.clear()
	player.queue.add(Elements.Type.FIRE)
	var q := widget(hud, "quick", 0)
	touch(9, q.c, true)
	touch(9, q.c, false)
	await frames()
	check(player.armed_shortcut == 0, "觸控快捷槽選取法術")
	var aim := widget(hud, "aim")
	var outer: Vector2 = aim.c + Vector2(aim.r * 0.9, 0)
	touch(9, outer, true)
	touch(9, outer, false, true)
	await frames()
	check(player.knowledge.cooldown_left("rain") == 0 and player.armed_shortcut == -1 and player.queue.slots == [Elements.Type.FIRE], "系統取消瞄準觸控會撤掉快捷選取，保留手動佇列")
	touch(9, q.c, true)
	touch(9, q.c, false)
	await frames()
	touch(9, outer, true)
	touch(9, outer, false)
	await frames()
	check(not cast_spells.is_empty() and cast_spells.back().id == "rain" and player.queue.slots == [Elements.Type.FIRE], "右搖桿施放快捷降雨，保留手動火元素")
	check(main.time_of_day.weather == "rain", "具名施放接到真實天氣")
	check(hud._toast_time == 0, "成功降雨以天氣傳達，不彈出法術名稱")
	key(KEY_Z, true)
	key(KEY_Z, false)
	check(player.armed_shortcut == -1 and player.queue.slots == [Elements.Type.FIRE], "觸控放出降雨後，鍵盤不能重選冷卻中的法術或清掉手搓")
	var fire_recipe: Array[int] = [Elements.Type.FIRE]
	var fire_id: String = SpellRules.resolve(fire_recipe).id
	for i in 3:
		player.knowledge.record_use(fire_id)
	player.knowledge.equip_shortcut(1, fire_recipe)
	key(KEY_X, true)
	key(KEY_X, false)
	key(KEY_SPACE, true)
	key(KEY_SPACE, false)
	check(player.knowledge.cooldown_left(fire_id) == 3.0 and player.queue.slots == fire_recipe, "鍵盤放火進入獨立三秒冷卻，保留手搓")
	player.knowledge.clear_shortcut(1)
	player.knowledge.equip_shortcut(2, fire_recipe)
	var moved := widget(hud, "quick", 2)
	touch(9, moved.c, true)
	touch(9, moved.c, false)
	check(player.armed_shortcut == -1, "改裝到另一格仍無法用觸控繞過冷卻")
	var before := cast_spells.size()
	key(KEY_SPACE, true)
	key(KEY_SPACE, false)
	player.queue.add(Elements.Type.FIRE)
	touch(9, outer, true)
	touch(9, outer, false)
	check(cast_spells.size() == before + 2 and player.queue.is_empty() and player.knowledge.cooldown_left(fire_id) == 3.0, "同招冷卻中手搓仍能鍵盤與觸控連發")
	check(hud._toast_time == 0, "快捷和手動連發都不彈出招式名")
	for i in ElementQueue.CAPACITY:
		player.queue.add(Elements.Type.WATER)
	key(KEY_1, true)
	key(KEY_1, false)
	check(hud._reject_time > 0 and hud._toast_time == 0 and player.queue.is_full(), "第五格以佇列晃動提示，配方不變")
	player.queue.clear()
	player.queue.add(Elements.Type.EARTH)
	var base := SpellRules.resolve([Elements.Type.EARTH])
	before = cast_spells.size()
	key(KEY_SPACE, true)
	await frames(65)
	check(cast_spells.size() == before, "按住空白鍵蓄力不提前出手")
	key(KEY_SPACE, false)
	check(cast_spells.back().damage > base.damage and cast_spells.back().range == 12, "鍵盤石彈蓄力加傷不加射程")
	player.queue.add(Elements.Type.EARTH)
	touch(9, outer, true)
	await frames(32)
	touch(9, outer, false)
	check(cast_spells.back().damage > base.damage and cast_spells.back().damage < base.damage * 2.0, "右搖桿外圈可部分蓄力")
	player.queue.add(Elements.Type.EARTH)
	touch(9, outer, true)
	await frames(6)
	touch(9, outer, false, true)
	key(KEY_SPACE, true)
	key(KEY_SPACE, false)
	check(cast_spells.back().damage == base.damage, "取消後不殘留蓄力")
	player.combat_state.health = 0
	player.combat_state.statuses["burning"] = 3.0
	main.switch_scene("village")
	await frames()
	check(player.combat_state.health == player.combat_state.max_health and not player.combat_state.has_status("burning"), "離開訓練場不會留下未完成死亡狀態鎖住探索（雨天仍可潮濕）")
	check(player.knowledge.cooldown_left("rain") > 0, "換圖保留尚未結束的快捷冷卻")
	await frames(100)
	key(KEY_C, true)
	key(KEY_C, false)
	check(player.armed_shortcut == 2, "冷卻到期可從新欄位選取")
	var path := "user://combat_profile_test_%d.json" % OS.get_process_id()
	check(MageProfile.save(player, path) == OK, "隔離存檔寫入成功")
	var restored := Player.new()
	check(MageProfile.restore(restored, path) and restored.knowledge.shortcut_spell(0).get("id") == "rain"
		and is_equal_approx(restored.shield_hold_seconds, 2.3), "實際JSON檔讀回熟練、綁定與長按設定")
	restored.free()
	var bad := FileAccess.open(path, FileAccess.WRITE)
	bad.store_string("{broken save}")
	bad.close()
	main._persist_profile = MageProfile.restore(player, path)
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	main._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(not main._persist_profile and FileAccess.get_file_as_string(path) == "{broken save}", "拒絕的存檔不因失焦／退出被覆寫")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	main.free()
	await frames(2)
	print("Combat input: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
