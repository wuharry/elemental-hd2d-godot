extends SceneTree
## godot --headless --path . --script res://tests/route_ambience_test.gd

const Mixer := preload("res://src/world/route_ambience.gd")
const ROUTE := ["market", "dye_quay", "wind_gorge", "root_hollow", "sewer"]
var mixer := Mixer.new()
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
	root.add_child(mixer)
	for key: String in Mixer.CLIPS:
		var clip: AudioStreamOggVorbis = Mixer.CLIPS[key]
		_check(clip.loop and clip.loop_offset == 0 and clip.get_length() >= 30, key + " 整段循環")
	await _check_loop_playback()
	for i in range(1, ROUTE.size()):
		var a := Scenes.make(ROUTE[i - 1])
		var b := Scenes.make(ROUTE[i])
		_check_gate(a, b)
		_check_gate(b, a)

	var quay := Scenes.make("dye_quay")
	var gorge := Scenes.make("wind_gorge")
	var cave := Scenes.make("root_hollow")
	_check(mixer._levels(quay, Vector2.ZERO).wheel > mixer._levels(quay, Vector2(0, 9)).wheel, "南橋離水車較遠")
	_check(mixer._levels(gorge, Vector2.ZERO).wind > mixer._levels(gorge, Vector2(-16, 4)).wind, "吊橋比岩岸迎風")
	_check(mixer._levels(cave, Vector2.ZERO).drips > mixer._levels(cave, Vector2(11, 1)).drips, "水池比石路清晰")
	_check(mixer._levels(Scenes.make("market"), Vector2.ZERO).is_empty(), "市集中心沒有遠處水車聲")
	_check(mixer._levels(Scenes.make("sewer"), Vector2(6, -5)).is_empty(), "舊水閘遠離花門")

	_settle(quay, Vector3.ZERO)
	await process_frame
	var wheel: AudioStreamPlayer = mixer._voices.wheel
	var water: AudioStreamPlayer = mixer._voices.water
	_check(wheel.playing and water.playing, "水車與溪水獨立播放")
	mixer.update_mix(Scenes.make("dye_quay", "winter"), Vector3.ZERO, 0.1)
	_check(mixer._voices.wheel == wheel and mixer._voices.water == water, "原地換季保留播放器")
	var before := wheel.volume_linear
	mixer.update_mix(gorge, Vector3.ZERO, 1.0)
	_check(wheel.volume_linear < before and wheel.volume_linear > 0.8 * before, "長幀後水車仍淡出")
	_check(mixer._voices.water == water and mixer._voices.wind.playing, "風聲接入時水流延續")
	mixer.update_mix(quay, Vector3.ZERO, 0.05)
	_check(mixer._voices.wheel == wheel and mixer.get_child_count() == 3, "快速折返不重疊播放")
	_settle(cave, Vector3.ZERO)
	await process_frame
	_check(mixer._voices.size() == 2 and mixer._voices.has("air") and mixer._voices.has("drips"), "根窟中央只留回聲與水滴")
	_settle(Scenes.make("village"), Vector3.ZERO)
	# 淡出用模擬幀加速，音訊執行緒仍需幾個實際混音週期釋放最後兩段 Ogg。
	await create_timer(0.25).timeout
	_check(mixer._voices.is_empty() and mixer.get_child_count() == 0, "離開環線後釋放全部聲道")
	print("route ambience: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _check_gate(a: SceneDef, b: SceneDef) -> void:
	var door: Vector2 = a.interactions["go_" + b.id]
	var back := "go_" + a.id
	var landing: Vector2 = b.interactions[back]
	var direction: Vector2 = b.entry_directions.get(back, landing.direction_to(Vector2(b.player_start.x, b.player_start.z)))
	var outgoing := mixer._levels(a, door)
	var incoming := mixer._levels(b, landing + direction.normalized() * 2.65)
	var audible := false
	for key: String in Mixer.CLIPS:
		if not is_equal_approx(outgoing.get(key, 0.0), incoming.get(key, 0.0)):
			_check(false, a.id + " → " + b.id + " 門兩側聲音不一致 " + key)
			return
		if outgoing.get(key, 0.0) > 0.0:
			audible = true
	_check(audible, a.id + " → " + b.id + " 過門不斷音")


func _check_loop_playback() -> void:
	var players: Array[AudioStreamPlayer] = []
	for key: String in Mixer.CLIPS:
		var channel := AudioStreamPlayer.new()
		channel.stream = Mixer.CLIPS[key]
		channel.volume_db = -50
		root.add_child(channel)
		players.append(channel)
		channel.play(channel.stream.get_length() - 0.12)
	await create_timer(0.55).timeout
	for channel in players:
		_check(channel.playing and channel.get_playback_position() < 2.0, channel.stream.resource_path + " 跨尾續播")
		channel.queue_free()


func _settle(scene: SceneDef, at: Vector3) -> void:
	for i in 240:
		mixer.update_mix(scene, at, 1.0 / 60.0)
