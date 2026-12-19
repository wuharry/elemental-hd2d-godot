extends SceneTree
## godot --path . --script res://tools/capture_cycle.gd
## 同一場遊戲沿時間軸取樣。固定種子，不指定天氣、不讀寫玩家存檔。

const Clock := preload("res://src/world/world_clock.gd")
const SAMPLES := {
	"summer_noon": 0, "summer_dusk": 960, "summer_night": 1320,
	"summer_dawn": 2220, "summer_leaves": 8160, "autumn_dusk": 9600,
	"winter_snow": 17520, "spring_rain": 28140,
}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("自然循環截圖需要開視窗")
		quit(2)
		return
	Engine.max_fps = 60
	var dir := ProjectSettings.globalize_path("res://test_output")
	DirAccess.make_dir_recursive_absolute(dir)
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	var clock := Clock.new(74)
	main.world_clock = clock
	root.add_child(main)
	main.player.accept_keyboard = false
	if main.hud:
		main.hud.hide()
	var sky: TimeOfDay = main.time_of_day
	var recorder := AudioEffectRecord.new()
	var slot := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, recorder)
	recorder.set_recording_active(true)
	for label: String in SAMPLES:
		clock.advance(SAMPLES[label] - clock.elapsed)
		sky.sync_cycle(clock.hour(), clock.weather, clock.strength, true)
		if main.current_season != clock.season():
			main.switch_scene("market")
			main.switch_scene("village")
		main.world.set_season_progress(clock.season_progress())
		await create_timer(2.5).timeout
		print("%s  hour=%.2f rain=%.2f snow=%.2f" % [label, clock.hour(), sky.rain_intensity, sky.snow_intensity])
		if not main._save_capture(dir.path_join("cycle_%s.png" % label)):
			return
	recorder.set_recording_active(false)
	var take := recorder.get_recording()
	AudioServer.remove_bus_effect(0, slot)
	if not take or take.get_length() < 15:
		push_error("未錄到完整循環")
		quit(1)
		return
	print("Recorded %.2f s" % take.get_length())
	quit(take.save_to_wav(dir.path_join("cycle_mix.wav")))
