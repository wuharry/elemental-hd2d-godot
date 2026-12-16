extends SceneTree
## godot --headless --fixed-fps 60 --path . --script res://tests/job_menu_test.gd
## 正式遊戲只選一次，測試以獨立路徑重播選職業、舊版升級與失敗重試。

var passed := 0
var failed := 0
var path := "user://job_test_%s.json" % OS.get_process_id()


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", what)


func _key(code: Key, echo := false) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		event.echo = echo
		root.push_input(event)


func _tap(menu: CanvasLayer, id: String) -> void:
	var button := menu.find_child(id, true, false) as Button
	_check(button != null and root.get_visible_rect().encloses(button.get_global_rect()), id + " 可見")
	if not button:
		return
	for down: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = root.get_final_transform() * button.get_global_rect().get_center()
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame


func _choose(physical: bool) -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	var p: Player = main.player
	_check(not main._persist_profile and not main.job_menu, "腳本不讀取正式職業或存檔")
	p.set_physical_enabled(false)
	main._open_job_menu(path)
	await process_frame
	var menu: CanvasLayer = main.job_menu
	_check(paused and menu.is_open() and not p.accept_keyboard and not main.hud.visible
		and not main.hud.is_processing_input(), "選單暫停探索並隱藏 HUD")
	_key(KEY_1)
	_key(KEY_ENTER)
	_key(KEY_E)
	main.switch_scene("forest")
	_check(main.world.def.id == "village" and p.queue.slots.is_empty() and menu._confirm.disabled,
		"未選職業不能確認、排元素、互動或過圖")
	await _tap(menu, "Shadow")
	_check(menu._selection == 1 and menu._confirm.text == "確認成為影行者", "觸控選擇影行者")
	_key(KEY_ESCAPE)
	_check(menu._confirm.disabled and paused, "Esc 取消選取，留在選單")
	_key(KEY_LEFT)
	_key(KEY_ENTER, true)
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(menu._selection == 0 and not p.job_locked and not FileAccess.file_exists(path)
		and p.outfit == Player.PaperDoll.DEFAULT, "預覽、按鍵重複及失焦都不套用")
	if physical:
		await _tap(menu, "Shadow")
		# 用同名資料夾阻擋暫存檔建立，確認失敗後可原地重試。
		var block := ProjectSettings.globalize_path(path + ".tmp")
		_check(DirAccess.make_dir_absolute(block) == OK, "建立寫檔失敗情境")
		await _tap(menu, "Confirm")
		_check(paused and menu._message.text.contains("失敗") and not p.job_locked and not p.physical_enabled
			and p.outfit == Player.PaperDoll.DEFAULT and not FileAccess.file_exists(path), "寫入失敗不套用或退出")
		DirAccess.remove_absolute(block)
		await _tap(menu, "Confirm")
	else:
		_key(KEY_RIGHT)
		_check(menu._selection == 1 and not p.physical_enabled, "方向鍵重選不改玩家")
		await _tap(menu, "Mage")
		_key(KEY_ENTER)
	await process_frame
	_check(not paused and main.job_menu == null and main.hud.visible and main.hud.is_processing_input()
		and p.accept_keyboard and p.job_locked and p.physical_enabled == physical, "確認後恢復遊戲與對應職業")
	var widgets := {}
	for w: Dictionary in main.hud._widgets:
		widgets[w.kind] = widgets.get(w.kind, 0) + 1
	if physical:
		_check(p.equipped_weapon == Player.BLADE and p.outfit.hat == "hood" and p.outfit.outfit == "jacket"
			and widgets.get("physical") == 5 and widgets.get("item") == 4 and not widgets.has("element"), "影行者造型、近戰與道具")
		_key(KEY_C)
		_check(p.physical.sneaking, "C 可潛行")
		_key(KEY_SPACE)
		_check(p.physical.action == PhysicalCombat.Action.ATTACK and not p.physical.sneaking, "普攻解除潛行")
	else:
		_check(p.equipped_weapon == Player.DEFAULT_WEAPON and p.outfit == Player.PaperDoll.DEFAULT
			and widgets.get("element") == 4 and not widgets.has("physical"), "法師造型和元素操作")
		_key(KEY_1)
		_check(p.queue.slots == [Elements.Type.WATER], "法師可排元素")
		_key(KEY_SPACE)
		_check(p.queue.slots.is_empty(), "法師可施法")
	var before := FileAccess.get_file_as_string(path)
	p.set_physical_enabled(not physical)
	main._open_job_menu(path)
	_check(main.job_menu == null and MageProfile.choose_job(p, not physical, path) != OK
		and p.physical_enabled == physical and FileAccess.get_file_as_string(path) == before, "已選定，拒絕重開及重複確認")
	main.switch_scene("forest")
	await _check_forest(main, physical)
	main.switch_scene("village")
	main.set_season("winter")
	_check(main.job_menu == null and p.physical_enabled == physical and p.job_locked, "過圖、回村與換季皆固定")
	var other := Player.new()
	_check(MageProfile.restore(other, path) and other.job_locked and other.physical_enabled == physical
		and other.outfit == p.outfit and other.equipped_weapon == p.equipped_weapon, "重讀後保留職業、造型與持物")
	other.free()
	main.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await process_frame


func _check_forest(main: Node, physical: bool) -> void:
	var p: Player = main.player
	var def: SceneDef = main.world.def
	main._place_player(def.interactions.mage_workshop)
	main._update_interaction()
	_key(KEY_E)
	await process_frame
	if physical:
		var court: CanvasLayer = main.court
		_check(court.is_open() and paused and not main.workshop.is_open() and main._nearby_action == "shadow_court",
			"同一個位置開啟刺客庭")
		await _tap(court, "Guide")
		_check(court._guide.visible and not court._stock.visible, "重看近戰與腰帶說明")
		await _tap(court, "Guide")
		await _tap(court, "Offer4")
		await _tap(court, "Buy")
		var left := FieldKit.INITIAL_GOLD - FieldKit.PRICES[FieldKit.Item.SLEEP]
		_check(p.kit.gold == left and p.kit.needle == FieldKit.Item.SLEEP and p.kit.stock[p.kit.needle] == 2,
			"觸控購買並自動裝上第一種飛鏢")
		_key(KEY_ENTER)
		_check(p.kit.gold == left and not p.kit.buy(FieldKit.Item.STAR), "重複購買與餘額不足都不扣款")
		p.kit.earn()
		p.kit.earn()
		_key(KEY_UP)
		_key(KEY_ENTER)
		_check(p.kit.needle == FieldKit.Item.POISON, "鍵盤購買第二種飛鏢")
		await _tap(court, "Leave")
		_key(KEY_TAB)
		_check(not paused and p.kit.needle == FieldKit.Item.SLEEP, "戰鬥切換已買斷的鏢種")
		for w in main.hud._widgets:
			if w.kind == "cycle":
				_check(not w.hidden, "買齊兩種顯示換鏢鍵")
				for down in [true, false]:
					var touch := InputEventScreenTouch.new()
					touch.index = 3
					touch.pressed = down
					touch.position = w.c
					root.push_input(touch, true)
		_check(p.kit.needle == FieldKit.Item.POISON, "觸控切換鏢種")
		var saved := Player.new()
		_check(MageProfile.save(p, path) == OK and MageProfile.restore(saved, path)
			and p.kit.export_data() == saved.kit.export_data(), "金幣、買斷與鏢種隨玩家存檔")
		saved.free()
		main._open_workshop()
		_check(not main.workshop.is_open(), "影行者不能直接開法典")
	else:
		_check(main.workshop.is_open() and not main.court.is_open(), "法師開啟魔術師工坊")
		_key(KEY_ESCAPE)
		main.court.open(p)
		_check(not main.court.is_open() and not p.can_use_kit(), "法師不能進刺客庭或用腰帶")
	main._place_player(def.interactions.rain_book)
	main._update_interaction()
	_key(KEY_E)
	_check(p.knowledge.is_unlocked("rain") != physical, "只有法師可讀秘術書")
	main._place_player(def.element_altars[Elements.Type.EARTH])
	main._update_interaction()
	_check((main._nearest_altar() == Elements.Type.EARTH) != physical, "只有法師能用元素祭壇")
	if not physical:
		_check(not p.request_physical(PhysicalCombat.Action.ATTACK) and not p.request_physical(PhysicalCombat.Action.EXECUTE),
			"法師沒有三段普攻和處決")
		p.toggle_sneak()
		_check(not p.physical.sneaking, "法師不能潛行刺殺")
		main._place_player(Vector2(23.3, -3.1))
		p.aim_dir = Vector3.RIGHT
		var enemy: ElementalEnemy = main.spell_runtime.enemies[0]
		enemy.combat_state.health = 19.0
		_key(KEY_SPACE)
		_check(p.physical.action == PhysicalCombat.Action.HEAVY, "沒準備法術才用重擊")
		for i in 25:
			await physics_frame
		_check(enemy.combat_state.health == 2.0 and p.physical.target_id == 0, "法師重擊命中不開處決")
		p.cancel_physical()
		p.physical.cooldowns.fill(0.0)
		for w in main.hud._widgets:
			if w.kind == "aim":
				for down in [true, false]:
					var tap := InputEventScreenTouch.new()
					tap.pressed = down
					tap.position = w.c
					root.push_input(tap, true)
		_check(p.physical.action == PhysicalCombat.Action.HEAVY, "輕點空右搖桿重擊")


func _write(data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


func _migrate() -> void:
	var p := Player.new()
	p.knowledge.unlock_named("rain")
	for i in SpellKnowledge.PROTOTYPE_MASTERY_USES:
		p.knowledge.record_use("rain")
	p.knowledge.equip_shortcut(0, [Elements.Type.MIST, Elements.Type.WATER, Elements.Type.WATER], "rain")
	var old := {"knowledge": p.knowledge.export_data(), "shield_hold_seconds": 2.2, "outfit": {"hair": "braids"},
		"routes": {"sluice": true, "lift": true}}
	for v in [1, 2, 3]:
		old.version = v
		_write(old)
		var before := FileAccess.get_file_as_string(path)
		_check(MageProfile.restore(p, path) and not p.job_locked and FileAccess.get_file_as_string(path) == before,
			"v%d 舊檔尚未選定，不提前改寫" % v)
		var outfit := p.outfit
		_check(MageProfile.shadow_outfit(p, path) == outfit and MageProfile.choose_job(p, true, path) == OK,
			"v%d 影行者保留舊造型" % v)
		var other := Player.new()
		_check(MageProfile.restore(other, path) and other.job_locked and other.physical_enabled
			and other.outfit == outfit and other.knowledge.shortcut_spell(0).get("id") == "rain"
			and is_equal_approx(other.shield_hold_seconds, 2.2) and other.knowledge.export_data() == old.knowledge
			and other.routes.export_data() == (old.routes if v == 3 else {}), "v%d 外觀、法典、快捷、設定及捷徑完整" % v)
		other.free()
	for data in [{"version": 4}, {"version": 4, "job": "unknown"}, {"version": 4, "job": []}, {"version": 5, "job": "mage"}]:
		_write(data)
		var before := FileAccess.get_file_as_string(path)
		_check(not MageProfile.restore(p, path) and FileAccess.get_file_as_string(path) == before,
			"拒絕未知版本或無效職業 %s" % str(data))
	p.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _run() -> void:
	_migrate()
	await _choose(false)
	await _choose(true)
	print("Job menu: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
