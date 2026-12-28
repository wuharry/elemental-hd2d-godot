extends SceneTree
## godot --headless --path . --script res://tools/tide_mage/wizard_steps_test.gd
const Driver := preload("res://tools/tide_mage/wizard_driver.gd")
const Steps := Driver.Wizard.Steps
const HEEL := Vector3(0,-Steps.SOLE,Steps.HEEL)
const TOE := Vector3(0,-Steps.SOLE,Steps.TOE)
const SPAN := (Steps.TOE-Steps.HEEL)*Driver.SIZE # 鞋底長度，抬腳高度照它算
var failures := 0


class Stage:
	extends Node
	var player := Player.new()
	var rig := CameraRig.new()


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func _init() -> void:
	_start.call_deferred()


func _frame(driver: Driver, dt: float, time: float) -> void:
	# 同一物理幀內手動重播不同的取樣頻率。
	driver._sample_frame = -1
	driver._walk(dt)
	driver.wizard.pose(time,driver._stride,driver._motion,0.,0.)


# 在同一片平地重播路徑，以世界座標的鞋跟、前掌量支撐腳位移和騰空。
func _track(driver: Driver, hz: int, speed: float, direction: Vector3, turn := 0.) -> Dictionary:
	var dt := 1./hz
	var hero := driver.wizard
	var feet := [hero.j.foot_r,hero.j.foot_l]
	var last := [Vector3.INF,Vector3.INF]
	var cycles := 0.
	var air := 0
	var slip := 0.
	var samples := 0
	var high := 0.
	var low := INF
	var separation := INF
	hero.rotation.y = 0.
	driver.player.position = Vector3.ZERO
	driver._last = Vector3.ZERO
	driver._motion = 0.
	driver._stride = 0.
	hero.feet.reset()
	for frame in hz*3:
		hero.rotation.y += turn*dt
		driver.player.position += hero.basis.orthonormalized()*direction*speed*dt
		var prior := driver._stride
		_frame(driver,dt,frame*dt)
		if frame<hz: continue
		cycles += fposmod(driver._stride-prior,TAU)/TAU
		var ground := INF
		for index in 2:
			var foot: Node3D = feet[index]
			var heel := foot.to_global(HEEL)
			var toe := foot.to_global(TOE)
			ground = minf(ground,minf(heel.y,toe.y))
			var phase := driver._stride/TAU-.25-index*.5
			if absf(phase-roundf(phase)) < (.13 if speed<1.5 else .045):
				if last[index]!=Vector3.INF:
					slip = maxf(slip,toe.distance_to(last[index]))
					samples += 1
				last[index] = toe
			else:
				last[index] = Vector3.INF
		if ground>.012: air += 1
		low = minf(low,ground)
		high = maxf(high,ground)
		separation = minf(separation,hero.to_local(feet[1].global_position).x-hero.to_local(feet[0].global_position).x)
	print("%d Hz, v=%.2f %s turn=%.1f, stride %.3f m, air %d/%d, ground [%.3f,%.3f], slip %.2f mm, separation %.3f" %
			[hz,speed,direction,turn,speed*2./cycles,air,2*hz,low,high,slip*1000.,separation])
	_check(samples>0 and separation>.16 and low>-.004,"foot clearance")
	return {"stride":speed*2./cycles,"air":air,"slip":slip}


func _transition(driver: Driver) -> void:
	const DT := 1./60.
	var hero := driver.wizard
	hero.rotation.y = 0.
	hero.feet.reset()
	var lean := 0.
	var brake := 0.
	for frame in 90:
		var speed := Player.SPEED*clampf(minf(frame/6.,(42.-frame)/4.),0.,1.)
		driver.player.position.z += speed*DT
		_frame(driver,DT,frame*DT)
		if frame<15: lean = maxf(lean,hero.j.chest.rotation.x)
		if frame>42: brake = minf(brake,hero.j.chest.rotation.x)
		if frame==35: _check(hero.feet.run>.98,"accelerate into run")
	_check(lean>.13 and brake<-.03,"weight shifts forward then back")
	_check(driver._motion<.001 and absf(hero.j.chest.rotation.x)<.01,"settle on stop")
	var phase := driver._stride
	driver.player.position.z += 18.
	_frame(driver,DT,1.5)
	_check(driver._motion==0. and driver._stride==phase,"teleport releases feet")
	for action: int in [Player.Action.RUSH,Player.Action.ROLL]:
		driver.player.physical.action = action
		driver.player.position.z += .26
		_frame(driver,DT,1.6)
		_check(driver._stride==phase,"action displacement skipped")
	driver.player.physical.cancel()


func _pivot(driver: Driver) -> void:
	const DT := 1./60.
	var hero := driver.wizard
	var origin := driver.player.position
	driver.player.aim_input = Vector2.RIGHT
	for side: float in [-1.,1.]:
		hero.feet.reset()
		if side>0.:
			driver.player.aim_input = Vector2.ZERO
			driver.player.kit.selected = FieldKit.Item.MOUSE
			driver.player.kit.aim = Vector3.RIGHT
		var lead := hero.j.foot_r as Node3D if side<0. else hero.j.foot_l as Node3D
		var other := hero.j.foot_l as Node3D if side<0. else hero.j.foot_r as Node3D
		var first := false
		var second := false
		var start := Vector3.ZERO
		var drift := 0.
		for frame in 40:
			hero.rotation.y = PI+side*(1.-exp(-20.*frame*DT)-.15)
			_frame(driver,DT,frame*DT)
			var up := lead.to_global(Vector3.DOWN*Steps.SOLE).y
			var follows := other.to_global(Vector3.DOWN*Steps.SOLE).y
			if frame<10 and up>.025: first = true
			if frame>10 and follows>.025: second = true
			if frame==0: start = other.to_global(TOE)
			if frame<10: drift = maxf(drift,start.distance_to(other.to_global(TOE)))
			_check(minf(up,follows)<.005,"support during stationary turn")
		_check(first and second and driver.player.position==origin,"aiming steps in place")
		print("Pivot %.0f, support drift %.2f mm"%[side,1000.*drift])
		_check(drift<.001,"pivot stays over support foot")
	driver.player.aim_input = Vector2.ZERO
	driver.player.kit.cancel()


func _rocker(driver: Driver) -> void:
	var hero := driver.wizard
	var boot: Node3D = hero.j.foot_r
	hero.feet.reset()
	hero.rotation.y = 0.
	hero.travel_direction = Vector3.BACK
	hero.feet.advance(Vector3.BACK*.95/60.,1./60.)
	hero.pose(0.,TAU*.02,1.,0.,0.)
	var toe_up := boot.to_global(TOE).y
	_check(absf(boot.to_global(HEEL).y)<.002 and toe_up>.13*SPAN,"heel leads on contact")
	hero.pose(.2,TAU*.25,1.,0.,0.)
	_check(absf(boot.to_global(HEEL).y)+absf(boot.to_global(TOE).y)<.002,"load on whole sole")
	hero.pose(.4,TAU*.48,1.,0.,0.)
	var heel_up := boot.to_global(HEEL).y
	_check(absf(boot.to_global(TOE).y)<.002 and heel_up>.22*SPAN,"push through forefoot")
	print("Walk toe clearance %.1f mm, heel clearance %.1f mm"%[toe_up*1000.,heel_up*1000.])


func _stop(driver: Driver, hz: int) -> void:
	var dt := 1./hz
	var hero := driver.wizard
	var support: Node3D = hero.j.foot_r
	hero.feet.reset()
	hero.rotation.y = 0.
	hero.travel_direction = Vector3.BACK
	driver._stride = 0.
	driver._motion = 0.
	driver._last = driver.player.position
	# 在右腳承重時停步，左腳落下前支撐點保持原位，接著再收右腳。
	for i in hz:
		driver.player.position.z += .95*dt
		_frame(driver,dt,i*dt)
		if driver._stride>=.26*TAU: break
	var toe := support.to_global(TOE)
	var drift := 0.
	var raised := false
	for i in hz/2:
		_frame(driver,dt,1.+i*dt)
		if (i+1)*dt<=.11: drift = maxf(drift,toe.distance_to(support.to_global(TOE)))
		if support.to_global(TOE).y>.014: raised = true
	print("Stop %d Hz, support drift %.2f mm"%[hz,1000.*drift])
	_check(drift<.001 and raised and absf(support.to_global(TOE).y)<.002,"plant, gather then settle")


func _strike(hero: Driver.Wizard) -> void:
	hero.feet.reset()
	hero.change_costume(Driver.Wizard.Look.MOON)
	var leg: Node3D = hero.j.foot_l
	var origin := hero.position
	for combo: int in [1,2,0]:
		hero.combo = combo
		hero.sword_action = Player.Action.HEAVY if combo==0 else Player.Action.ATTACK
		var sign_yaw := -1. if combo==2 else 1.
		hero.pose(0.,0.,0.,0.,0.)
		var planted := leg.to_global(TOE)
		var drift := 0.
		var prep := 0.
		var turn := 0.
		var peak := 0
		for tick in 101:
			hero.pose(0.,0.,0.,tick*.01,0.)
			var yaw: float = hero.j.body.rotation.y*sign_yaw
			if tick<30: prep = minf(prep,yaw)
			if yaw>turn:
				turn = yaw
				peak = tick
			drift = maxf(drift,planted.distance_to(leg.to_global(TOE)))
		print("Combo %d, hip lead %.1f to %.1f deg at %.2f, drift %.2f mm"%
				[combo,rad_to_deg(prep),rad_to_deg(turn),peak*.01,drift*1000.])
		_check(prep<-.07 and turn>.11 and peak<50,"hips lead blade through impact")
		_check(absf(hero.j.body.rotation.y)<.001 and drift<.001,"strike resets over planted lead foot")
		# 移動出刀，讓命中幀落在右腳承重區。量刀刃通過時支撐腳有沒有跟著骨盆扭動。
		hero.feet.reset()
		var step := Vector3.BACK*.95/60.
		var radians := hero.feet.advance(step,1./60.)
		var move: Dictionary = PhysicalCombat.MOVES[hero.sword_action]
		var boot: Node3D = hero.j.foot_r
		var pivot := Vector3.ZERO
		var shift := 0.
		for tick in range(-5,6):
			hero.position = origin+step*tick
			var span: float = move.hit if tick<0 else move.total-move.hit
			var phase := .5+.5*tick/(60.*span)
			hero.pose(0.,PI*.5+tick*radians,1.,phase,0.)
			if tick==-5: pivot = boot.to_global(TOE)
			shift = maxf(shift,pivot.distance_to(boot.to_global(TOE)))
		_check(shift<.001,"support through moving strike")
		hero.position = origin
		hero.feet.reset()
	hero.sword_action = PhysicalCombat.IDLE
	hero.change_costume(Driver.Wizard.Look.VIOLET)


func _stairs(driver: Driver) -> void:
	const Tavern := preload("res://src/world/tavern_pieces.gd")
	var stairs := Tavern.stairs()
	root.add_child(stairs)
	var p := driver.player
	p.motion_3d = true
	p.accept_keyboard = false
	p.position = Vector3(0,Tavern.GALLERY_HEIGHT*.5+.17,Tavern.STAIR_RUN*.5)
	p.velocity = Vector3.ZERO
	driver._last = p.position
	driver._motion = 0.
	var hero := driver.wizard
	hero.feet.reset()
	var normal := Vector3(0,Tavern.STAIR_RUN,Tavern.GALLERY_HEIGHT).normalized()
	for i in 34:
		await physics_frame
		_frame(driver,1./60.,i/60.)
	_check(p.is_on_floor() and p.get_floor_normal().dot(normal)>.999,"standing on inn stairs")
	var error := 0.
	for yaw: float in [0.,PI/2.,PI,-PI/2.]:
		hero.rotation.y = yaw
		_frame(driver,1./60.,.7)
		for boot: Node3D in [hero.j.foot_r,hero.j.foot_l]:
			for z: float in [Steps.HEEL,Steps.TOE]:
				var sole := boot.to_global(Vector3(0,-Steps.SOLE,z))
				error = maxf(error,absf((sole-p.global_position).dot(normal)))
	print("Inn ramp, maximum heel/toe plane error %.2f mm"%(error*1000.))
	_check(error<.006,"shoe contact follows slope in all four directions")
	var start := p.position
	p.move_input = Vector2.UP*.26
	for i in 32:
		await physics_frame
		_frame(driver,1./60.,1.+i/60.)
	_check(p.position.y>start.y+.32 and p.is_on_floor(),"climb ramp without leaving ground")
	p.move_input = Vector2.DOWN*.26
	for i in 40:
		await physics_frame
		_frame(driver,1./60.,2.+i/60.)
	_check(p.position.y<start.y and p.is_on_floor(),"descend ramp without leaving ground")
	stairs.free()


func _start() -> void:
	var stage := Stage.new()
	root.add_child(stage)
	stage.add_child(stage.player)
	var driver := Driver.new(stage)
	driver.wizard = Driver.Wizard.new()
	driver.wizard.scale = Vector3.ONE*Driver.SIZE
	stage.player.add_child(driver.wizard)
	for hz: int in [30,60,120]:
		var phase := .001
		var contacts := 0
		for i in hz:
			contacts += Driver._contacts(phase,TAU/hz)
			phase = fposmod(phase+TAU/hz,TAU)
		_check(contacts==2,"two contacts per stride at %s Hz"%hz)
		for direction: Vector3 in [Vector3.BACK,Vector3.FORWARD,Vector3.LEFT]:
			var walk := _track(driver,hz,.95,direction)
			_check(walk.stride<1. and walk.stride>.7 and walk.air==0,"continuous walking contact")
			_check(walk.slip<.001,"flat walking support")
			var run := _track(driver,hz,Player.SPEED,direction)
			_check(absf(run.stride-Steps.STRIDE)<.002 and run.air>0,"running stride with flight")
			_check(run.slip<.001,"flat running support")
		var curve := _track(driver,hz,.95,Vector3.BACK,1.6)
		_check(curve.slip<.001 and curve.air==0,"plant through turn")
		_stop(driver,hz)
	var previous := 0.
	for speed: float in [.51,1.3,1.68,2.34,2.6,3.2,4.4]:
		var diagonal := _track(driver,60,speed,Vector3(1,0,1).normalized())
		_check(diagonal.stride>previous and diagonal.slip<.001,"diagonal stride and support")
		previous = diagonal.stride
	_transition(driver)
	_pivot(driver)
	_rocker(driver)
	_strike(driver.wizard)
	await _stairs(driver)
	driver.free()
	stage.rig.free()
	stage.free()
	print("Wizard footwork: ","PASS" if failures==0 else "FAIL "+str(failures))
	quit(int(failures!=0))
