extends SceneTree
## godot --headless --path . --script res://tests/wardrobe_test.gd
## 從出生點實走到服飾店，實際送出鍵盤與觸控事件。存檔只用隔離路徑。

const Doll := preload("res://src/player/paper_doll.gd")
const NEW_LOOK := {"hair":"braids", "hat":"hood", "outfit":"jacket", "cape":"mantle",
	"gloves":"cuffs", "boots":"trim"}

var main: Node
var shop: CanvasLayer
var passed := 0
var failed := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", what)


func _frames(count := 3) -> void:
	for i in count:
		await process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await _frames()


func _tap(point: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = root.get_final_transform() * point
		event.pressed = down
		Input.parse_input_event(event)
		await _frames()


func _press(id: String) -> void:
	var button := shop.find_child(id, true, false) as Button
	if button == null:
		_check(false, "找不到按鈕 " + id)
		return
	await _tap(button.get_global_rect().get_center())


func _try_every_option() -> void:
	for slot in Doll.SLOTS:
		for id in Doll.SLOTS[slot]:
			var button: Button = shop.find_child(slot + "_" + id, true, false)
			if button == null:
				_check(false, "缺少選項 " + slot + "/" + id)
				continue
			_check(button.icon != null and button.icon.get_image().get_used_rect().has_area(),
				"試衣簿有圖示 " + slot + "/" + id)
			await _press(slot + "_" + id)
			_check(shop._selection[slot] == id and button.button_pressed
				and shop._maps == Player.WARDROBE.textures(shop._selection), "點選後圖示和預覽一致 " + slot + "/" + id)


func _check_profile(player: Player) -> void:
	var path := "user://outfit_test_%s.json" % OS.get_process_id()
	var other := Player.new()
	_check(MageProfile.save(player, path) == OK and MageProfile.restore(other, path)
		and other.outfit == NEW_LOOK, "新檔讀回所有外觀 ID")
	root.add_child(other)
	_check(other.sprite.texture == player.sprite.texture and other.hand_sprite.texture == player.hand_sprite.texture,
		"加入場景前讀檔也會套用到本體和手套")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	data.outfit.hair = "unknown"
	data.outfit.boots = ["bad"]
	data.outfit.extra = "ignored"
	_write(path, data)
	var expected := NEW_LOOK.duplicate()
	expected.hair = "bob"
	expected.boots = "leather"
	_check(MageProfile.restore(other, path) and other.outfit == expected, "壞掉的 ID 只回退該部位")
	data.erase("outfit")
	data.version = 1
	_write(path, data)
	_check(MageProfile.restore(other, path) and other.outfit == Doll.DEFAULT, "舊檔沿用 B 造型")
	_check(other.knowledge.shortcut_spell(0).get("id") == "rain" and other.knowledge.is_mastered("rain")
		and is_equal_approx(other.shield_hold_seconds, 2.2), "舊檔熟練、快捷和長按設定仍在")
	data.version = 999
	_write(path, data)
	_check(not MageProfile.restore(other, path), "不接受未知存檔版本")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	other.free()


func _write(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(4)
	shop = main.wardrobe
	var player: Player = main.player
	await _key(KEY_E)
	_check(not shop.is_open() and main.hud._interact_widget.is_empty(), "出生點不開店或額外顯示衣櫃按鈕")
	var door: Vector2 = main.world.def.interactions.go_tailor
	await _walk_to(door)
	_check(main._nearby_action == "go_tailor" and not main.hud._interact_widget.is_empty(),
		"從出生點直走到門前不受碰撞阻擋")
	await _key(KEY_E)
	await preload("res://tests/adventure_route_test.gd").wait_for_transition(main)
	_check(main.world.def.id == "tailor" and not shop.is_open(), "進裁縫坊後能自由行動")
	if main.world.def.id != "tailor":
		quit(1)
		return
	await _walk_to(main.world.def.interactions.wardrobe)
	_check(main._nearby_action == "wardrobe" and not main.hud._interact_widget.is_empty(), "走到銅鏡前才可試衣")
	await _try_wardrobe(player)


func _walk_to(door: Vector2) -> void:
	var player: Player = main.player
	for i in 140:
		var dir := Vector3(door.x, 0, door.y) - player.position
		if dir.length() < 0.25:
			break
		dir = dir.rotated(Vector3.UP, -player.camera_yaw).normalized()
		player.move_input = Vector2(dir.x, dir.z)
		await physics_frame
	player.move_input = Vector2.ZERO
	await _frames()


func _try_wardrobe(player: Player) -> void:
	player.shield_hold_seconds = 2.2
	player.knowledge.unlock_named("rain")
	for i in SpellKnowledge.PROTOTYPE_MASTERY_USES:
		player.knowledge.record_use("rain")
	player.knowledge.equip_shortcut(0, [Elements.Type.MIST, Elements.Type.WATER, Elements.Type.WATER], "rain")
	player.queue.add(Elements.Type.FIRE)
	var old_tex := player.sprite.texture
	var health := player.combat_state.health
	var shape: Node = player.find_children("*", "CollisionShape3D", false, false)[0]
	await _key(KEY_E)
	_check(paused and shop.is_open() and not main.hud.visible and not player.accept_keyboard, "E 進店時暫停探索輸入")
	if not shop.is_open():
		quit(1)
		return
	await _try_every_option()
	await _press("hair_pony")
	_check(shop._choices.hair.pony.button_pressed, "重複按相同髮型保留選取狀態")
	await _press("TurnLeft")
	await _press("Walk")
	await create_timer(0.12).timeout
	_check(shop._selection.hair == "pony" and shop._direction == 3 and shop._column >= 4, "觸控試髮、轉身與試走")
	_check(player.outfit == Doll.DEFAULT and player.sprite.texture == old_tex, "試穿不修改玩家，失焦存檔也不會寫入試穿值")
	await _key(KEY_ESCAPE)
	_check(not paused and not shop.is_open() and player.accept_keyboard and main.hud.visible
		and player.outfit == Doll.DEFAULT, "Esc 取消後恢復玩家與 HUD")
	await _tap(main.hud._interact_widget.c)
	_check(paused and shop.is_open(), "用實際 HUD 互動鍵進店")
	for slot in NEW_LOOK:
		await _press(slot + "_" + NEW_LOOK[slot])
	await _press("hat_none")
	_check(shop._selection.hair == "braids", "脫兜帽保留髮型")
	await _press("hat_hood")
	var preview: Texture2D = shop._maps.body[0]
	await _press("Apply")
	_check(not paused and player.outfit == NEW_LOOK and player.sprite.texture == preview
		and player.sprite.texture != old_tex, "套用後遊戲顯示試衣圖層")
	_check(player.combat_state.health == health and player.queue.slots == [Elements.Type.FIRE]
		and player.equipped_weapon == Player.DEFAULT_WEAPON and player.find_children("*", "CollisionShape3D", false, false)[0] == shape,
		"造型不改體力、佇列、持物和碰撞")
	_check_profile(player)
	await _key(KEY_E)
	await _press("Reset")
	_check(shop._selection == Doll.DEFAULT, "原始造型按鈕可預覽 B 版")
	await _press("Cancel")
	_check(player.outfit == NEW_LOOK, "取消後保留最後一次套用結果")
	await _key(KEY_E)
	await _press("hair_bob")
	main.switch_scene("forest")
	await _frames()
	_check(not paused and not shop.is_open() and player.outfit == NEW_LOOK, "換區丟棄未確認的試穿")
	main.set_season("winter")
	_check(player.outfit == NEW_LOOK and player.sprite.texture == preview, "換季與過圖保留外觀")
	await _key(KEY_SPACE)
	_check(player.queue.is_empty() and player.outfit == NEW_LOOK, "換裝仍能施法")
	main.free()
	await _frames()
	print("Wardrobe: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
