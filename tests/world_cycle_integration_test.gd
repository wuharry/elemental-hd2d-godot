extends SceneTree
## godot --headless --path . --script res://tests/world_cycle_integration_test.gd
## 用玩家模式的主場景驗證自然時鐘、法術覆蓋與安全換季，不讀寫玩家存檔。

const AdventureRoute := preload("res://tests/adventure_route_test.gd")
const WorldClock := preload("res://src/world/world_clock.gd")
const DAY_SECONDS := 48.0 * 60.0
const SEASON_SECONDS := 3.0 * DAY_SECONDS

var main: Node
var player: Player
var sky: TimeOfDay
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


func _run() -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	player = main.player
	player.accept_keyboard = false
	sky = main.time_of_day
	_check(not main._persist_profile and not main._dev_mode, "使用獨立腳本，不讀寫玩家檔")
	_check(is_equal_approx(main.world_clock.hour(), 12.0) and main.current_season == "summer"
		and sky.current == "day" and sky.weather == "clear", "從夏季正午晴天出發")
	# 只固定天氣序列，仍由遊戲抽選每一段的持續時間及雨勢。
	_check(main.world_clock.restore(WorldClock.new(42).export_data()), "載入固定世界種子")
	await _check_pauses()
	_check_rain()
	_check_season_change()
	await _check_bridge()
	_check_natural_rain()
	main.free()
	print("world cycle integration: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _check_pauses() -> void:
	for i in 3:
		await process_frame
	var elapsed: float = main.world_clock.elapsed
	_check(elapsed > 0.0, "遊玩時主場景推進時鐘")
	main._open_workshop(true)
	for i in 3:
		await process_frame
	_check(paused and main.world_clock.elapsed == elapsed, "設定頁暫停世界時間")
	main.workshop.close()
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	for i in 3:
		await process_frame
	_check(main.world_clock.elapsed == elapsed, "切到背景不計時")
	main._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	for i in 3:
		await process_frame
	_check(main.world_clock.elapsed == elapsed, "已取回焦點但應用程式仍暫停時不計時")
	main._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	for i in 3:
		await process_frame
	_check(not paused and main.world_clock.elapsed > elapsed, "回到遊戲繼續計時")


func _mix_mist() -> void:
	player.queue.add(Elements.Type.WATER)
	player.queue.add(Elements.Type.ICE)
	player.queue.fuse_last_two()


func _cast_rain() -> void:
	_mix_mist()
	player.queue.add(Elements.Type.WATER)
	player.queue.add(Elements.Type.WATER)
	_check(player.prepared_spell().get("id") == "rain", "手搓霧水水對應 M01")
	player.cast_queue(Vector3.RIGHT)


func _check_rain() -> void:
	main.switch_scene("forest")
	main._place_player(main.world.def.interactions.rain_book)
	main._update_interaction()
	main.interact()
	_cast_rain()
	_check(sky.weather == "rain" and main.world_clock.natural_weather == "clear"
		and is_equal_approx(main.world_clock.rain_remaining, 30.0)
		and player.knowledge.mastery_progress("rain").current == 1, "晴天施放降雨，覆蓋 30 秒並記熟練")
	main._advance_world_clock(10.0)
	var entered: float = main.world_clock.elapsed
	main.switch_scene("workshop")
	_check(main.world_clock.elapsed == entered and is_zero_approx(sky.rain_intensity)
		and is_zero_approx(sky.rain_wetness), "換區不重設時間，工坊內沒有雨絲或濕地")
	main._advance_world_clock(10.0)
	_cast_rain()
	_check(is_equal_approx(main.world_clock.rain_remaining, 10.0)
		and player.knowledge.mastery_progress("rain").current == 1, "室內仍倒數，施放失敗不延長或累計熟練")
	player.queue.clear()
	main.switch_scene("forest")
	main._advance_world_clock(9.0)
	_check(sky.weather == "rain" and sky.rain_intensity > 0.0
		and is_equal_approx(main.world_clock.rain_remaining, 1.0), "回到森林第 29 秒還在下雨")
	main._advance_world_clock(1.0)
	_check(is_zero_approx(main.world_clock.rain_remaining) and sky.weather == "clear", "第 30 秒恢復自然晴天")


func _check_season_change() -> void:
	main._advance_world_clock(DAY_SECONDS / 2.0 - main.world_clock.elapsed)
	_check(is_zero_approx(main.world_clock.hour()) and sky.current == "night", "24 分鐘抵達午夜")
	main._advance_world_clock(DAY_SECONDS / 2.0)
	_check(is_equal_approx(main.world_clock.hour(), 12.0) and sky.current == "day", "48 分鐘回到正午")
	main._advance_world_clock(SEASON_SECONDS - 1.0 - main.world_clock.elapsed)
	_check(main.world_clock.season() == "summer", "第 144 分鐘前一秒仍為夏季")
	var forest: GameWorld = main.world
	var combat: SpellRuntime = main.spell_runtime
	var enemy := combat.enemies[0]
	enemy.combat_state.health -= 7.0
	var health := enemy.combat_state.health
	combat.toggle_turret()
	main._place_player(Vector2(14, -1.9))
	var position := player.position
	_mix_mist()
	player.cast_queue(Vector3.RIGHT)
	player.queue.add(Elements.Type.FIRE)
	_check(combat.is_in_mist(position), "換季前已施放腳下霧區")
	main._advance_world_clock(1.0)
	_check(main.world_clock.season() == "autumn" and main.current_season == "summer"
		and main.world == forest and main.world.def.season == "summer", "日曆已入秋，戰鬥中的森林維持夏季")
	_check(main.spell_runtime == combat and is_instance_valid(enemy) and enemy.combat_state.health == health
		and combat.turret_mode == Elements.Type.FIRE and combat.is_in_mist(position), "受傷敵人、訓練砲台和霧區原地保留")
	_check(player.position == position and player.queue.slots == [Elements.Type.FIRE], "不中斷走位及已排好的元素")
	main.switch_scene("market")
	_check(main.current_season == "autumn" and main.world.def.season == "autumn"
		and main.world.def.grass_atlas == "grass_tuft_autumn", "進入市集才換成秋草")
	_check(not is_instance_valid(combat) and player.queue.slots == [Elements.Type.FIRE], "換區清除舊戰鬥並保留玩家佇列")


func _check_bridge() -> void:
	# 先在秋季靠近橋頭，讓遊戲預載廣場。跨季後過橋不能誤用秋季預載。
	main._place_player(main.world.def.interactions.go_plaza)
	await process_frame
	await process_frame
	main._advance_world_clock(2.0 * SEASON_SECONDS - main.world_clock.elapsed)
	player.queue.clear()
	var uses: int = player.knowledge.mastery_progress("rain").current
	var raining := sky.weather == "rain"
	_cast_rain()
	main._advance_world_clock(4.0)
	_check(player.knowledge.mastery_progress("rain").current == uses + (0 if raining else 1),
		"只有從晴天引雨才增加熟練")
	_check(main.world_clock.season() == "winter" and main.current_season == "autumn"
		and sky.weather == "rain" and sky.rain_intensity > 0.0 and not sky.is_snowing(), "尚未過橋，秋季市集仍降雨")
	var error := await AdventureRoute.cross_exit(main, "go_plaza")
	_check(error.is_empty() and main.world.def.id == "plaza" and main.current_season == "winter"
		and main.world.def.season == "winter" and main.world.def.ground.base == "snow", "過橋抵達冬季廣場 " + error)
	_check(main.world_clock.rain_remaining > 0.0 and sky.is_snowing() and sky.snow_intensity > 0.0
		and is_zero_approx(sky.rain_intensity), "同一場法術雨過橋後轉雪")
	main._advance_world_clock(main.world_clock.rain_remaining)
	_check(sky.weather == main.world_clock.natural_weather, "法術結束後回到當下的自然天氣")


func _check_natural_rain() -> void:
	main._advance_world_clock(3.0 * SEASON_SECONDS - main.world_clock.elapsed)
	main.switch_scene("village")
	_check(main.world.def.season == "spring" and not sky.is_snowing(), "春季回村，降水不再轉雪")
	# 在自然雨快停時施法，區分「回到當下的天氣」與「恢復施法前的雨」。
	for i in 16:
		var until_change: float = main.world_clock.export_data().next_change - main.world_clock.elapsed
		if main.world_clock.natural_weather != "rain" or until_change <= 10.0:
			main._advance_world_clock(until_change)
			continue
		main._advance_world_clock(until_change - 10.0)
		var uses: int = player.knowledge.mastery_progress("rain").current
		_cast_rain()
		_check(player.knowledge.mastery_progress("rain").current == uses, "自然降雨中施法不重複算熟練")
		main._advance_world_clock(15.0)
		_check(sky.weather == "rain" and is_equal_approx(main.world_clock.rain_remaining, 15.0),
			"自然天氣進入下一段仍由法術引雨")
		main._advance_world_clock(15.0)
		if main.world_clock.natural_weather == "clear":
			_check(sky.weather == "clear", "自然雨在法術期間已停，法術結束後放晴")
			return
	_check(false, "固定種子未觀察到自然雨轉晴")
