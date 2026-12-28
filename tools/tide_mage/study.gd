extends "res://tools/tide_mage/capture.gd"
## 造型對照。局部特寫固定頭部中心，檢查眼角、鼻尖與下巴在轉面時的弧線。
func _run() -> void:
	_prepare()
	var portrait_only := OS.get_cmdline_user_args().has("--faces")
	hero.position = base
	# 用同一個日光與焦距檢查短髮，不讓時段和臉的朝向一起變。
	hero.dress(hero.INK_BOB)
	await _head("bob_front",0.,4.)
	await _head("bob_right",7.,3.)
	await _head("bob_left",-37.,1.)
	await _head("bob_glance",-39.,-1.)
	await _head("bob_study",-29.,-2.)
	await _head("bob_turn",-44.,1.)
	await _head("bob_side",-64.,1.)
	await _head("bob_profile",-89.,0.)
	await _head("bob_reverse",64.,1.)
	hero.dress(hero.BASE)
	await _head("silver_bob",0.,4.)
	hero.dress([0,0,1,1,1,1,1,2])
	await _head("bob_cap",-24.,5.)
	if OS.get_cmdline_user_args().has("--bob"):
		quit()
		return
	hero.dress(hero.DEFAULT)
	for item in [["front",0.],["quarter",-37.],["side",-64.],["profile",-87.],["other",46.],["high",-21.]]:
		await _head(item[0], item[1], 23. if item[0]=="high" else 4.)
	# 三種臉型只差在腮、下巴和眼睛開合，用短髮看得最清楚。
	hero.dress(hero.INK_BOB)
	for shape in Mage.Face.FORMS.size():
		hero.set_face_shape(shape)
		await _head("shape_%d_front"%shape,0.,4.)
		await _head("shape_%d_side"%shape,-88.,1.)
	hero.set_face_shape(Mage.Face.STANDARD)
	hero.dress(hero.DEFAULT)
	if not portrait_only:
		hero.cycle(1)
		await _head("focused",-16.,4.)
		hero.cycle(1)
		await _head("laugh",18.,5.)
		hero.dress(hero.DEFAULT)
		await _save_pose("look",.25,-20,9.,4.15,.726)
		await _save_pose("straight",.25,0.,8.,4.15,.726)
		await _save_pose("rear",.36,155.,9.,4.15,.726)
		await _save_pose("walk",.07,37.,12.,4.41,.709,1.)
		await _save_pose("turn",.19,117.,12.,4.45,.709,1.)
		await _save_pose("cast",.68,-55.,14.,6.35,.764,0.,.63,0.,1.18)
		await _save_pose("wind",.43,23.,13.,5.11,.869,0.,.4)
		for i in 8: await _save_pose("step"+str(i),.1*i,83.,15.,4.38,.723,0.,0.,(i+.5)/8.)
		hero.dress(hero.BASE)
		await _save_pose("base",.31,-22,8,4.08,.758)
		hero.dress([1,0,1,1,1,1,1,1])
		await _save_pose("navy",.31,-22,8,4.08,.758)
		hero.dress(hero.DEFAULT)
		sky.set_time("night",true)
		await _save_pose("night",.31,-15,8.,4.16,.744)
		await _save_pose("comet",.35,58,14.,6.95,.737,0.,.69,0.,1.71)
		await _head("moon",-24.,3.)
		hero.dress(hero.INK_BOB)
		await _head("bob_night",-37.,1.)
		hero.dress(hero.DEFAULT)
	quit()


func _save_pose(tag: String,t: float,angle: float,pitch: float,dist: float,y: float,walk:=0.,cast:=0.,roll:=0.,lead:=0.) -> void:
	await _shot("silk_"+tag,t,angle,pitch,dist,y,walk,cast,roll,lead)


func _head(tag:String,angle:float,pitch:float) -> void:
	hero.rotation.y = deg_to_rad(22.+angle)
	hero.pose(.31,0.,0.,0.,0.)
	if tag == "bob_study":
		hero.j.head.basis = Basis(Vector3.BACK,deg_to_rad(3.))*hero.j.head.basis
		hero.hair.face.set_shader_parameter("glance",Vector2(.21,.02))
	elif tag == "bob_glance":
		# 另拍一個視線朝向鏡頭的自然站姿。對照表仍用正視的 bob_left。
		hero.j.head.basis = Basis(Vector3.BACK,.087)*hero.j.head.basis
		hero.hair.face.set_shader_parameter("glance",Vector2(.145,.017))
	hero.wand.hide()
	_camera(hero.j.head.to_global(Vector3(0,.210,.047)),22.,pitch,.91,.16)
	for i in (24 if tag=="bob_front" else 6): await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png("res://test_output/astral_silk_"+tag+".png")!=OK: quit(1)
	print("Portrait ",tag)
