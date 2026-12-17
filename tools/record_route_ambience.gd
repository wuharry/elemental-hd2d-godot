extends SceneTree
## 錄下環境音獨奏。用真實的 SceneDef 和播放器，沿路線移動取樣點，略過建圖等待。
## godot --headless --path . --script res://tools/record_route_ambience.gd

const Mixer := preload("res://src/world/route_ambience.gd")
const OUTPUT := "res://test_output/route_ambience.wav"
var mixer := Mixer.new()


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.max_fps = 60
	root.add_child(mixer)
	var recorder := AudioEffectRecord.new()
	var slot := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, recorder)
	recorder.set_recording_active(true)
	# 市集東門 → 水車 → 吊橋 → 洞穴水池 → 地下水道。
	await _walk("market", Vector2(12, -1), Vector2(23.6, -1), 2.0)
	await _walk("dye_quay", Vector2(-18, 0), Vector2.ZERO, 3.0)
	await _walk("dye_quay", Vector2.ZERO, Vector2.ZERO, 3.5)
	await _walk("dye_quay", Vector2.ZERO, Vector2(20.6, 0), 3.0)
	await _walk("wind_gorge", Vector2(-19, 0), Vector2.ZERO, 3.0)
	await _walk("wind_gorge", Vector2.ZERO, Vector2(21.6, 0), 5.5)
	await _walk("root_hollow", Vector2(-13, 0), Vector2.ZERO, 2.5)
	await _walk("root_hollow", Vector2.ZERO, Vector2.ZERO, 3.5)
	await _walk("root_hollow", Vector2.ZERO, Vector2(10.5, -2), 1.5)
	await _walk("root_hollow", Vector2(10.5, -2), Vector2(10.5, -11.6), 1.5)
	await _walk("sewer", Vector2(-8, 3.2), Vector2(-6, -5.55), 2.0)
	await _walk("village", Vector2.ZERO, Vector2.ZERO, 2.5)
	recorder.set_recording_active(false)
	var take := recorder.get_recording()
	AudioServer.remove_bus_effect(0, slot)
	if not take or take.get_length() < 30:
		push_error("未錄到完整路線，請檢查音訊驅動")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT.get_base_dir()))
	var result := take.save_to_wav(ProjectSettings.globalize_path(OUTPUT))
	print("Recorded %.2f s, %s" % [take.get_length(), OUTPUT])
	quit(result)


func _walk(id: String, a: Vector2, b: Vector2, seconds: float) -> void:
	var scene := Scenes.make(id)
	var elapsed := 0.0
	while elapsed < seconds:
		await process_frame
		var dt := root.get_process_delta_time()
		elapsed += dt
		var p := a.lerp(b, minf(1.0, elapsed / seconds))
		mixer.update_mix(scene, Vector3(p.x, 0, p.y), dt)
