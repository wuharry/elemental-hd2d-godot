extends SceneTree
## godot --resolution 1280x720 --fixed-fps 60 --path . --script res://tools/capture_base_spells.gd -- --dev --scene=forest --time=dusk --nohud
## 拍基礎元素與組招的逐格圖，輸出到 test_output/fx_review/<招式>_<幀>.jpg。需要真實視窗，不能 headless。
## 可用環境變數縮小範圍：
##   FX_ONLY=fire,lightning   只拍這些招式（預設 13 招基礎清單；MORE 內的組招要點名才拍）
##   FX_FRAMES=1,3,6,12       出手後第幾幀（預設 5,14,30,45）
##   FX_CAM=game              用正式遊戲鏡頭（預設 near，近拍）
##   FX_AT=x,z                站在哪裡（預設森林的練習標的前 5 公尺；其他地圖沒有標的，不給就站在入口）
##   FX_BACK=6.7              離練習標的幾公尺（預設 5）；構造物要退遠一點，正前方才放得下
##   FX_OUT=名稱              輸出資料夾（預設 fx_review）
##   FX_PIXEL=mist,steam      這些元素改回像素版再拍（比較兩種畫法用；all 是全部融合元素）
##   FX_REST=0                招式之間等幾幀（預設 150，讓上一招的煙散掉）；錄連續施法時設 0，
##                            並在 --path 後面加 --write-movie test_output/reel.avi
const E := Elements.Type
const BASE := {"water": [E.WATER], "fire": [E.FIRE], "ice": [E.ICE], "earth": [E.EARTH], "lightning": [E.LIGHTNING],
	"arcane": [E.ARCANE], "life": [E.LIFE], "water2": [E.WATER, E.WATER], "fire2": [E.FIRE, E.FIRE], "ice2": [E.ICE, E.ICE],
	"earth2": [E.EARTH, E.EARTH], "waterice": [E.WATER, E.ICE], "firee": [E.FIRE, E.EARTH]}
const MORE := {"lightning2": [E.LIGHTNING, E.LIGHTNING], "sear_beam": [E.FIRE, E.ARCANE], "cauterize_beam": [E.FIRE, E.LIFE],
	"scorching_arc": [E.FIRE, E.LIGHTNING], "arc_beam": [E.LIGHTNING, E.ARCANE], "voltaic_mend": [E.LIGHTNING, E.LIFE],
	"voltaic_orb": [E.WATER, E.LIGHTNING], "thermal_volley": [E.WATER, E.FIRE], "geyser_thunder": [E.WATER, E.FIRE, E.LIGHTNING],
	"auto_turret": [E.FIRE, E.LIGHTNING, E.EARTH], "arc_mines": [E.LIGHTNING, E.EARTH],
	"hydro_beam": [E.WATER, E.ARCANE], "vitality_jet": [E.WATER, E.LIFE], "steam_press_beam": [E.WATER, E.FIRE, E.ARCANE],
	"mud_spray": [E.WATER, E.EARTH], "kiln_spray": [E.WATER, E.FIRE, E.EARTH], "phase_trinity": [E.WATER, E.FIRE, E.ICE],
	"hail_boulder": [E.ICE, E.EARTH], "frostburn_arrow": [E.FIRE, E.ICE], "cryo_beam": [E.ICE, E.ARCANE],
	"cryo_mend": [E.ICE, E.LIFE], "voltaic_frost": [E.LIGHTNING, E.ICE], "thermal_boulder": [E.FIRE, E.ICE, E.EARTH],
	"gravel_beam": [E.EARTH, E.ARCANE], "mending_mines": [E.EARTH, E.LIFE], "chaos_beam": [E.ARCANE, E.LIFE],
	"arcane2": [E.ARCANE, E.ARCANE], "life2": [E.LIFE, E.LIFE],
	"steam": [E.STEAM], "mist": [E.MIST], "wood": [E.WOOD], "plasma": [E.PLASMA], "crystal": [E.CRYSTAL], "metal": [E.METAL],
	"light": [E.LIGHT], "magic_crystal": [E.MAGIC_CRYSTAL], "poison": [E.POISON], "lava": [E.LAVA], "superconduct": [E.SUPERCONDUCT],
	"magnetism": [E.MAGNETISM], "steam2": [E.STEAM, E.STEAM], "mist_fire": [E.MIST, E.FIRE],
	"fire_zone": [E.FIRE], "burning": [E.FIRE], "hostile_fire": [E.FIRE], "hostile_ice": [E.ICE], "rain_ring": [E.WATER], "soaked": [E.WATER], "frozen": [E.ICE]}
## 地雷類在這一幀引爆第一顆，之後的格子才拍得到爆炸。
const TRIP_FRAME := 20


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var folder := OS.get_environment("FX_OUT")
	var out := ProjectSettings.globalize_path("res://test_output/" + (folder if folder != "" else "fx_review"))
	DirAccess.make_dir_recursive_absolute(out)
	var frames: Array[int] = [5, 14, 30, 45]
	if OS.get_environment("FX_FRAMES") != "":
		frames.clear()
		for text in OS.get_environment("FX_FRAMES").split(",", false):
			frames.append(int(text))
	var rest := int(OS.get_environment("FX_REST")) if OS.get_environment("FX_REST") != "" else 150
	var wanted: Array = BASE.keys()
	if OS.get_environment("FX_ONLY") != "":
		wanted = Array(OS.get_environment("FX_ONLY").split(",", false))
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var player: Player = main.player
	player.accept_keyboard = false
	var runtime: SpellRuntime = main.spell_runtime
	var aim := Vector3(5.1, 0, -2.3).normalized()
	var mark := player.position
	if not runtime.targets.is_empty():
		mark = runtime.targets[0].position - aim * (float(OS.get_environment("FX_BACK")) if OS.get_environment("FX_BACK") != "" else 5.0)
	if OS.get_environment("FX_AT") != "":
		var spot := OS.get_environment("FX_AT").split_floats(",")
		mark = Vector3(spot[0], 0, spot[1])
	if OS.get_environment("FX_CAM") != "game":
		main.rig.distance = 15.0
		main.rig.pitch_deg = 40.0
		main.rig.yaw_deg = 12.0
		main.rig.look_offset = Vector3.UP * 0.65 + aim * 2.5
	main._place_player(Vector2(mark.x, mark.z))
	player.aim_dir = aim
	for text in OS.get_environment("FX_PIXEL").split(",", false):
		for e: int in Elements.FUSED_ICON_ORDER:
			if text == "all" or MORE.get(text, []) == [e]:
				runtime.fx.soft_elements.erase(e)
	for label: String in wanted:
		var elements: Array = BASE.get(label, MORE.get(label, []))
		if elements.is_empty():
			printerr("沒有這個招式：", label)
			quit(2)
			return
		for t in runtime.targets:
			t.reset_target()
		# 上一招留下的領域與構造物會擋住下一招的落點。
		for group: Array[Dictionary] in [runtime.zones, runtime.structures]:
			while not group.is_empty():
				runtime._remove_effect(group, 0)
		for i in mini(rest, 60):
			await process_frame
		if label == "fire_zone":
			# 燃燒地面由元素反應觸發（燒木牆等），這裡直接鋪一片。
			var blaze := SpellRules.resolve([E.FIRE]).duplicate(true)
			blaze["radius"] = 1.6
			runtime._zone({"spell": blaze, "credited": true, "heavy_blaze": true}, player.global_position + aim * 3.4, E.FIRE)
		elif label == "hostile_fire":
			# 餘燼魔眼的火球，從側前方六公尺外飛向玩家。
			var from := aim.rotated(Vector3.UP, 0.6)
			runtime._on_enemy_bolt_fired(null, E.FIRE, player.global_position + from * 6.0 + Vector3.UP * 0.88, -from)
		elif label == "hostile_ice":
			var from := aim.rotated(Vector3.UP, 0.6)
			runtime._on_enemy_bolt_fired(null, E.ICE, player.global_position + from * 6.0 + Vector3.UP * 0.88, -from)
		elif label == "rain_ring":
			# 降雨祭壇與湧泉的水環，以玩家為中心。
			runtime._ring(player.global_position, E.WATER, 1.8)
		elif label == "soaked" or label == "frozen":
			# 標的、怪物與玩家一起濕透或凍住。
			var state := "wet" if label == "soaked" else "frozen"
			for t in runtime.targets:
				t.combat_state.statuses[state] = 1.1
				t.combat_state.changed.emit()
			for i in mini(runtime.enemies.size(), 3):
				var foe := runtime.enemies[i]
				foe.global_position = player.global_position + aim.rotated(Vector3.UP, 0.75 - i * 0.6) * 2.6
				foe.combat_state.statuses[state] = 1.1
			player.combat_state.statuses[state] = 1.1
		elif label == "burning":
			# 左邊普通燃燒、右邊強燃燒。
			for i in runtime.targets.size():
				runtime.targets[i].combat_state.statuses["heavy_burning" if i % 2 == 1 else "burning"] = 9.0
			for i in mini(runtime.enemies.size(), 3):
				var foe := runtime.enemies[i]
				foe.global_position = player.global_position + aim.rotated(Vector3.UP, 0.75 - i * 0.6) * 2.6
				foe.combat_state.statuses["heavy_burning" if i % 2 == 1 else "burning"] = 9.0
		else:
			for e: int in elements:
				player.queue.add(e)
			# 構造物類正前方放不下時，換個方向再放。
			var shot := aim
			for turn: float in [0.0, 0.5, -0.5, 0.9, -0.9, 1.4]:
				shot = aim.rotated(Vector3.UP, turn)
				if runtime._spell_rejection(player.prepared_spell(), shot) == "":
					break
			player.cast_queue(shot)
		for f in frames.max() + 1:
			if f == TRIP_FRAME and not runtime.mines.is_empty():
				var middle := player.global_position + aim * 3.0
				runtime.mines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
					return middle.distance_to(a["pos"]) < middle.distance_to(b["pos"]))
				runtime.mines[0]["remaining"] = 0.0
			await process_frame
			if f in frames:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg(out + "/%s_%02d.jpg" % [label, f], 0.95)
		# 上一招的殘留（地雷、焦痕、煙、火場）收乾淨才拍下一招。
		while not runtime.mines.is_empty():
			runtime._remove_effect(runtime.mines, 0)
		for i in rest:
			await process_frame
	quit()
