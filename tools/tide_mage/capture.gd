extends SceneTree
## 同一片夏日森林裡的獨立造型與動作驗收。請用 --fixed-fps 60。
const Mage := preload("res://tools/tide_mage/hero.gd")
var rig := CameraRig.new()
var sky := TimeOfDay.new()
var hero := Mage.new()
var forest: GameWorld
var base := Vector3(4.05,0,-.50)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_prepare()
	await _stills()
	quit()


func _prepare() -> void:
	root.msaa_3d = Viewport.MSAA_4X
	forest = GameWorld.new(Scenes.make("forest","summer"))
	root.add_child(forest)
	MeshBatcher.batch(forest,64.,true)
	root.add_child(sky)
	sky.apply_scene(forest.def)
	sky.set_time("day",true)
	hero.scale = Vector3.ONE*Mage.SIZE
	root.add_child(hero)
	root.add_child(rig)
	rig.set_process(false)
	rig.camera.near = .05
	rig.camera.cull_mask &= ~TimeOfDay.REFLECTION_SUN_LAYER
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test_output"))


func _camera(at:Vector3, deg:float, pitch:float, distance:float, blur:=.23) -> void:
	rig.position=at
	rig.yaw_deg=deg
	rig.pitch_deg=pitch
	rig.distance=distance
	rig.focus_near=clampf(distance*.20,.40,3.5)
	rig.focus_far=clampf(distance*.21,.46,4.5)
	rig.blur_amount=blur
	rig._update_offsets()
	RenderingServer.global_shader_parameter_set("foliage_focus",hero.position+Vector3.UP*.60)
	RenderingServer.global_shader_parameter_set("foliage_eye",rig.camera.global_position)


func _shot(tag:String,t:float,angle:float,pitch:float,dist:float,center:float,walk:=0.,cast:=0.,roll:=0.,lead:=0.) -> void:
	hero.position=base
	hero.rotation.y=deg_to_rad(22+angle)
	hero.pose(t, t*TAU,walk,cast,roll)
	if tag=="game":
		_camera(base+Vector3(0,1,-2.2),22.,pitch,dist,.16)
	else:
		_camera(base+Vector3.UP*center+hero.basis.z*lead,22.,pitch,dist)
	for i in (24 if tag=="look" else 6): await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	var file:="res://test_output/astral_"+tag+".png"
	if img.save_png(file)!=OK: quit(1)
	print("Shot ",tag)


func _stills() -> void:
	await _shot("look",.31,-22,8,4.08,.758)
	await _shot("face",.01,0,6,1.31,1.214)
	await _shot("left",.31,-39,6,1.4,1.208)
	await _shot("right",.31,39,6,1.4,1.208)
	await _shot("front",.31,0,7,3.98,.737)
	hero.dress(hero.BASE)
	await _shot("base",.31,-22,8,4.08,.758)
	await _shot("calm",.2,0,6,1.31,1.202)
	hero.dress([1,2,0,0,1,1,0,1])
	await _shot("mix",.31,-22,8,4.08,.758)
	await _shot("smile",.31,0,6,1.31,1.202)
	hero.dress([0,1,1,1,0,0,1,2])
	await _shot("ink",.31,-22,8,4.08,.758)
	await _shot("bold",.3,0,6,1.31,1.214)
	hero.dress(hero.DEFAULT)
	await _shot("game",.03,15,33,30,1.)
	await _shot("walk",.076,41,14,4.56,.737,1.)
	await _shot("back",.76,147,16,4.45,.744,1.)
	await _shot("cast",.56,-58,18,5.56,.73,0.,.625,0.,1.16)
	await _shot("roll",.22,71,16,3.47,.612,0.,0.,.45)
	for i in 12:
		await _shot("step%02d"%i,.05*i,86,14,4.59,.688,0.,0.,(i+.5)/12.)
	await _shot("prepare",.65,-54,15,5.21,.785,0.,.40)
	sky.set_time("night",true)
	await _shot("moon",2.4,61,19,6.95,.723,0.,.71,0.,1.88)
	await _shot("evening",2.8,-16,12,4.08,.751)
