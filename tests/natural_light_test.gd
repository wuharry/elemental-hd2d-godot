extends SceneTree
## godot --headless --path . --script res://tests/natural_light_test.gd

var passed := 0
var failed := 0
var sky := TimeOfDay.new()
var lamp := OmniLight3D.new()
var rain := GPUParticles3D.new()
var snow := GPUParticles3D.new()
var period_events: Array[String] = []
var weather_events: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label)


func _run() -> void:
	lamp.set_meta("base_energy", 1.0)
	lamp.add_to_group("warm_lights")
	rain.add_to_group("rain_only")
	snow.add_to_group("snow_only")
	for effect in [lamp, rain, snow]:
		sky.add_child(effect)
	Mats.window(0)
	root.add_child(sky)
	sky.apply_scene(Scenes.make("village"))
	sky.changed.connect(period_events.append)
	sky.weather_changed.connect(weather_events.append)
	_check_daylight()
	_check_weather()
	_check_fog()
	sky.free()
	Mats.reset()
	print("natural light: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _check_daylight() -> void:
	sky.sync_cycle(12.0, "clear", 0.0, true)
	_check(sky.cycle_active and sky.current == "day" and not lamp.visible
		and is_equal_approx(sky.sun.light_energy, TimeOfDay.PRESETS.day.sun_energy), "正午使用原有晝色")
	sky.sync_cycle(16.0, "clear", 0.0)
	var east := deg_to_rad(TimeOfDay.PRESETS.day.sun_yaw)
	var west := deg_to_rad(TimeOfDay.PRESETS.dusk.sun_yaw)
	_check(is_zero_approx(angle_difference(sky.sun.rotation.y, lerp_angle(east, west, 0.5)))
		and sky.sun.rotation.is_equal_approx(sky.reflection_sun.rotation), "下午太陽取短弧，反射光方向同步")
	_check(sky.cycle_from == "day" and sky.cycle_to == "dusk" and is_equal_approx(sky.cycle_weight, 0.5)
		and not lamp.visible, "環境音沿用天色權重，路燈等到日落前才亮")
	sky.sync_cycle(19.0, "clear", 0.0)
	_check(lamp.visible and lamp.light_energy < TimeOfDay.PRESETS.dusk.lamps
		and Mats.window_mats[0].emission_energy_multiplier > 0.0, "窗燈與路燈逐漸點亮")
	sky.sync_cycle(22.0, "clear", 0.0)
	sky.sync_cycle(0.0, "clear", 0.0)
	_check(is_equal_approx(sky.sun.light_energy, TimeOfDay.PRESETS.night.sun_energy)
		and sky.env.ambient_light_color.is_equal_approx(TimeOfDay.PRESETS.night.ambient_color), "午夜維持原有夜色")
	for hour: float in [5.0, 6.5, 8.9, 9.0, 10.0]:
		sky.sync_cycle(hour, "clear", 0.0)
	_check(period_events == ["dusk", "night", "morning", "day"] and weather_events.is_empty(),
		"只有越過時段分界才發出訊號")
	for hour: float in [5, 9, 19, 22, 24]:
		sky.sync_cycle(hour - 0.0001, "clear", 0.0, true)
		var before := sky.sun.light_energy
		var ambient := sky.env.ambient_light_color
		sky.sync_cycle(hour, "clear", 0.0, true)
		_check(absf(before - sky.sun.light_energy) < 0.001 and absf(ambient.r - sky.env.ambient_light_color.r) < 0.001,
			"%02d 時日光與環境色連續" % hour)


func _check_weather() -> void:
	sky.sync_cycle(12.0, "clear", 0.0, true)
	var energy := sky.sun.light_energy
	sky.sync_cycle(12.0, "rain", 1.0, false, 0.8)
	_check(sky.sun.light_energy < energy and not rain.emitting and sky.rain_wetness == 0.0, "先收暗天色")
	sky.sync_cycle(12.0, "rain", 1.0, false, 1.0)
	var intensity := sky.rain_intensity
	_check(rain.emitting and intensity > sky.rain_wetness and intensity < 1.0, "雨絲出現，地面開始潮濕")
	sky.apply_scene(Scenes.make("forest"))
	sky.sync_cycle(12.0, "rain", 1.0, false, 0.0)
	_check(sky.cycle_active and sky.rain_intensity == intensity, "換區與暫停不重播降雨")
	sky.sync_cycle(12.1, "rain", 1.0, false, 6.0)
	_check(sky.rain_intensity == 1.0 and sky.rain_wetness == 1.0 and rain.amount_ratio == 1.0, "大雨與積水")
	sky.sync_cycle(12.2, "rain", 0.55, false, 10.0)
	_check(is_equal_approx(rain.amount_ratio, 0.55) and is_equal_approx(sky.rain_intensity, 0.55),
		"細雨粒子密度跟隨降雨強度")
	sky.apply_scene(Scenes.make("dungeon"))
	_check(sky.weather == "rain" and not rain.emitting and sky.rain_intensity == 0.0 and sky.rain_wetness == 0.0,
		"洞內乾燥，天氣仍在外面延續")
	sky.apply_scene(Scenes.make("village", "winter"))
	_check(sky.is_snowing() and snow.emitting and is_equal_approx(snow.amount_ratio, 0.55)
		and sky.rain_intensity == 0.0 and sky.rain_wetness == 0.0, "冬季降雪不積水")
	sky.apply_scene(Scenes.make("market"))
	_check(rain.emitting and not snow.emitting and is_equal_approx(sky.rain_wetness, 0.55), "出洞接回原有雨勢")
	sky.sync_cycle(12.3, "clear", 0.0, false, 2.0)
	_check(not rain.emitting and sky.rain_wetness > 0.0, "雨歇後水光仍在")
	sky.sync_cycle(12.5, "clear", 0.0, false, 16.0)
	_check(sky.rain_wetness == 0.0 and weather_events == ["rain", "clear"], "地面漸乾，天氣只通知兩次")
	sky.set_weather("rain", true)
	_check(not sky.cycle_active and rain.emitting and rain.amount_ratio == 1.0, "手動天氣沿用全量粒子")
	sky.sync_cycle(6.5, "clear", 0.0, true)
	sky.set_time("day")
	sky._process(sky.transition_time)
	_check(not sky.cycle_active and sky.current == "day" and not lamp.visible, "手動時段仍能正常過渡")


func _check_fog() -> void:
	sky.apply_scene(Scenes.make("forest"))
	var safe := true
	for i in range(24, 50):
		for strength: float in [0, 0.05, 0.25, 0.55, 1]:
			sky.sync_cycle(i / 6.0, "rain", strength, true)
			if lamp.visible and sky._now.vol_density > 0.02:
				safe = false
	_check(safe, "森林黎明霧濃時，晴雨交疊仍符合亮燈霧量上限")
