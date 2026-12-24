extends SceneTree
## Debug only. --fixed-fps 60 --script res://tools/vfx_lab/capture_study.gd -- --dev --scene=forest --time=dusk --nohud
## VFX_STUDY_FRAMES=1 會輸出逐幀動畫，預設只拍代表格。正式遊戲不會載入這個腳本。
const Study := preload("res://tools/vfx_lab/study_fx.gd")
const OUT := "res://test_output/vfx_study/"
var failed := false


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless" or not OS.is_debug_build() or not OS.get_cmdline_user_args().has("--dev"):
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var runtime: SpellRuntime = main.spell_runtime
	var hero: Player = main.player
	hero.accept_keyboard = false
	if runtime.targets.is_empty():
		push_error("Need forest training targets")
		quit(2)
		return
	var target: TrainingTarget = runtime.targets[0]
	var aim := Vector3(5.1, 0.0, -2.3)
	var mark := target.position - aim
	main.rig.look_offset = aim * 0.52 + Vector3.UP * 0.85
	main.rig.distance = 15.8
	main._place_player(Vector2(mark.x, mark.z))
	for pass_id in ["original", "study"]:
		if pass_id == "study":
			runtime.fx.free()
			runtime.fx = Study.new()
			runtime.add_child(runtime.fx)
		for label in ["lightning", "plasma", "ice"]:
			for i in 85:
				await process_frame
			for dummy: TrainingTarget in runtime.targets:
				dummy.reset_target()
			runtime.fx._rng.seed = 8352
			if label == "plasma":
				hero.queue.add(Elements.Type.FIRE)
			hero.queue.add(Elements.Type.ICE if label == "ice" else Elements.Type.LIGHTNING)
			if label == "plasma":
				if not hero.queue.fuse_last_two():
					failed = true
			hero.cast_queue(aim.normalized())
			var peak_segments := 0
			var peak_particles := 0
			var peak_ice := 0
			var hit := -1
			for i in 64:
				await process_frame
				await RenderingServer.frame_post_draw
				if hit == -1 and target.combat_state.health < target.combat_state.max_health:
					hit = i
				peak_segments = maxi(peak_segments, runtime.fx.segment_count())
				peak_particles = maxi(peak_particles, runtime.fx.particle_count())
				if runtime.fx is Study:
					peak_ice = maxi(peak_ice, runtime.fx._ice.visible_instance_count)
				if OS.get_environment("VFX_STUDY_FRAMES") == "1" or i in [4, 8, 13, 23, 31, 38, 45, 53]:
					var path := OUT + "%s_%s_%02d.png" % [pass_id, label, i]
					if root.get_texture().get_image().save_png(path) != OK:
						push_error("Cannot save " + path)
						failed = true
			print("%s %s hit=%d segments=%d particles=%d splinters=%d" % [pass_id, label, hit, peak_segments, peak_particles, peak_ice])
			if hit < 0:
				failed = true
	main.free()
	await process_frame
	quit(int(failed))
