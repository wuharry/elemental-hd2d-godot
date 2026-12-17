extends SceneTree
## 用真實操作結果與播放器驗收，避免只測檔名或配方。

const E := Elements.Type
const MageAudio := preload("res://src/world/mage_audio.gd")
var passed := 0
var failed := 0
var player := Player.new()


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label)


func _run() -> void:
	root.add_child(player)
	player.set_physics_process(false)
	var sound := MageAudio.new()
	root.add_child(sound)
	sound.setup(player)
	var queue := player.queue
	player.begin_element_hold("cancel", 0)
	player.finish_element_hold("cancel", true)
	check(sound._cues.is_empty(), "取消觸控不入列、不發聲")
	for e: int in Elements.SELECTABLE:
		queue.add(e)
		var last: AudioStreamPlayer = sound._cues.back()
		check(last.playing and last.stream == MageAudio.PICKS[e], "七種選取音 " + Elements.display_name(e))
		queue.clear()
	for i in 4:
		player.begin_element_hold("water", 0)
		player.finish_element_hold("water")
		check(is_equal_approx(sound._cues.back().pitch_scale, MageAudio.STEPS[i]), "重複選水音高隨格數遞增")
	queue.add(E.FIRE)
	check(sound._cues.back().stream == MageAudio.REJECT and queue.is_full(), "滿格不播新增音")
	queue.clear()
	queue.add(E.WATER)
	queue.add(E.LIGHTNING)
	queue.fuse_last_two()
	check(sound._cues.back().stream == MageAudio.REJECT and queue.slots.size() == 2, "相剋融合失敗")
	for product: int in Elements.FUSED_ICON_ORDER:
		queue.clear()
		for ingredient: int in Elements.INFO[product].ingredients:
			queue.add(ingredient)
		queue.fuse_last_two()
		check(sound._cues[-2].stream == MageAudio.FUSE and queue.slots == [product], "融合 " + Elements.display_name(product))
	player.begin_element_hold("shield", 1)
	player._tick_element_holds(player.shield_hold_seconds)
	var voice: AudioStreamPlayer = sound._cues.back()
	player.finish_element_hold("shield")
	check(sound._cues[-2].stream == MageAudio.WARD and sound._cues.back() == voice, "開盾後放手沒有重播")
	check(sound.get_child_count() == 4, "連續組招聲道數固定")
	player.set_physical_enabled(true)
	check(not voice.playing, "切換職業停止魔法殘音")
	sound.free()
	check(queue.added.get_connections().is_empty(), "過圖釋放組招連線")
	player.free()
	print("Mage audio: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
