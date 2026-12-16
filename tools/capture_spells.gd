extends SceneTree
## godot --fixed-fps 60 --path . --script res://tools/capture_spells.gd -- --dev --scene=market --time=dusk --nohud
## 加 --write-movie test_output/town_spells.avi 可錄製連續施法。
## 固定時間步，使用真正的元素佇列、施放流程與遊戲鏡頭。

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test_output"))
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var player: Player = main.player
	player.accept_keyboard = false
	var shots := {
		"arcane": [Elements.Type.ARCANE, 7],
		"lightning": [Elements.Type.LIGHTNING, 9],
		"fire": [Elements.Type.FIRE, 18],
		"water": [Elements.Type.WATER, 10],
		"ice": [Elements.Type.ICE, 12],
		"life": [Elements.Type.LIFE, 10],
		"shield": [Elements.Type.WATER, 35],
	}
	var movie := not Engine.get_write_movie_path().is_empty()
	for label: String in shots:
		for i in (68 if movie else 100):
			await process_frame
		var element: int = shots[label][0]
		if label == "shield":
			player.combat_state.activate_shield(element)
		else:
			player.queue.add(element)
			player.cast_queue(Vector3(1, 0, 0.06).normalized())
		for i in shots[label][1]:
			await process_frame
		if movie:
			continue
		if not main._save_capture(ProjectSettings.globalize_path("res://test_output/fx_%s.png" % label)):
			return
	if movie:
		for i in 60:
			await process_frame
	quit()
