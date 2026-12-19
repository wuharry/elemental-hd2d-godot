extends SceneTree
## godot --headless --fixed-fps 60 --path . --script res://tests/title_menu_test.gd
## 改用有視窗的 Godot 並加 -- --screens，保留主選單與子頁面的實機圖。

class TestMain extends "res://src/main.gd":
	func _ready() -> void:
		_options = _read_options(PackedStringArray())
		_open_title(_profile_path, _profile_path + ".cfg")

var _path := "user://title_test_%s.json" % OS.get_process_id()
var _failed := 0
var _passed := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if ok:
		_passed += 1
	else:
		printerr("FAIL: ", what)
		_failed += 1


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event)


func _tap(menu: CanvasLayer, id: String) -> void:
	var button := menu.find_child(id, true, false) as Button
	_check(button and button.is_visible_in_tree() and root.get_visible_rect().encloses(button.get_global_rect()), id + " 可見")
	if not button:
		return
	var at := root.get_final_transform() * button.get_global_rect().get_center()
	for down in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = down
		Input.parse_input_event(touch)
		Input.flush_buffered_events()
		await process_frame


func _click(button: Button) -> void:
	var at := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = at
	root.push_input(motion, true)
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = at
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		root.push_input(click, true)
		await process_frame


func _shot(id: String) -> void:
	await process_frame
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().has("--screens"):
		await RenderingServer.frame_post_draw
		var png := root.get_texture().get_image()
		var path := "res://test_output/title_%s_%s.png" % [id, png.get_width()]
		_check(png.save_png(path) == OK, path)
		if id in ["start", "overlook", "settings"]:
			_check(_uses_five_colors(png), id + " 全畫面只使用指定五色")
		print(path)


func _uses_five_colors(image: Image) -> bool:
	const Menu := preload("res://src/ui/title_menu.gd")
	var seen := {}
	for color: Color in [Menu.INK, Menu.INDIGO, Menu.LAVENDER, Menu.CORAL, Menu.GOLD]:
		seen[color.to_rgba32()] = false
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y).to_rgba32()
			if not seen.has(pixel):
				return false
			seen[pixel] = true
	return not seen.values().has(false)


func _boot() -> TestMain:
	var main := TestMain.new()
	main._profile_path = _path
	root.add_child(main)
	await process_frame
	return main


func _enter(main: TestMain) -> void:
	for i in 90:
		if main.world:
			break
		await process_frame
	_check(main.world and main.world.def.id == "village" and main.hud.visible and not main.title_menu
		and not main.job_menu and not paused and main.player.can_process(), "村莊與操作恢復")


func _run() -> void:
	var main := await _boot()
	var menu: CanvasLayer = main.title_menu
	_key(KEY_1)
	_key(KEY_E)
	_check(not main.world and not main.player.can_process() and main.player.queue.slots.is_empty()
		and menu._rows[0].text == "開始冒險", "標題不操作世界")
	await _shot("start")
	menu.suspend()
	await _shot("overlook")
	menu.resume()
	var motion := InputEventMouseMotion.new()
	motion.position = menu._rows[2].get_global_rect().get_center()
	root.push_input(motion, true)
	_check(menu._selected == 0, "靜止游標不搶走預設焦點")
	motion.relative = Vector2.ONE
	root.push_input(motion, true)
	_check(menu._selected == 2, "移動滑鼠可以改選")
	_key(KEY_UP)
	_key(KEY_UP)
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	await _shot("keyboard")
	await _tap(menu, "Input")
	_check(menu._touch_guide, "切換觸控圖解")
	await _shot("touch")
	_key(KEY_ESCAPE)
	await _tap(menu, "Settings")
	_key(KEY_LEFT)
	_check(is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.9), "降低主音量")
	await _tap(menu, "Volume")
	_check(AudioServer.is_bus_mute(0), "靜音")
	await _tap(menu, "Volume")
	await _tap(menu, "Less")
	await _tap(menu, "Shake")
	_check(menu._volume == 80 and not menu.camera_shake and not AudioServer.is_bus_mute(0), "音量與鏡頭設定")
	await _shot("settings")
	await _tap(menu, "Back")
	await _tap(menu, "Start")
	_check(paused and main.job_menu and not main.world, "新角色先選職業")
	await _shot("jobs")
	await _tap(main.job_menu, "Back")
	_check(not paused and not main.job_menu and not FileAccess.file_exists(_path), "返回標題不寫存檔")
	_key(KEY_ENTER)
	_key(KEY_RIGHT)
	_key(KEY_ENTER)
	await _enter(main)
	_check(main.player.physical_enabled and main.player.job_locked and not main._camera_shake, "確認影武者並使用設定")
	main.free()
	var before := FileAccess.get_file_as_string(_path)
	main = await _boot()
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(main.title_menu._rows[0].text == "繼續冒險" and main.title_menu._volume == 80
		and not main.title_menu.camera_shake and before == FileAccess.get_file_as_string(_path), "續玩讀回偏好，標題失焦不寫檔")
	await _shot("continue")
	await _click(main.title_menu._rows[0])
	_check(not main.title_menu._column.visible, "滑鼠點擊續玩")
	await _enter(main)
	_check(main.player.physical_enabled and main.player.job_locked, "續玩沿用職業")
	main.free()
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 1, "knowledge": SpellKnowledge.new().export_data()}))
	file.close()
	main = await _boot()
	_key(KEY_ENTER)
	_check(main.job_menu and paused, "未選職業的舊檔仍須確認")
	_key(KEY_ESCAPE)
	_check(not main.job_menu and not paused, "未選取職業時 Esc 返回")
	main.free()
	file = FileAccess.open(_path, FileAccess.WRITE)
	file.store_string("corrupted")
	file.close()
	main = await _boot()
	_check(main.title_menu._rows[0].text == "不存檔試玩" and not main._persist_profile, "損毀提示")
	await _shot("unreadable")
	_key(KEY_ENTER)
	await _enter(main)
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(FileAccess.get_file_as_string(_path) == "corrupted", "不覆寫損毀檔")
	main.free()
	for path in [_path, _path + ".cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("title menu: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed else 0)
