extends SceneTree
## godot --headless --path . --script res://tests/season_ambience_test.gd
## 季末只預告下一季，聲音跟隨實際天光與降水。

const Mixer := preload("res://src/world/route_ambience.gd")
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
	for season: String in SceneDef.SEASONS:
		var world := GameWorld.new(Scenes.make("village", season))
		root.add_child(world)
		var terrain := world.terrain
		var before := world.get_child_count()
		var collisions := world.find_children("*", "CollisionShape3D", true, false).size()
		world.set_season_progress(0.8)
		_check(before == world.get_child_count() and not world._verge, season + " 季中不增加佈景")
		world.set_season_progress(0.92)
		if season == "spring":
			_check(world._petals.amount_ratio > 0 and world._petals.amount_ratio < 1, "春末花瓣漸疏")
		elif season == "summer":
			_check(world._petals.get_meta("ambient_kind") == "leaves" and world._petals.amount < 100
				and world._petals.amount_ratio > 0 and world._petals.amount_ratio < 1, "夏末少量落葉")
		else:
			var batch := world._verge.multimesh
			var mat := world._verge.material_override as ShaderMaterial
			var atlas := "grass_tuft_frost" if season == "autumn" else "flowers_spring"
			_check(mat.get_shader_parameter("atlas") == Mats.tex(atlas) and batch.visible_instance_count > 0
				and batch.visible_instance_count < batch.instance_count, season + " 路肩分批長出 " + atlas)
		var late := world.get_child_count()
		for i in 10:
			world.set_season_progress(1.0)
		_check(world.get_child_count() == late and late <= before + 1, season + " 等待安全換區時不累加節點")
		_check(world.terrain == terrain and world.def.season == season
			and world.find_children("*", "CollisionShape3D", true, false).size() == collisions,
			season + " 換區前保持原地形、季節與碰撞")
		_check(get_nodes_in_group("snow_only").is_empty() == (season != "winter"), season + " 不提前降雪")
		world.free()

	var indoor := GameWorld.new(Scenes.make("dungeon"))
	indoor.set_season_progress(1.0)
	_check(indoor.get_child_count() == 0, "固定季節場景不出現季末提示")
	indoor.free()
	_check_audio()
	print("season ambience: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _check_audio() -> void:
	var mixer := Mixer.new()
	var sky := TimeOfDay.new()
	root.add_child(sky)
	var forest := Scenes.make("forest")
	sky.apply_scene(forest)
	sky.sync_cycle(12.0, "clear", 0.0, true)
	var noon := mixer._levels(forest, Vector2.ZERO, sky)
	sky.sync_cycle(18.99, "clear", 0.0, true)
	var before := mixer._levels(forest, Vector2.ZERO, sky)
	sky.sync_cycle(19.01, "clear", 0.0, true)
	var after := mixer._levels(forest, Vector2.ZERO, sky)
	_check(before.crickets > noon.crickets and before.birds < noon.birds, "黃昏前鳥漸靜、蟲漸鳴")
	_check(absf(before.crickets - after.crickets) < 0.01 and absf(before.birds - after.birds) < 0.01,
		"時段名稱變更時鳥蟲聲連續")
	for id: String in ["village", "forest", "falls", "market", "plaza", "dye_quay", "wind_gorge"]:
		var summer := Scenes.make(id)
		sky.apply_scene(summer)
		sky.sync_cycle(21.0, "rain", 0.65, true)
		var wet := mixer._levels(summer, Vector2.ZERO, sky)
		_check(wet.rain > 0 and is_equal_approx(wet.rain, sky.rain_intensity), id + " 降雨聲量跟隨雨勢")
		var winter := Scenes.make(id, "winter")
		sky.apply_scene(winter)
		var snow := mixer._levels(winter, Vector2.ZERO, sky)
		_check(snow.rain == 0 and snow.wind > 0, id + " 冬雪只有風聲，無雨聲")
	sky.free()
	mixer.free()
