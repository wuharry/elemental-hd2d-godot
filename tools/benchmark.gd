extends SceneTree
## 固定路線的效能基準。必須開視窗、視窗在前景時跑；--headless 沒有畫面。
##
##   godot --path . --script res://tools/benchmark.gd
##   godot --path . --rendering-method mobile --script res://tools/benchmark.gd
##   BENCH_LABEL=after BENCH_COMPARE=test_output/benchmark/forward_plus.json godot --path . --script res://tools/benchmark.gd
##   BENCH_ONLY=forest,snow godot --path . --script res://tools/benchmark.gd  # 只補跑名稱含這些字的情境，併回同標籤的結果
##
## 每個情境（場景 × 時段 × 天氣）依序跑三段：站著不動、繞圈走、連續施法。
## 量的是相鄰兩次 frame_post_draw 的間隔（實際畫出一幀的時間），垂直同步與幀率上限都關掉。
## 結果印成表格並寫到 test_output/benchmark/<label>.json（BENCH_LABEL，預設是算繪方式）；BENCH_COMPARE 會列出與另一份結果的差距。
## 這是相對比較用的基準：同一台機器、同一視窗大小下的前後對照才有意義，不能換算成手機幀率。

const CASES := [
	{"id": "village_day", "scene": "village", "time": "day"},
	{"id": "village_night", "scene": "village", "time": "night"},
	{"id": "village_rain_night", "scene": "village", "time": "night", "weather": "rain"},
	{"id": "village_snow_day", "scene": "village", "time": "day", "weather": "rain", "season": "winter"},
	{"id": "forest_day", "scene": "forest", "time": "day"},
	{"id": "forest_night", "scene": "forest", "time": "night"},
	{"id": "snow_day", "scene": "snow", "time": "day"},
	{"id": "dungeon_night", "scene": "dungeon", "time": "night"},
]
const SEGMENTS := ["idle", "walk", "combat"]
const WARMUP_SECONDS := 2.0
const SEGMENT_SECONDS := 4.0
const WALK_RADIUS := 5.0
const WALK_SPEED := 4.0
const CAST_INTERVAL := 0.45
## 連續施法的輪替：火球、水扇、閃電、熔岩池、冰扇、奧術束，涵蓋飛行物、扇形、光束與地面場。
const CASTS := [
	[Elements.Type.FIRE], [Elements.Type.WATER], [Elements.Type.LIGHTNING],
	[Elements.Type.FIRE, Elements.Type.EARTH], [Elements.Type.ICE], [Elements.Type.ARCANE],
]

var _main: Node
var _player: Player
var _stamps := PackedInt64Array()
var _recording := false
var _label := ""
var _compare := ""
var _only := ""
var _results := {}


func _initialize() -> void:
	_run.call_deferred()


func _on_post_draw() -> void:
	if _recording:
		_stamps.append(Time.get_ticks_usec())


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Benchmark needs a rendered window; remove --headless")
		quit(2)
		return
	# 主場景會拒絕不認識的啟動參數，所以設定走環境變數。
	_label = OS.get_environment("BENCH_LABEL")
	_compare = OS.get_environment("BENCH_COMPARE")
	_only = OS.get_environment("BENCH_ONLY")
	var method := RenderingServer.get_current_rendering_method()
	if _label.is_empty():
		_label = method
	if _label.is_empty() or not _label.is_valid_filename():
		printerr("Invalid BENCH_LABEL")
		quit(2)
		return
	# BENCH_SIZE=800x450 可改視窗大小：幀時間跟著像素數變，代表瓶頸在 GPU 填色而不是 CPU。
	var wanted := OS.get_environment("BENCH_SIZE").split("x")
	if wanted.size() == 2 and wanted[0].is_valid_int() and wanted[1].is_valid_int():
		DisplayServer.window_set_size(Vector2i(int(wanted[0]), int(wanted[1])))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.frame_post_draw.connect(_on_post_draw)
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	_player = _main.get("player")
	await _wait(1.0)
	var size := root.size
	print("benchmark: %s · %s · %dx%d · %s" % [method, RenderingServer.get_video_adapter_name(), size.x, size.y, OS.get_name()])
	var unfocused := 0
	for case: Dictionary in CASES:
		if not _only.is_empty() and not _wanted(case["id"]):
			continue
		DisplayServer.window_move_to_foreground()
		await _setup(case)
		for segment: String in SEGMENTS:
			# 視窗被切到背景時 macOS 會把繪圖鎖在螢幕更新率；拉回前景重量，最多四次。
			var result := {}
			var focused := false
			for attempt in 4:
				if not DisplayServer.window_is_focused():
					DisplayServer.window_move_to_foreground()
					await _wait(0.4)
				focused = DisplayServer.window_is_focused()
				result = await _measure(segment)
				focused = focused and DisplayServer.window_is_focused() and not _locked(result)
				if focused:
					break
			if not focused:
				unfocused += 1
			result["focused"] = focused
			_results["%s/%s" % [case["id"], segment]] = result
	var report := {
		"label": _label, "method": method, "adapter": RenderingServer.get_video_adapter_name(),
		"size": [size.x, size.y], "os": OS.get_name(), "unfocused_segments": unfocused, "results": _results,
	}
	var dir := "res://test_output/benchmark"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	# 只補跑部分情境時，併回同一個標籤先前的結果，不把其他情境洗掉。
	if not _only.is_empty():
		var existing := "%s/%s.json" % [dir, _label]
		var previous: Variant = JSON.parse_string(FileAccess.get_file_as_string(existing)) if FileAccess.file_exists(existing) else null
		if previous is Dictionary and (previous as Dictionary).get("results") is Dictionary:
			var merged: Dictionary = previous["results"]
			merged.merge(_results, true)
			_results = merged
			report["results"] = merged
	_print_table(report)
	var file := FileAccess.open("%s/%s.json" % [dir, _label], FileAccess.WRITE)
	if file == null:
		printerr("Could not write benchmark result")
		quit(1)
		return
	file.store_string(JSON.stringify(report, "  "))
	file.close()
	print("saved test_output/benchmark/%s.json" % _label)
	if unfocused > 0:
		print("WARNING: 有 %d 段重試四次後視窗仍不在前景；macOS 會降低被遮住視窗的繪圖頻率，標記為無效的數字不可信。" % unfocused)
	if not _compare.is_empty():
		_print_compare(report)
	quit(0)


## 中位數剛好落在螢幕更新週期上，代表繪圖被系統鎖住（視窗被遮住或垂直同步沒關掉），不是真實成本。
func _locked(result: Dictionary) -> bool:
	var refresh := DisplayServer.screen_get_refresh_rate()
	if refresh <= 0.0:
		return false
	var period := 1000.0 / refresh
	return absf(float(result["median_ms"]) - period) < period * 0.012


func _wanted(id: String) -> bool:
	for part in _only.split(","):
		if not part.is_empty() and id.contains(part):
			return true
	return false


func _wait(seconds: float) -> void:
	var until := Time.get_ticks_usec() + int(seconds * 1000000.0)
	while Time.get_ticks_usec() < until:
		await process_frame


func _setup(case: Dictionary) -> void:
	var tod: TimeOfDay = _main.get("time_of_day")
	tod.set_weather("clear", true)
	_main.call("set_season", case.get("season", "summer"))
	_main.call("switch_scene", case["scene"])
	# set_season 只在支援四季的場景重建世界；切回村莊後再套一次才會生效。
	_main.call("set_season", case.get("season", "summer"))
	tod.set_time(case["time"], true)
	tod.set_weather(case.get("weather", "clear"), true)
	_player.position = (_main.get("world") as GameWorld).def.player_start
	_player.velocity = Vector3.ZERO
	_player.queue.clear()
	_apply_off()
	await _wait(WARMUP_SECONDS)


## BENCH_OFF=reflection,ssao,ssil,ssr,volfog,glow,dof,shadows：量測時暫時關掉某項功能，用來估它各自的成本。
## 另有調低檔位的開關：reflshadow、reflscale、blend、splits2、msaa、msaa2、fxaa、shadowsize、shadowfilter、dofq、fogsize。
## 其中 blend、msaa、shadowsize、shadowfilter 已成為專案預設，現在開了不會有差別，留著是為了對照舊基準的歸因紀錄。
## 只在這次執行內生效，不改遊戲設定；shadows 僅供歸因，交接文件規定不能靠關陰影達標。
func _apply_off() -> void:
	var off := OS.get_environment("BENCH_OFF").split(",", false)
	if off.is_empty():
		return
	var tod: TimeOfDay = _main.get("time_of_day")
	var env: Environment = tod.env
	if off.has("ssao"):
		env.ssao_enabled = false
	if off.has("ssil"):
		env.ssil_enabled = false
	if off.has("ssr"):
		env.ssr_enabled = false
	if off.has("volfog"):
		env.volumetric_fog_enabled = false
	if off.has("glow"):
		env.glow_enabled = false
	if off.has("dof"):
		var rig: CameraRig = _main.get("rig")
		rig.attrs.dof_blur_far_enabled = false
		rig.attrs.dof_blur_near_enabled = false
	if off.has("shadows"):
		for light in root.find_children("*", "Light3D", true, false):
			(light as Light3D).shadow_enabled = false
	if off.has("reflshadow"):
		tod.reflection_sun.shadow_enabled = false
	if off.has("blend"):
		tod.sun.directional_shadow_blend_splits = false
	if off.has("splits2"):
		tod.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if off.has("msaa"):
		root.msaa_3d = Viewport.MSAA_DISABLED
	if off.has("msaa2"):
		root.msaa_3d = Viewport.MSAA_2X
	if off.has("fxaa"):
		root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	if off.has("shadowsize"):
		RenderingServer.directional_shadow_atlas_set_size(4096, true)
	if off.has("shadowfilter"):
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
		RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	if off.has("dofq"):
		# 第二個參數是 jitter，維持專案設定的開啟，才只量到品質檔位的差別。
		RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_LOW, true)
		RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_HEXAGON)
	if off.has("fogsize"):
		RenderingServer.environment_set_volumetric_fog_volume_size(64, 64)
	if off.has("reflscale"):
		GraphicsProfile.current().water_reflection_scale = 0.35
	if off.has("reflection"):
		for node in get_nodes_in_group("water_reflections"):
			node.process_mode = Node.PROCESS_MODE_DISABLED
			for viewport in node.find_children("*", "SubViewport", true, false):
				(viewport as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED


func _measure(segment: String) -> Dictionary:
	var start: Vector3 = (_main.get("world") as GameWorld).def.player_start
	_player.position = start
	_player.queue.clear()
	# 每段先空跑半秒，讓這一段第一次出現的 shader 與粒子編譯不算進結果。
	await _drive(segment, start, 0.5)
	_stamps.clear()
	var draws := PackedInt32Array()
	var process_ms := PackedFloat32Array()
	_recording = true
	var began := Time.get_ticks_usec()
	var clock := 0.0
	var cast_timer := 0.0
	var cast_index := 0
	var particles := 0
	while Time.get_ticks_usec() - began < int(SEGMENT_SECONDS * 1000000.0):
		var before := Time.get_ticks_usec()
		await process_frame
		var delta := float(Time.get_ticks_usec() - before) / 1000000.0
		clock += delta
		if segment == "walk":
			var angle := clock * WALK_SPEED / WALK_RADIUS
			_player.position = start + Vector3(cos(angle) - 1.0, 0.0, sin(angle)) * WALK_RADIUS
		elif segment == "combat":
			cast_timer -= delta
			if cast_timer <= 0.0:
				cast_timer = CAST_INTERVAL
				_cast(CASTS[cast_index % CASTS.size()], cast_index)
				cast_index += 1
			var runtime: Node = _main.get("spell_runtime")
			if runtime != null and runtime.get("fx") != null:
				particles = maxi(particles, int(runtime.fx.particle_count()))
		draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		process_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	_recording = false
	_player.position = start
	var intervals := PackedFloat32Array()
	for i in range(1, _stamps.size()):
		intervals.append(float(_stamps[i] - _stamps[i - 1]) / 1000.0)
	intervals.sort()
	process_ms.sort()
	draws.sort()
	return {
		"frames": _stamps.size(),
		"median_ms": _pick(intervals, 0.5), "p95_ms": _pick(intervals, 0.95), "p99_ms": _pick(intervals, 0.99),
		"max_ms": _pick(intervals, 1.0), "process_ms": _pick(process_ms, 0.5),
		"draw_calls": draws[draws.size() / 2] if not draws.is_empty() else 0,
		"peak_particles": particles,
	}


func _drive(segment: String, start: Vector3, seconds: float) -> void:
	if segment == "combat":
		for i in CASTS.size():
			_cast(CASTS[i], i)
	elif segment == "walk":
		_player.position = start
	await _wait(seconds)
	_player.queue.clear()


func _cast(elements: Array, index: int) -> void:
	_player.queue.clear()
	for e: int in elements:
		_player.queue.add(e)
	if elements.size() == 2:
		_player.queue.fuse_last_two()
	_player.cast_queue(Vector3.RIGHT.rotated(Vector3.UP, float(index) * 1.1))


func _pick(sorted: PackedFloat32Array, quantile: float) -> float:
	if sorted.is_empty():
		return 0.0
	return snappedf(sorted[mini(int(float(sorted.size() - 1) * quantile + 0.5), sorted.size() - 1)], 0.01)


func _print_table(report: Dictionary) -> void:
	print("")
	print("| 情境 | 段落 | 中位數 ms | P95 ms | P99 ms | 最慢 ms | 約略 FPS | process ms | draw calls | 粒子峰值 |")
	print("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
	var results: Dictionary = report["results"]
	for key: String in results:
		var r: Dictionary = results[key]
		var parts := key.split("/")
		var median: float = r["median_ms"]
		print("| %s | %s%s | %.2f | %.2f | %.2f | %.2f | %d | %.2f | %d | %d |" % [parts[0], parts[1], "" if r.get("focused", true) else "（背景，無效）", median, r["p95_ms"],
			r["p99_ms"], r["max_ms"], int(round(1000.0 / maxf(median, 0.001))), r["process_ms"], r["draw_calls"], r["peak_particles"]])


func _print_compare(report: Dictionary) -> void:
	var path := _compare if _compare.begins_with("res://") or _compare.is_absolute_path() else "res://" + _compare
	var text := FileAccess.get_file_as_string(path)
	var other: Variant = JSON.parse_string(text) if not text.is_empty() else null
	if not other is Dictionary or not (other as Dictionary).has("results"):
		printerr("Could not read comparison file: ", _compare)
		return
	var base: Dictionary = other["results"]
	print("")
	print("與 %s（%s）比較，中位數幀時間：負值代表變快。" % [other.get("label", "?"), other.get("method", "?")])
	print("| 情境／段落 | 之前 ms | 現在 ms | 差距 | draw calls 之前 → 現在 |")
	print("| --- | --- | --- | --- | --- |")
	var results: Dictionary = report["results"]
	for key: String in results:
		if not base.has(key):
			continue
		var before: float = base[key]["median_ms"]
		var now: float = results[key]["median_ms"]
		print("| %s | %.2f | %.2f | %+.1f%% | %d → %d |" % [key, before, now, (now - before) / maxf(before, 0.001) * 100.0,
			int(base[key]["draw_calls"]), int(results[key]["draw_calls"])])
