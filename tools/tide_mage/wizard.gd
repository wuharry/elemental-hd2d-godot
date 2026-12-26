extends "res://tools/tide_mage/hero.gd"
## 森林實機試穿。沿用試衣間的臉與關節，另做握杖、踏步和翻滾。
const Idle := preload("res://tools/tide_mage/wizard_idle.gd")
const Steps := preload("res://tools/tide_mage/wizard_steps.gd")
const Hat := preload("res://tools/tide_mage/wizard_hat.gd")
const Robe := preload("res://tools/tide_mage/wizard_robe.gd")
const Amber := preload("res://tools/tide_mage/amber_wand.gd")
const Bob := preload("res://tools/tide_mage/wizard_hair.gd")
const TravelHat := preload("res://tools/tide_mage/travel_hat.gd")
const Autumn := preload("res://tools/tide_mage/autumn_robe.gd")
const Tide := preload("res://tools/tide_mage/tide_robe.gd")
const Hood := preload("res://tools/tide_mage/shadow_hood.gd")
const Armor := preload("res://tools/tide_mage/shadow_robe.gd")
const Blade := preload("res://tools/tide_mage/shadow_blade.gd")
enum Look { VIOLET, FOREST, TIDE, MOON, FEATHER }
const LOOKS := ["紫菱法袍","楓林旅裝","雲汐禮裙","月牙夜行","赤翎"]
const ROUND := Hair.Features.ROUND
var idle := Idle.new()
var cloth := preload("res://tools/tide_mage/wizard_cloth.gd").new()
const Presence := preload("res://tools/tide_mage/wizard_presence.gd")
var presence := Presence.new()
var feet := Steps.new()
var hands := preload("res://tools/tide_mage/wizard_hands.gd").new()
var palm := Node3D.new()
var travel_direction := Vector3.BACK
var draw_amount := 1.
var hat := Hat.new()
var robe := Robe.new()
var costume := Look.VIOLET
var sword_action := PhysicalCombat.IDLE
var combo := 0
var _slots: Array
var _closet := {}
var _staff: Node3D
var _blade: Node3D


func _init() -> void:
	hair = Bob.new()


func _build_look(torso: Array, legs: Array) -> void:
	face_shape = ROUND
	hair.build(j.head,face_shape)
	hair.face.set_shader_parameter("forest_wizard",true)
	for index in ROUND+1:
		necks.append(_neck(index))
	_slots = torso+legs
	_dress()
	_equip_wand(Amber.new())
	_staff = wand
	palm.name = "GadgetGrip"
	j.hand_l.add_child(palm)
	idle.build(self)
	_field_materials()


func _field_materials() -> void:
	for mesh: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		mesh.layers = 2
		var surface := mesh.material_override as ShaderMaterial
		if surface and surface.shader==Geo.Toon:
			mesh.set_instance_shader_parameter("outdoors_model",true)


func reset_motion() -> void:
	hands.reset()
	cloth.reset()
	presence = Presence.new()


func grip_item(item: int) -> void:
	hands.item = item
	if costume>=Look.MOON:
		(robe as Armor).grip_item(palm,item,hands.grip(),hands.toss)


func _dress() -> void:
	var parts: Array[Node3D] = []
	robe.build(_anchors(parts,_slots))
	j.head.add_child(hat)
	hat.build()
	parts.append(hat)
	_closet[costume] = {"hat":hat,"robe":robe,"parts":parts}


# 同一組關節只增掛服裝。頭、臉、髮材質及頸部都保留，換回舊衣也不用重做網格。
func change_costume(index: int) -> void:
	if index==costume or index<0 or index>=LOOKS.size(): return
	for part: Node3D in _closet[costume].parts: part.hide()
	wand.hide()
	costume = index
	var shadow := index>=Look.MOON
	if shadow and not _blade:
		_equip_wand(Blade.new())
		_blade = wand
	wand = _blade if shadow else _staff
	wand.show()
	if _closet.has(index):
		hat = _closet[index].hat
		robe = _closet[index].robe
		for part: Node3D in _closet[index].parts: part.show()
	else:
		if shadow:
			var hood := Hood.new()
			var armor := Armor.new()
			hood.variant = index-Look.MOON
			armor.variant = hood.variant
			hat = hood
			robe = armor
		else:
			var travel := TravelHat.new()
			travel.ocean = index==Look.TIDE
			hat = travel
			robe = Tide.new() if travel.ocean else Autumn.new()
		_dress()
		set_proportions(fitted)
		_field_materials()
	idle.reset()


func set_proportions(use_fitted: bool) -> void:
	super.set_proportions(use_fitted)
	head_size = Vector3.ONE*.64


func pose(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	(hair as Bob).travel = travel_direction
	(hair as Bob).wind = cloth.wind
	var watching := maxf(maxf(hands.carry,hands.toss),minf(1.,idle.gaze.length()*10.+idle.reach))
	presence.look_after(t,(1.-watching)*(1.-smoothstep(.0,.12,roll)))
	var curl := smoothstep(0.,.192,roll)*(1.-smoothstep(.818,1.,roll))
	super(t,stride,motion*(1.-curl),cast,roll)


# 兩肩反向跟著腳步擺。起手先帶肩，送杖後才由手腕壓下杖頭。
func _pose_body(wave: float, stride: float, motion: float, cast: float, weight: float, tuck: float, roll: float) -> Basis:
	var land := smoothstep(.65,.80,roll)*(1.-smoothstep(.80,.984,roll))
	if roll>0.:
		# 先蹬地再橫過右肩。中途維持角速度，落腳時減速。
		var u := clampf((roll-.048)/.789,0.,1.)
		var spin := (u*u-pow(maxf(0.,u-.24),2)-pow(maxf(0.,u-.76),2))/(2.*.24*.76)
		j.pivot.basis = Basis(Vector3.BACK,.56*tuck)*Basis(Vector3.RIGHT,TAU*spin)
	var shadow := costume>=Look.MOON
	if shadow and sword_action==Player.Action.SPIN and roll==0.:
		j.pivot.basis = Basis(Vector3.UP,TAU*smoothstep(.19,.87,cast))
	var step := cos(stride)*motion*lerpf(.55,1.,feet.run)
	var load := smoothstep(0.,.36,cast)*(1.-smoothstep(.36,.57,cast))*draw_amount*(1.-tuck)
	var shoot := smoothstep(.32,.555,cast)*(1.-smoothstep(.62,.98,cast))*(1.-tuck)
	var reach_out := smoothstep(.365,.59,cast)*(1.-smoothstep(.66,1.,cast))*(1.-tuck)
	var flick := smoothstep(.402,.617,cast)*(1.-smoothstep(.647,.965,cast))*(1.-tuck)
	var rest := (1.-motion)*(1.-smoothstep(0.,.35,cast)*(1.-smoothstep(.66,1.,cast)))
	j.body.position = feet.stance(stride,motion,load,shoot,tuck,land,wave,absf(travel_direction.x))+idle.hips
	j.body.position.y -= .049*presence.settle
	j.body.rotation = Vector3(0,.045*step,.010*sin(stride)*motion)
	var reverse := shadow and sword_action==Player.Action.ATTACK and combo==2
	var stroke := (-.36*load+.39*shoot)*(-1. if reverse else 1.)
	j.chest.rotation = Vector3(.009*wave-.078*load+.126*shoot+1.27*tuck+.203*land,
			.10*rest-.18*step*(1.-shoot)+stroke,-.023*rest+.007*wave+.068*load-.058*shoot+.12*tuck)+idle.shoulders
	j.chest.rotation += feet.lean(self,travel_direction,motion)*(1.-maxf(tuck,shoot))
	j.chest.rotation.x += .078*presence.settle-.026*presence.breath
	j.chest.rotation.z += .011*presence.breath
	if shadow:
		j.chest.rotation += hands.turn_chest()
		j.body.position.y -= .08*hands.sneak
		j.chest.rotation.y += (-.15*load+.14*shoot)*(-1. if reverse else 1.)
		j.chest.rotation.x += .088*shoot
	j.skirt.rotation.x = .055*motion+.036*load-.59*tuck
	feet.apply(self,stride,motion,travel_direction,cast,tuck)
	var swing := cos(stride-.17)*motion*travel_direction.z*lerpf(.50,1.,feet.run)
	var left := Vector3(.365,-.231+.046*swing,.104+.250*swing)
	left = left.lerp(Vector3(.381+.009*wave,-.312,.091),1.-motion)
	left = left.lerp(Vector3(.42,.016,.386),load).lerp(Vector3(.51,-.14,-.18),reach_out)
	var brace := smoothstep(.005,.151,roll)*(1.-smoothstep(.197,.355,roll))
	left = left.lerp(idle.left,idle.reach)
	# 抬手時先往前送，讓手腕繞過肩膀，再轉成揮手或托星的姿勢。
	left.z += .12*sin(PI*idle.reach)*smoothstep(.30,.41,idle.left.y)
	left = hands.left_hand(left)
	left = left.lerp(Vector3(.402,-.15,.326),tuck)
	var elbow := Vector3(.38,-.30,-1.).lerp(Vector3(.65,-1.,-.48),idle.reach)
	_arm(1.,left.lerp(Vector3(.495,.143,.58),brace),elbow)
	j.hand_l.rotation = Vector3(.095-.12*swing-.22*load,.28,.105-.24*rest)
	if idle.palm>0. or idle.wave>0.:
		var fore: Basis = j.body.basis*j.chest.basis*j.arm_l.basis*j.fore_l.basis
		var open := Basis(Vector3.UP,.68)*Basis(Vector3.RIGHT,-.22)*Basis(Vector3.BACK,-PI/2)*Basis(Vector3.RIGHT,-PI/2)
		if idle.wave>0.:
			open = Basis(Vector3.BACK,PI-.31*sin(9.*idle.elapsed-.36))*Basis(Vector3.UP,1.25)
		var blend := maxf(idle.palm,smoothstep(.32,.92,idle.wave))
		j.hand_l.basis = j.hand_l.basis.slerp(fore.inverse()*open,blend)
	hands.open_palm(j.hand_l,j.body.basis*j.chest.basis*j.arm_l.basis*j.fore_l.basis)
	j.hand_l.position = Vector3.DOWN*PALM*reach-j.hand_l.basis.y*(.049 if shadow else 0.)
	if shadow: grip_item(hands.item)
	var grip := Vector3(-.421,-.089+.011*wave,.310)
	grip += Vector3(-.019*motion,-.028*motion+.028*swing,.063*motion-.1*swing)
	grip = grip.lerp(Vector3(-.472,.123,.222),load).lerp(Vector3(-.302,.152,.631),reach_out)
	grip.y += .085*sin(PI*reach_out)
	grip += idle.grip
	var pitch := .102-.183*motion+.082*motion*cos(stride-.41)
	pitch = lerpf(lerpf(pitch,-.34,load),.955,flick)
	var tilt := .156+.012*wave+.032*motion+.095*load-.196*flick
	var shaft := Basis(Vector3.BACK,tilt+idle.angle.y+hands.lag.y)*Basis(Vector3.RIGHT,pitch+idle.angle.x+hands.lag.x)
	if shadow:
		_blade_grip(cast,motion,swing,tuck,brace)
	else:
		_hold_staff(grip,shaft,tuck,reach_out,brace)
	var nod := .061*presence.inspect+.036*presence.settle-.011*presence.breath
	nod -= presence.horizon*(1.-maxf(load,shoot))*(1.-.52*motion)*(1.-hands.carry)*(1.-idle.reach)*(1.-tuck)
	return Basis.from_euler(Vector3(-.018+.006*wave+.027*motion-.034*load+.049*shoot+nod,
			-.016*step+.054*load-.047*shoot+hands.glance+.046*presence.inspect,.023*load)+idle.head+presence.attention*weight)


# 影武者握點和法杖相同。出刀時將掌心帶出身側，再以腕部引導刀尖劃過前方。
func _blade_grip(phase: float, motion: float, swing: float, tuck: float, brace: float) -> void:
	var move := smoothstep(0.,.30,phase)*(1.-smoothstep(.66,1.,phase))
	var sweep := 2.*smoothstep(.26,.74,phase)-1.
	if combo==2: sweep = -sweep
	var guard := Vector3(-.402,-.167+.026*swing,.213-.082*swing)+idle.grip
	guard += Vector3(-.025,-.068,-.092)*hands.sneak+Vector3(-.064,.012,-.124)*hands.toss
	var target := Vector3(-.237+.328*sweep,.110-.153*sweep,.624-.228*sweep*sweep)
	var yaw := 1.18*sweep
	var pitch := 1.29+.38*sweep
	match sword_action:
		Player.Action.HEAVY:
			target = Vector3(-.297,.154-.31*sweep,.615-.235*sweep*sweep)
			yaw = -.23+.32*sweep
			pitch = 1.29+1.01*sweep
		Player.Action.RUSH, Player.Action.EXECUTE:
			target = Vector3(-.25,.087,.655-.35*maxf(-sweep,0.))
			yaw = .06
			pitch = 1.51-.64*maxf(-sweep,0.)
		Player.Action.SPIN:
			target = Vector3(-.646,.091,.258)
			yaw = -.99
			pitch = 1.52
	var grip := guard.lerp(target,move)
	var aim := lerpf(-.64-.14*motion-hands.lag.y-.28*hands.sneak,yaw,move)
	var lift := lerpf(.76+.19*motion+.082*swing+idle.angle.x+hands.lag.x+.57*hands.sneak,pitch,move)
	var shaft := Basis(Vector3.UP,aim)*Basis(Vector3.RIGHT,lift)
	_hold_staff(grip,shaft,tuck,move,brace)


# 杖軸通過掌心，腕骨在握點後方。先求腕骨，再將手掌相對前臂旋轉，避免轉腕時握點畫圈。
func _hold_staff(grip: Vector3, shaft: Basis, tuck: float, reach_out: float, brace: float) -> void:
	const WRIST := .055
	var chest_space: Basis = (j.body.basis*j.chest.basis).inverse()
	var hand := chest_space*shaft*Basis(Vector3.RIGHT,-PI/2)
	var palm := (chest_space*grip).lerp(Vector3(-.44,-.16,.322)*torso_size,tuck)
	palm = palm.lerp(Vector3(-.464,.235,.566),brace)
	hand = hand.slerp(Basis(Vector3.RIGHT,-PI/2),tuck)
	var pole := Vector3(-.58,-.86,-1.).lerp(Vector3(-.91,.59,-.36),reach_out)
	var wrist := palm+hand.y*WRIST
	if costume>=Look.MOON:
		pole += hand.y*reach_out*.85
	_arm(-1.,wrist/torso_size,pole)
	j.hand_r.basis = (j.arm_r.basis*j.fore_r.basis).inverse()*hand
	# 橫斬先轉肘，腕部過了 40° 再逐漸減小彎折，握點仍在掌心。
	if costume>=Look.MOON:
		var axis: Vector3 = j.hand_r.basis.y
		var excess := axis.angle_to(Vector3.UP)-deg_to_rad(40.)
		if excess>0.:
			var correction := excess-.105*(1.-exp(-excess/.105))
			j.hand_r.basis = Basis(axis.cross(Vector3.UP).normalized(),correction)*j.hand_r.basis
	j.hand_r.position = Vector3.DOWN*PALM*reach-j.hand_r.basis.y*WRIST


# 視線先到，眉梢與上瞼稍後跟上。朝下看時收瞼，抬眼時略提眉，施法或翻滾中止側看。
func _pose_expression(t: float, weight: float, cast: float, roll: float) -> void:
	var cycle := Presence.glance_clock(t)
	var left := smoothstep(1.49,1.59,cycle)*(1.-smoothstep(2.44,2.57,cycle))
	var right := smoothstep(5.25,5.36,cycle)*(1.-smoothstep(5.96,6.09,cycle))
	var settle := smoothstep(1.78,1.88,cycle)
	var gaze := Vector2(-.157+.034*settle,-.062+.023*settle)*left+Vector2(.119,.045)*right
	var soften := smoothstep(1.60,1.81,cycle)*(1.-smoothstep(2.48,2.82,cycle))
	var perk := smoothstep(5.33,5.52,cycle)*(1.-smoothstep(6.01,6.35,cycle))
	var feeling := Vector2(perk-.60*soften,.057*perk-.046*soften)*weight
	var focus := smoothstep(.06,.32,cast)*(1.-smoothstep(.63,.94,cast))
	var release := smoothstep(.43,.55,cast)*(1.-smoothstep(.59,.78,cast))
	var blink := maxf(_blink(cycle-1.43),_blink(cycle-5.10))
	if floori(t/8.3)%4==2: blink = maxf(blink,.86*_blink(cycle-1.69))
	var tuck := smoothstep(.02,.23,roll)*(1.-smoothstep(.73,.96,roll))
	# 起手時先定睛，頭偏轉時眼睛反向補償。放出法術時短暫睜大再放鬆。
	feeling.y += .088*release+.053*idle.accent
	feeling.x += .28*idle.accent
	gaze = gaze*(1.-minf(1.,idle.gaze.length()*10.+idle.reach))+idle.gaze
	var intent := maxf(hands.carry,hands.toss)
	gaze = gaze*weight*(1.-intent)*(1.-smoothstep(.035,.14,absf(presence.lead)))
	gaze += Vector2(presence.lead,0.)+Vector2(.116,-.115)*presence.inspect
	feeling.y -= .035*presence.inspect
	focus = maxf(focus,.52*intent)
	# 先看見、再有反應。收唇與眉眼的時序分開，專注和喘氣時讓出嘴角。
	var engaged := smoothstep(1.72,2.06,cycle)*(1.-smoothstep(2.51,2.94,cycle))
	var calm := .46 if costume<Look.MOON else .19
	var smile := (calm+.15*engaged+.37*perk+.38*idle.accent+.62*idle.wave)*weight
	smile *= (1.-maxf(focus,intent))*(1.-presence.exhale)*(1.-tuck)
	# 平視時嘴角與眼瞼等高，只有轉移視線的表情帶出兩側差異。
	var tilt := (engaged*.63-.41*perk)*smile
	hair.face.set_shader_parameter("response",Vector2(minf(1.,smile),tilt))
	hair.face.set_shader_parameter("feeling",feeling)
	hair.face.set_shader_parameter("glance",gaze+Vector2(-.072*focus+.137*release,.016*focus+.032*release))
	hair.face.set_shader_parameter("blink",maxf(maxf(blink,idle.squint)*(1.-focus),tuck))
	hair.face.set_shader_parameter("focus",focus)
	hair.face.set_shader_parameter("release",maxf(release,.28*presence.exhale))


# 合眼比睜眼快，最低點停留約兩幀。
func _blink(dt: float) -> float:
	return smoothstep(-.077,-.016,dt)*(1.-smoothstep(.018,.132,dt))


func _pose_gear(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	robe.pose(t,stride,motion,cast,roll,idle.reach)
	hat.pose(t,stride,motion,cast,roll)
	cloth.dress(robe,hat,roll)
	if costume>=Look.MOON:
		wand.basis = Basis(Vector3.RIGHT,PI/2)
		wand.visible = true
		_fold_blade(roll)
	wand.pose(t,cast,roll)
	idle.finish(self)


## 右手收刀貼向前臂外側，左手先撐地。保留整把刀的長度及握柄位置。
func _fold_blade(roll: float) -> void:
	var fold := smoothstep(.0,.145,roll)*(1.-smoothstep(.78,1.,roll))
	if fold<=0.: return
	var hand: Node3D = j.hand_r
	var edge := wand.global_basis.orthonormalized()
	var arm := hand.global_position.direction_to(j.fore_r.global_position)
	var side := -global_basis.x.normalized()
	var aim := (arm+side*.80).normalized()
	var height := hand.global_position.y-global_position.y
	var down := clampf((.115-height)/(.77*scale.x),-.92,.42)
	var pitch := clampf(aim.y,down,maxf(.12,minf(.98,(height-.058)/.16)))
	aim = aim.slide(Vector3.UP).normalized()*sqrt(1.-pitch*pitch)+Vector3.UP*pitch
	# 讓護手與刀背平行掠過地面。以角色前方決定刃面，避免手腕轉過半圈翻面。
	var across := Vector3.UP.cross(aim).normalized()
	var flat := Basis(aim.cross(across),aim,across)
	wand.global_basis = edge.slerp(flat,fold).scaled(Vector3.ONE*scale.x)


# 五套服裝分別量帽簷、肩披、袖口、靴底的接地高度，按 Look 排列。
# 值為模型空間的旋轉中心高度。換裝後用 wizard_ground_test 再量一次。
const ROLL_HEIGHT := [
	[.680,.686,.685,.666,.646,.649,.651,.622,.575,.586,.578,.495,.425,.408,.371,.294,.242,.345,.423,
		.480,.582,.660,.703,.710,.691,.687,.758,.805,.790,.747,.692,.652,.650,.672,.688,.680,.680],
	[.680,.686,.685,.666,.646,.650,.650,.623,.579,.529,.529,.461,.421,.397,.351,.269,.280,.342,.418,
		.492,.549,.570,.623,.681,.692,.686,.758,.805,.790,.747,.692,.652,.650,.672,.688,.680,.680],
	[.680,.686,.684,.660,.635,.630,.619,.603,.583,.585,.579,.496,.420,.402,.369,.295,.232,.335,.411,
		.472,.584,.676,.730,.748,.714,.679,.737,.784,.769,.728,.675,.640,.642,.668,.687,.680,.680],
	[.680,.686,.685,.666,.646,.650,.649,.625,.590,.466,.485,.461,.394,.351,.334,.319,.319,.410,.468,
		.490,.508,.555,.627,.680,.692,.687,.758,.805,.790,.747,.692,.652,.650,.672,.688,.680,.680],
	[.680,.686,.685,.666,.646,.650,.650,.617,.613,.411,.335,.358,.320,.289,.265,.226,.246,.332,.414,
		.478,.513,.554,.627,.680,.692,.687,.758,.805,.790,.747,.692,.652,.650,.672,.688,.680,.680],
]


# 三次 B 樣條在交接時平順過渡，不會在最低點從帽簷換到肩膀時整個人彈起。
func _ground(_tuck: float, roll: float) -> void:
	var heights: Array = ROLL_HEIGHT[costume]
	var p := roll*(heights.size()-1)
	var i := mini(floori(p),heights.size()-2)
	var u := p-i
	var v := 1.-u
	var y: float = heights[maxi(i-1,0)]*v*v*v + heights[i]*(4.-6.*u*u+3.*u*u*u)
	y += heights[i+1]*(4.-6.*v*v+3.*v*v*v) + heights[mini(i+2,heights.size()-1)]*u*u*u
	# 右拳撐地時護手比手套厚，提前抬高肩膀給刀柄留空。
	var guard := 0.
	if costume>=Look.MOON:
		guard = .024*(1.-smoothstep(.008,.056,absf(roll-.222)))
		guard += .016*(1.-smoothstep(.043,.092,absf(roll-.65)))
	j.pivot.position.y = y/6.+guard
