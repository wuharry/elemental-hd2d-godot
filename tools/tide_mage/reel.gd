extends "res://tools/tide_mage/capture.gd"
## 固定時間軸的試裝錄影，與 play.gd 共用森林、角色、步距、演出及音源。
## godot --path . --resolution 1600x900 --fixed-fps 60 --write-movie test_output/tide.avi --script res://tools/tide_mage/reel.gd
const Pilot := preload("res://tools/tide_mage/play.gd").Pilot
const Mix := preload("res://src/world/route_ambience.gd")
const LENGTH := 27.0
const Dressing := preload("res://tools/tide_mage/wardrobe.gd")
var fitting := Dressing.new()
var last_option := -1
const FPS := 60
var mix:=Mix.new()
var last_beat := 0
var last_cast := 0.
var last_roll := 0.
var night:=false


func _sfx(sound:AudioStream,db:float,speed:=1.) -> void:
	var player:=AudioStreamPlayer.new()
	player.stream=sound
	player.volume_db=db
	player.pitch_scale=speed
	root.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _finish_sound() -> void:
	for player in root.find_children("*","AudioStreamPlayer",true,false):
		player.stop()
		player.stream=null
	mix.queue_free()
	for i in 12: await process_frame


func _run() -> void:
	_prepare()
	root.add_child(mix)
	fitting.model = hero
	root.add_child(fitting)
	fitting.visible = false
	var fps:=FPS
	if OS.get_cmdline_user_args().has("--draft"): fps=20
	# 渲染管線暖機。交付時剪去開頭這一秒。
	for i in range(-fps,int(LENGTH*fps)):
		var sec:=maxf(0.,float(i)/fps)
		_shot_at(sec)
		mix.update_mix(forest.def,hero.position,1./fps,sky)
		await process_frame
	await _finish_sound()
	print("Tide demo complete, ",fps," FPS")
	quit()


func _animate(t:float, foot:Vector3, angle:float, distance:=0., speed:=0., cast:=0., tumble:=0.) -> void:
	hero.position=foot
	hero.rotation.y=deg_to_rad(angle)
	var phase:=distance/(Pilot.CYCLE_METERS*hero.scale.x)*TAU
	hero.pose(t,phase,speed,cast,tumble)
	var step:=floori(phase/PI)
	if step!=last_beat and speed>.1 and tumble==0.:
		_sfx(Pilot.STEPS[step%2],-13.,1.05)
	last_beat=step
	if last_cast==0. and cast>0.: _sfx(Pilot.CHIME,-10.,1.09)
	if last_cast<.53 and cast>=.53: _sfx(Pilot.STAR,-8.,1.1)
	if last_cast<.84 and cast>=.84: _sfx(Pilot.BLOOM,-11.,1.04)
	if last_roll==0. and tumble>0.: _sfx(Pilot.CLOTH,-8.,.98)
	if last_roll<.84 and tumble>=.84: _sfx(Pilot.STEPS[1],-10.,.85)
	last_cast=cast
	last_roll=tumble


func _clip(u:float) -> float:
	return u if u>0. and u<1. else 0.


func _shot_at(seconds: float) -> void:
	var at:=base
	var t := seconds
	if t>=2.60 and t<8.60:
		_fit(t)
		return
	if t>=8.60:
		if fitting.visible:
			fitting.visible = false
			hero.dress(hero.DEFAULT)
		t -= 6.0
	var eye:=Vector3.UP
	if t<2.6:
		var f:=smoothstep(.15,2.8,t)
		_animate(t,at,10.)
		_camera(at+eye*lerpf(1.19,.744,f),10.+20.*f,6.+4.*f,1.51+2.67*f)
	elif t<5.4:
		var u:=t-2.6
		var d:=u*Pilot.WALK_SPEED
		at+=Vector3.RIGHT*d+Vector3(0,0,-.14*d)
		_animate(t,at,98.,d,1.)
		_camera(at+eye*.731+Vector3.RIGHT*.24,70.-23.*u,12.+3.*u,4.50+u*.31)
	elif t<8.4:
		var u:=t-5.4
		at+=Vector3(4.72,0,-.73)
		var start:=smoothstep(.08,.60,u)
		var widen:=smoothstep(.62,1.74,u)*(1.-.34*smoothstep(2.16,3.,u))
		var cast:=_clip((u-.41)/Pilot.CAST_SECONDS)
		_animate(t,at,11.-79.*start,0.,0.,cast)
		_camera(at+eye*(.761+.09*start)+Vector3.LEFT*(.15+2.35*widen),-12.+u*6.,13.+u*5.,4.69+7.46*widen)
	elif t<11.2:
		# 半速看收杖、屈膝與落地，下一鏡回到試玩速度。
		var u:=t-8.4
		var p:=_clip((u-.60)/(2.*Pilot.ROLL_SECONDS))
		var fraction:=smoothstep(.10,.84,(u-.60)/(2.*Pilot.ROLL_SECONDS))
		at+=Vector3.RIGHT*2.5*fraction
		_animate(t,at,107.,0.,0.,0.,p)
		var f:=smoothstep(.49,1.98,u)
		_camera(base+Vector3.RIGHT*(.60+1.41*f)+eye*(.749-.21*sin(PI*p)),-7.-u*4.,17.,5.4)
	elif t<16.6:
		var u:=t-11.2
		var p:=_clip((u-1.14)/Pilot.ROLL_SECONDS)
		var walk:=minf(u,1.14)+clampf(u-1.78,0.,1.40)
		var travel:=walk*Pilot.WALK_SPEED
		var x:=-4.70+travel+2.50*smoothstep(.10,.84,(u-1.14)/Pilot.ROLL_SECONDS)
		var moving:=1.-smoothstep(1.06,1.19,u)+smoothstep(1.74,1.90,u)-smoothstep(3.05,3.23,u)
		var cast:=_clip((u-3.40)/Pilot.CAST_SECONDS)
		at=Vector3(x,.09*(1.-smoothstep(.90,1.6,x)),0)
		_animate(t,at,90.+11.*smoothstep(3.13,3.4,u),travel,moving,cast,p)
		_camera(at+Vector3(-.28*moving,1.,-2.2),22.,33.,30.,.16)
	elif t<LENGTH:
		if not night:
			night=true
			sky.set_time("night",true)
		var u:=t-16.6
		var wide:=smoothstep(.40,1.89,u)*(1.-smoothstep(2.31,4.44,u))
		var cast:=_clip((u-.54)/(Pilot.CAST_SECONDS*1.40))
		_animate(t,at,26.+69.*smoothstep(.1,.74,u)-84.*smoothstep(2.61,3.83,u),0.,0.,cast)
		_camera(at+eye*.75+Vector3.RIGHT*(.17+2.13*wide),17.-7.*sin(u),15.+6.*wide,4.17+7.53*wide)


func _fit(t: float) -> void:
	fitting.visible = true
	var u := t-2.60
	var states := [hero.BASE, [0,0,0,0,0,0,0,1], [1,0,0,0,0,0,0,1],
		[1,0,0,1,0,1,0,1], [1,0,0,1,1,1,1,1], hero.DEFAULT]
	var idx := mini(5,floori(u))
	if idx!=last_option:
		hero.dress(states[idx])
		last_option = idx
		fitting.queue_redraw()
		_sfx(Pilot.CLOTH,-15.,1.05+.05*idx)
	var angle := 22. + 12.*sin(u*1.07)
	_animate(t,base,angle)
	_camera(base+Vector3.UP*.72+Vector3.RIGHT.rotated(Vector3.UP,deg_to_rad(22.))*.42,22.,7.,4.02)
