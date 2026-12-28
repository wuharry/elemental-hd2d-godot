extends "res://tools/tide_mage/capture.gd"
## 把人物放到木橋欄杆和村莊門口，各拍遊戲鏡頭和近一點的平視。
## godot --path . --screen 0 --resolution 1600x900 --fixed-fps 60 --script res://tools/tide_mage/world_scale.gd
func _run() -> void:
	_prepare()
	await _beside("bridge",Vector3(-1.22,.09,0.53))
	forest.queue_free()
	await process_frame
	forest = GameWorld.new(Scenes.make("village","summer"))
	root.add_child(forest)
	MeshBatcher.batch(forest,64.,true)
	sky.apply_scene(forest.def)
	sky.set_time("day",true)
	await _beside("door",Vector3(5.36,0.,-4.79))
	quit()


func _beside(tag: String, place: Vector3) -> void:
	hero.position = place
	hero.rotation.y = deg_to_rad(16.)
	hero.pose(.31,0.,0.,0.,0.)
	for size in ["game","near"]:
		if size=="game":
			_camera(place+Vector3(0,1,-2.2),22.,33.,30.,.16)
		else:
			_camera(place+Vector3(-.37,.90,0),12.,11.,8.,.07)
		for i in 18: await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("res://test_output/astral_%s_%s.png"%[tag,size])!=OK:
			quit(1)
			return
		print("Shot ",tag," ",size)
