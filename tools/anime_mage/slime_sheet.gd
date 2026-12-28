extends SceneTree
## 軟泥的造型表，改外形、上色或表情後拿來看圖：轉一圈、表情、狀態、跳躍，各八格。
## godot --path . --screen 0 --resolution 1000x563 --fixed-fps 60 --script res://tools/anime_mage/slime_sheet.gd
## 輸出 test_output/slime_turn.png、slime_mood.png、slime_state.png、slime_hop.png。
const Slime := preload("res://tools/anime_mage/anime_slime.gd")
const HOME := Vector3(21.1,0,-1.8)
const HOP_TIME := PI/8.5
var rig := CameraRig.new()
var sky := TimeOfDay.new()
var slime: Slime
var tiles: Array[Image] = []


func _init() -> void:
	_run.call_deferred()


func _aim(yaw: float, pitch := 16., distance := 2.5, height := .36) -> void:
	rig.yaw_deg = 0.
	rig.pitch_deg = pitch
	rig.distance = distance
	rig._update_offsets()
	rig.position = HOME+Vector3.UP*height
	slime.rotation.y = deg_to_rad(yaw)


func _snap() -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var size := img.get_size()
	tiles.append(img.get_region(Rect2i(roundi(size.x*.22),0,roundi(size.x*.56),size.y)))


func _play(seconds: float, impact := 0., windup := 0.) -> void:
	for i in maxi(1,roundi(seconds*60.)): slime.advance(1./60.,-1.,impact,windup,Vector2.ZERO)


func _fresh() -> void:
	if slime: slime.free()
	slime = Slime.new()
	slime.position = HOME
	root.add_child(slime)
	slime._until_blink = 99.
	_play(.6)


func _save(title: String) -> void:
	var size := tiles[0].get_size()
	var sheet := Image.create(size.x*4,size.y*2,false,Image.FORMAT_RGB8)
	for i in tiles.size():
		tiles[i].convert(Image.FORMAT_RGB8)
		sheet.blit_rect(tiles[i],Rect2i(Vector2i.ZERO,size),Vector2i(size.x*(i%4),size.y*(i/4)))
	sheet.save_png("res://test_output/slime_"+title+".png")
	print("slime_",title)
	tiles.clear()
	_fresh()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test_output"))
	root.msaa_3d = Viewport.MSAA_4X
	var forest := GameWorld.new(Scenes.make("forest","summer"))
	root.add_child(forest)
	MeshBatcher.batch(forest,64.,true)
	root.add_child(sky)
	sky.apply_scene(forest.def)
	sky.set_time("day",true)
	root.add_child(rig)
	rig.set_process(false)
	rig.camera.near = .05
	rig.camera.cull_mask &= ~TimeOfDay.REFLECTION_SUN_LAYER
	_fresh()
	for i in 12: await process_frame
	for pitch: float in [14.,33.]:
		for yaw: float in [0.,-40.,-90.,140.]:
			_aim(yaw,pitch,2.75)
			await _snap()
	_save("turn")
	_aim(-24.)
	for mood: Slime.Mood in Slime.Mood.values():
		slime.mood = mood
		_play(1.2)
		await _snap()
	slime.mood = Slime.Mood.ANGRY
	_play(.4,0.,1.)
	await _snap()
	_play(.05,1.)
	await _snap()
	slime.mood = Slime.Mood.CALM
	_play(.6)
	slime.hit(Vector2(.6,-.8))
	_play(.07)
	await _snap()
	_save("mood")
	_aim(-24.)
	for coat: Slime.Coat in [Slime.Coat.MUD,Slime.Coat.STONE]:
		slime.coat = coat
		_play(.2)
		await _snap()
		_play(.8)
		await _snap()
		slime.coat = Slime.Coat.NONE
		_play(1.)
	slime.frozen = true
	slime.held = true
	_play(.6)
	await _snap()
	slime.frozen = false
	slime.held = false
	_play(.5)
	slime.melt()
	for i in 3:
		_play(.12)
		await _snap()
	_save("state")
	var clock := 0.
	while clock<HOP_TIME*5.-.0001:
		slime.advance(1./120.,fmod(clock,HOP_TIME)/HOP_TIME,0.,0.,Vector2.ZERO)
		clock += 1./120.
		if clock<HOP_TIME*4.: continue
		if floori((clock-HOP_TIME*4.)/HOP_TIME*8.)<tiles.size(): continue
		_aim(-60.,20.,2.9,.42)
		slime.position.y = .16*sin(slime._hop*PI)
		if tiles.size()<8: await _snap()
	_save("hop")
	quit()
