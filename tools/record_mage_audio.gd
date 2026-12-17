extends SceneTree
## 森林靶場，錄下實際主輸出與鳥鳴。以 --script 執行，不讀寫玩家存檔。
## godot --headless --path . --script res://tools/record_mage_audio.gd -- --dev --scene=forest

const E := Elements.Type
const OUTPUT := "res://test_output/mage_combat.wav"
var player: Player


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.max_fps = 60
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.switch_scene("forest")
	player = main.player
	player.accept_keyboard = false
	var runtime: SpellRuntime = main.spell_runtime
	runtime.sounds.enabled = true
	if not main.ambience:
		main.ambience = preload("res://src/world/route_ambience.gd").new()
		main.add_child(main.ambience)
	var wood := runtime.targets[0].global_position + Vector3.BACK * 3.6
	player.position = wood
	main.rig.global_position = wood + main.rig.look_offset
	await create_timer(1.5).timeout
	var recorder := AudioEffectRecord.new()
	var slot := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, recorder)
	recorder.set_recording_active(true)
	await create_timer(0.4).timeout
	await _cast([E.WATER])
	await _cast([E.ICE])
	await _cast([E.FIRE])
	await _cast([E.WATER, E.ICE])
	await _cast([E.WATER, E.ICE], true, Vector3.LEFT)
	player.position = runtime.targets[2].global_position + Vector3.BACK * 2.75
	await _cast([E.LIGHTNING])
	await _cast([E.ARCANE])
	player.position = runtime.targets[1].global_position + Vector3.BACK * 3.6
	await _cast([E.EARTH])
	await _cast([E.WATER, E.FIRE], true)
	player.combat_state.health -= 15
	await _cast([E.LIFE])
	await _cast([E.FIRE], false, Vector3.BACK)
	await create_timer(0.5).timeout
	recorder.set_recording_active(false)
	var take := recorder.get_recording()
	AudioServer.remove_bus_effect(0, slot)
	main.free()
	await create_timer(0.35).timeout
	if not take or take.get_length() < 13.0:
		push_error("未錄到完整靶場試聽")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT.get_base_dir()))
	var result := take.save_to_wav(ProjectSettings.globalize_path(OUTPUT))
	print("錄音 %.2f 秒，%s" % [take.get_length(), OUTPUT])
	quit(result)


func _cast(elements: Array[int], fuse := false, direction := Vector3.FORWARD) -> void:
	for e in elements:
		player.queue.add(e)
		await create_timer(0.22).timeout
	if fuse:
		player.queue.fuse_last_two()
		await create_timer(0.36).timeout
	player.cast_queue(direction)
	await create_timer(1.18).timeout
