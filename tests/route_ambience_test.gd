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
	_check_nature()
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
	await process_frame
	_check(mixer._voices.has("birds") and not mixer._voices.has("drips"), "村井出口接回鳥鳴")
	_settle(Scenes.make("dungeon"), Vector3.ZERO)
	# 淡出用模擬幀加速，音訊執行緒仍需幾個實際混音週期釋放最後兩段 Ogg。
	await create_timer(0.25).timeout
	_check(mixer._voices.is_empty() and mixer.get_child_count() == 0, "離開有環境音的區域後釋放全部聲道")
	print("route ambience: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _check_nature() -> void:
	var village := Scenes.make("village")
	var forest := Scenes.make("forest")
	var falls := Scenes.make("falls")
	_check_gate(forest, falls)
	_check_gate(falls, forest)
	var portal := mixer._levels(village, village.interactions.to_altar)
	_check(portal == mixer._levels(forest, forest.element_altars[Elements.Type.EARTH]), "西門至土祭壇銜接")
	_check(portal == mixer._levels(forest, forest.interactions.to_village), "祭壇回西門銜接")
	_check(mixer._levels(village, Vector2(-3, 2)).water > mixer._levels(village, Vector2(18, 0)).water, "噴泉水聲衰減")
	_check(mixer._levels(forest, Vector2(-2, 0)).water > mixer._levels(forest, Vector2(-24, 0)).water, "河道旁有溪流")
	_check(mixer._levels(forest, Vector2(-10, -20)).roar > mixer._levels(forest, Vector2.ZERO).roar, "北崖小瀑布")
	_check(mixer._levels(falls, Vector2(-5, -9)).roar > mixer._levels(falls, Vector2(0, 10)).roar, "瀑谷下游降低瀑聲")

	var sky := TimeOfDay.new()
	root.add_child(sky)
	for id: String in ["village", "forest", "falls"]:
		var spot := Vector2.ZERO
		var spring := Scenes.make(id, "spring")
		var summer := Scenes.make(id, "summer")
		var autumn := Scenes.make(id, "autumn")
		var winter := Scenes.make(id, "winter")
		sky.apply_scene(spring)
		sky.set_weather("clear", true)
		sky.set_time("morning", true)
		var dawn := mixer._levels(spring, spot, sky)
		_check(dawn.birds > mixer._levels(autumn, spot, sky).birds and dawn.crickets == 0, id + " 春晨鳥鳴")
		_check(mixer._levels(autumn, spot, sky).leaves > dawn.leaves, id + " 秋季樹葉聲增加")
		sky.apply_scene(summer)
		sky.set_time("night", true)
		var night := mixer._levels(summer, spot, sky)
		_check(night.birds == 0 and night.crickets > 0, id + " 夏夜蟲鳴取代鳥鳴")
		sky.set_weather("rain")
		sky._process(sky.transition_time * 0.5)
		var midway := mixer._levels(summer, spot, sky)
		_check(midway.rain > 0 and midway.rain < 1 and midway.crickets > 0 and midway.crickets < night.crickets,
			id + " 雨勢與蟲鳴漸變")
		sky.set_weather("rain", true)
		var wet := mixer._levels(summer, spot, sky)
		_check(wet.rain == 1.0 and wet.crickets == 0, id + " 雨夜")
		sky.apply_scene(winter)
		var snow := mixer._levels(winter, spot, sky)
		_check(sky.is_snowing() and snow.rain == 0 and snow.wind > wet.wind and snow.crickets == 0, id + " 冬雪無雨聲")
		sky.set_weather("clear", true)
		var clear := mixer._levels(winter, spot, sky)
		_check(clear.wind < snow.wind and clear.leaves < dawn.leaves and clear.crickets == 0, id + " 雪停後風聲減弱")
	sky.free()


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
