extends SceneTree
## godot --headless --path . --script res://tests/world_clock_test.gd

const Clock := preload("res://src/world/world_clock.gd")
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
	var clock := Clock.new(42)
	_check(clock.hour() == 12.0 and clock.weather == "clear" and clock.season() == "summer", "夏季正午晴天")
	for point: Array in [[14, 19, "dusk"], [20, 22, "night"], [34, 5, "morning"], [42, 9, "day"], [48, 12, "day"]]:
		clock.advance(point[0] * 60 - clock.elapsed)
		_check(clock.hour() == point[1] and TimeOfDay.period_at(clock.hour()) == point[2], "遊玩 %d 分鐘" % point[0])
	_check(is_equal_approx(clock.season_progress(), 1.0 / 3.0), "一天等於三分之一季")
	clock.advance(96 * 60)
	for name: String in ["autumn", "winter", "spring", "summer"]:
		_check(clock.season() == name and is_zero_approx(clock.season_progress()), "換季 " + name)
		clock.advance(144 * 60)
	_check_weather()
	_check_magic()
	_check_profile()
	print("World clock: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _check_weather() -> void:
	var clock := Clock.new(74)
	var seasons := {}
	var durations_ok := true
	var intensity_ok := true
	var wet := 0
	var longest := 0
	for i in 400:
		var duration: float = clock.export_data().next_change - clock.elapsed
		durations_ok = durations_ok and duration >= 240 and duration <= 480
		if clock.weather == "rain":
			seasons[clock.season()] = true
			wet += 1
			longest = maxi(longest, wet)
			if clock.season() == "spring":
				intensity_ok = intensity_ok and clock.strength >= 0.45 and clock.strength <= 0.65
			if clock.season() == "summer":
				intensity_ok = intensity_ok and clock.strength >= 0.85 and clock.strength <= 1.0
		else:
			wet = 0
		clock.advance(duration)
	_check(durations_ok, "每段天氣維持 4–8 分鐘")
	_check(seasons.size() == 4 and intensity_ok, "四季都有降水，春雨較細、夏雨較強")
	_check(longest == 2, "連續兩段雨後放晴")
	var jump := Clock.new(74)
	jump.advance(clock.elapsed)
	_check(jump.export_data() == clock.export_data(), "跨多段天氣與逐段演進結果相同")


func _check_magic() -> void:
	var clock := Clock.new(42)
	clock.cast_rain()
	clock.advance(25.0)
	clock.cast_rain()
	_check(clock.rain_remaining == 30.0 and clock.strength == 1.0, "重施刷新至 30 秒")
	for i in 1800:
		clock.advance(1.0 / 60.0)
	_check(clock.rain_remaining == 0.0 and clock.weather == "clear", "第 1800 幀結束")
	for i in 16:
		clock.advance(clock.export_data().next_change - clock.elapsed - 5)
		clock.cast_rain()
		clock.advance(30)
		if clock.natural_weather == "rain":
			break
	_check(clock.natural_weather == "rain" and clock.weather == "rain" and clock.strength < 1.0,
		"法術期間自然降雨開始，結束後接回自然雨勢")


func _check_profile() -> void:
	var path := "user://cycle_test_%s.json" % OS.get_process_id()
	var player := Player.new()
	root.add_child(player)
	var clock := Clock.new(0xffffffff)
	_check(MageProfile.choose_job(player, false, path, clock) == OK, "首次選職寫入時鐘")
	clock.advance(28000.375)
	clock.cast_rain()
	clock.advance(8.0625)
	_check(MageProfile.save(player, path, clock) == OK, "春季降雨途中存檔")
	var restored := Clock.new(123)
	var other := Player.new()
	root.add_child(other)
	_check(MageProfile.restore(other, path, restored) and other.job_locked, "讀回角色與時鐘")
	_check(restored.export_data() == clock.export_data(), "離線不走時，天氣、種子、法術剩餘時間不變")
	for seconds in [22, 350, 800, 18000]:
		clock.advance(seconds)
		restored.advance(seconds)
		_check(restored.export_data() == clock.export_data(), "讀檔後繼續 %d 秒不重抽天氣" % seconds)
	var snapshot := restored.export_data()
	for key: String in ["elapsed", "seed", "period", "next_change", "strength", "wet_periods", "rain_remaining"]:
		var bad := snapshot.duplicate()
		bad[key] = 0.0 if key == "next_change" else -1.0
		_check(not restored.restore(bad) and restored.export_data() == snapshot, "拒收損壞時鐘 " + key)
	_check(MageProfile.save(player, path) == OK, "寫入沒有時鐘的舊版存檔")
	var legacy := Clock.new(11)
	_check(MageProfile.restore(other, path, legacy) and legacy.elapsed == 0 and legacy.weather == "clear", "舊版角色仍能從夏日正午出發")
	player.free()
	other.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
