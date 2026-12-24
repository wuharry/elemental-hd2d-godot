extends SceneTree
## godot --resolution 1280x720 --fixed-fps 60 --script res://tools/capture_fusions.gd -- --dev --scene=forest --time=dusk --nohud
## FUSION_TAKE names the output folder. FUSION_ALL=1 saves every other frame at 30 fps.
## With --write-movie use the printed 60 Hz edit points to cut the in-engine audio and video together.
const E := Elements.Type
var failed := false
var output: String
var full := false
var main: Node
var player: Player
var runtime: SpellRuntime
var casts := 0
var movie := false


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless" or not OS.is_debug_build() or not OS.get_cmdline_user_args().has("--dev"):
		quit(2)
		return
	var take := OS.get_environment("FUSION_TAKE")
	if not take.is_valid_identifier():
		take = "preview"
	output = "res://test_output/fusion_" + take + "/"
	full = OS.get_environment("FUSION_ALL") == "1"
	movie = not Engine.get_write_movie_path().is_empty()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	player = main.player
	player.accept_keyboard = false
	runtime = main.spell_runtime
	if runtime.targets.size() < 3:
		push_error("Use the forest training yard")
		quit(2)
		return
	player.spell_cast.connect(func(_s, _o, _d): casts += 1)
	if OS.get_environment("FUSION_INTERACTIONS") == "1":
		for e in [E.CRYSTAL, E.MAGIC_CRYSTAL, E.METAL]:
			await _interaction(e)
		print("Recorded %d casts in 3 interactions, failures=%s" % [casts, failed])
	else:
		for i in Elements.FUSED_ICON_ORDER.size():
			await _record(Elements.FUSED_ICON_ORDER[i], i + 1)
		print("Recorded %d / %d fusions, failures=%s" % [casts, Elements.FUSED_ICON_ORDER.size(), failed])
	main.free()
	await process_frame
	quit(int(failed))


func _reset_yard() -> void:
	for group in [runtime.zones, runtime.structures, runtime._flashes]:
		while not group.is_empty():
			runtime._remove_effect(group, 0)
	for target in runtime.targets:
		target.reset_target()
	player.queue.clear()


func _save_frame(prefix: String, index: int) -> void:
	await RenderingServer.frame_post_draw
	var path := output + "%s_%03d.jpg" % [prefix, index]
	if root.get_texture().get_image().save_jpg(path, 0.97) != OK:
		push_error(path)
		failed = true


func _record(e: int, number: int) -> void:
	_reset_yard()
	var aim := Vector3(5.1, 0, -2.3).normalized()
	var kind: String = SpellRules.ATOMIC_CASTS[e].cast_type
	var distance := 6.7 if kind == "structure" else (4.6 if e == E.STEAM else 5.6)
	var target: TrainingTarget = runtime.targets[2 if e == E.MAGNETISM else 0]
	var mark := target.position - aim * distance
	main.rig.distance = 14.6 if kind == "structure" else (16.2 if kind == "beam" else 17.2)
	main.rig.pitch_deg = 48.0 if kind in ["zone", "pulse"] else 38.0
	main.rig.yaw_deg = 12.0 if kind != "pulse" else -8.0
	main.rig.look_offset = Vector3.UP * 0.65 + aim * (0.0 if e == E.MIST else 2.85)
	main._place_player(Vector2(mark.x, mark.z))
	player.aim_dir = aim
	for i in 42:
		await process_frame
	runtime.fx._rng.seed = 3890 + e
	var pair: Array = Elements.INFO[e].ingredients
	var before := casts
	var segments := 0
	var particles := 0
	var saved := 0
	if movie:
		print("IN %02d %d" % [number, Engine.get_process_frames()])
	for frame in 108:
		if frame == 0:
			player.queue.add(pair[0])
		if frame == 8:
			player.queue.add(pair[1])
		if frame == 16:
			if not player.queue.fuse_last_two() or player.queue.slots != [e]:
				push_error("Fusion failed " + str(e))
				failed = true
		if frame == 32:
			player.cast_queue(aim)
		await process_frame
		if movie:
			saved += 1
		segments = maxi(segments, runtime.fx.segment_count())
		particles = maxi(particles, runtime.fx.particle_count())
		if not movie and ((full and frame % 2 == 0) or (not full and frame in [22, 34, 40, 52, 70, 96])):
			await _save_frame("%02d" % number, frame / 2)
			saved += 1
	if casts != before + 1 or (kind == "structure" and runtime.structures.is_empty()) or (kind == "zone" and runtime.zones.is_empty()):
		push_error("Missing spell " + Elements.display_name(e))
		failed = true
	print("%02d %s %s segments=%d particles=%d frames=%d" % [number, Elements.display_name(e), kind, segments, particles, saved])


## FUSION_INTERACTIONS=1 records additional chained casts. Move the dummy, never the spell.
func _interaction(e: int) -> void:
	_reset_yard()
	var target := runtime.targets[0]
	target.position = Vector3(14.2, 0, -3.3) if e == E.MAGIC_CRYSTAL else Vector3(14, 0, -5.5)
	main._place_player(Vector2(7, -3.3))
	main.rig.distance = 17.0
	main.rig.pitch_deg = 44.0
	main.rig.yaw_deg = 9.0
	main.rig.look_offset = Vector3(3.2, 0.7, -0.75 if e == E.CRYSTAL else 0.0)
	player.aim_dir = Vector3.RIGHT
	for i in 45:
		await process_frame
	var key := "mirror" if e == E.CRYSTAL else ("charge" if e == E.MAGIC_CRYSTAL else "poles")
	var sequence := [e, E.LIGHT, E.LIGHT]
	if e == E.MAGIC_CRYSTAL:
		sequence[1] = E.ARCANE
	elif e == E.METAL:
		sequence[1] = E.MAGNETISM
		sequence[2] = E.MAGNETISM
	var before := casts
	var start_pos := Vector3.ZERO
	var pulled := Vector3.ZERO
	if movie:
		print("IN %s %d" % [key, Engine.get_process_frames()])
	for frame in 216:
		var step := floori(frame / 72.0)
		var tick := frame % 72
		var spell: int = sequence[step]
		var pair: Array = Elements.INFO[spell].get("ingredients", [])
		if tick == 0:
			player.queue.add(spell if pair.is_empty() else pair[0])
		if tick == 7 and not pair.is_empty():
			player.queue.add(pair[1])
		if tick == 14 and not pair.is_empty() and not player.queue.fuse_last_two():
			failed = true
		if tick == 21 and step == 2 and e == E.METAL:
			player.queue.add(E.LIGHTNING)
		if tick == 28:
			var aim := Vector3.RIGHT
			if e == E.METAL and step > 0:
				aim = Vector3.RIGHT.rotated(Vector3.UP, 0.36)
			player.cast_queue(aim)
		await process_frame
		if tick == 56:
			if runtime.structures.is_empty():
				push_error("Structure missing " + key)
				failed = true
				return
			var structure: Dictionary = runtime.structures[0]
			var pos: Vector3 = structure.node.position
			if step == 0:
				start_pos = pos
				if e == E.CRYSTAL:
					var eye := player.global_position + Vector3.UP * 0.9
					var hit := runtime._trace(eye, eye + Vector3.RIGHT * 8, [player.get_rid()])
					if hit.get("collider") != structure.body:
						push_error("Mirror not in path")
						failed = true
						return
					target.position = hit.position + Vector3.RIGHT.bounce(hit.normal) * 2.1
					target.position.y = 0.0
			elif step == 1:
				pulled = pos
				if e == E.MAGIC_CRYSTAL and structure.charge <= 0.0:
					failed = true
			elif e == E.METAL:
				if pulled.is_equal_approx(start_pos) or not pos.is_equal_approx(start_pos):
					failed = true
			elif target.combat_state.health >= 100.0 or structure.charge > 0:
				failed = true
			print(key, " step=", step, " position=", pos, " charge=", structure.charge, " health=", target.combat_state.health)
		if not movie and frame % 2 == 0:
			await _save_frame(key, frame / 2)
	if casts != before + 3:
		failed = true
