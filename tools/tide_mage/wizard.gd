extends "res://tools/tide_mage/hero.gd"
## 森林實機試穿。沿用試衣間的臉、身形與關節，另做握杖、踏步和翻滾。
const Idle := preload("res://tools/tide_mage/wizard_idle.gd")
const Steps := preload("res://tools/tide_mage/wizard_steps.gd")
const Hat := preload("res://tools/tide_mage/wizard_hat.gd")
const Robe := preload("res://tools/tide_mage/wizard_robe.gd")
const Amber := preload("res://tools/tide_mage/amber_wand.gd")
const TravelHat := preload("res://tools/tide_mage/travel_hat.gd")
const Autumn := preload("res://tools/tide_mage/autumn_robe.gd")
const Tide := preload("res://tools/tide_mage/tide_robe.gd")
const Hood := preload("res://tools/tide_mage/shadow_hood.gd")
const Armor := preload("res://tools/tide_mage/shadow_robe.gd")
const Blade := preload("res://tools/tide_mage/shadow_blade.gd")
enum Look { VIOLET, FOREST, TIDE, MOON, FEATHER }
const LOOKS := ["紫菱法袍","楓林旅裝","雲汐禮裙","月牙夜行","赤翎"]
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
var _legs := {}


func _init() -> void:
	hair = Hair.new()
	feet.stand_width = .098


func _build_look(torso: Array, legs: Array) -> void:
	hair.build(j.head)
	neck = _neck()
	_slots = torso+legs
	_dress()
	_equip_wand(Amber.new())
	_staff = wand
	palm.name = "GadgetGrip"
	j.hand_l.add_child(palm)
	idle.build(self)
	_paint()


func _paint() -> void:
	super()
	for mesh: MeshInstance3D in find_children("*","MeshInstance3D",true,false): mesh.layers = 2


# 長襪和靴子帶一道寬反光，和霧面的袍子分開。
func _finish_of(mesh: MeshInstance3D, surface: ShaderMaterial) -> String:
	var finish := super(mesh,surface)
	return "leather" if finish=="cloth" and _legs.has(mesh.get_parent()) else finish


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
	for i in _slots.size(): _restyle(_slots[i],parts[i])
	_restyle("hat",hat)
	# 尖帽往後推一點，遊戲鏡頭俯視時帽簷不會蓋住眼睛。
	if costume<=Look.TIDE: hat.rotation.x = -.09


# 換上這套服裝的動漫色票，順便沿骨頭收窄四肢。
func _restyle(slot: String, root: Node3D) -> void:
	var key := slot.get_slice("_",0)
	if key in ["thigh","shin","foot"]: _legs[root] = true
	for part: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var recolor := Callable()
		if costume==Look.VIOLET and slot=="skirt": recolor = Dress.pleat
		elif costume<=Look.TIDE and part.get_parent().name=="Fold": recolor = Dress.crown.bind(costume)
		Dress.rework(part,costume,key,_tints,_limb_fit(key),recolor)
		# 裙襬和披肩落在腿上、手臂上的影子。
		if key=="thigh": part.set_instance_shader_parameter("cast_line",Vector4(1.,-.235,.012,3.))
		elif key=="arm" and costume==Look.VIOLET: part.set_instance_shader_parameter("cast_line",Vector4(1.,-.135,.010,2.))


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
		fit_body()
		_paint()
	# 羽飾蓋不住頭頂，不畫帽簷的落影。
	hair.hair_material.set_shader_parameter("brim",9. if index==Look.FEATHER else .368)
	idle.reset()


func fit_body() -> void:
	super()
	feet.leg = thigh_length+shin_length
	# 手套的抓握是貼著道具外殼量的，影武者的手掌維持原尺寸，手指才不會陷進道具。
	for look: int in _closet:
		if look<Look.MOON: continue
		for slot in ["hand_r","hand_l"]: _closet[look].parts[_slots.find(slot)].scale = Vector3(.88,.90,.88)


func pose(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	hair.travel = travel_direction
	hair.wind = cloth.wind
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
	var nod := .036*presence.settle-.011*presence.breath
	nod -= presence.horizon*(1.-maxf(load,shoot))*(1.-.52*motion)*(1.-hands.carry)*(1.-idle.reach)*(1.-tuck)
	var inspect := presence.inspect_turn*smoothstep(0.,.76,hands.carry)*(1.-maxf(tuck,maxf(load,shoot)))
	var turn := Vector3.ZERO
	if inspect>0.:
		# 在軀幹扭轉前的座標系看向握點。只由頸部分擔一部分偏角，餘下交給眼睛。
		var hand: Vector3 = j.pivot.global_basis.inverse()*(palm.global_position-j.head.global_position)
		hand.y -= .21*head_size.y
		turn.x = clampf(-.40*atan2(hand.y,Vector2(hand.x,hand.z).length()),-.08,.214)
		turn.y = clampf(.43*atan2(hand.x,maxf(.04,hand.z)),-.397,.397)
	return Basis.from_euler(Vector3(-.018+.006*wave+.027*motion-.034*load+.049*shoot+nod,
			-.016*step+.054*load-.047*shoot+hands.glance,.023*load)+idle.head+presence.attention*weight+turn*inspect)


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
	# 出手先轉肘，腕部過了 40° 再逐漸減小彎折，握點仍在掌心。
	var axis: Vector3 = j.hand_r.basis.y
	var excess := axis.angle_to(Vector3.UP)-deg_to_rad(40.)
	if excess>0.:
		var correction := excess-.105*(1.-exp(-excess/.105))
		j.hand_r.basis = Basis(axis.cross(Vector3.UP).normalized(),correction)*j.hand_r.basis
	j.hand_r.position = Vector3.DOWN*PALM*reach-j.hand_r.basis.y*WRIST


# 在兩次張望之間短促移焦，停穩一段時間再回正，避免眼睛沿著正弦曲線來回飄。
func _fixation(cycle: float) -> Vector2:
	var first := smoothstep(.68,.735,cycle)*(1.-smoothstep(1.06,1.13,cycle))
	var next := smoothstep(3.74,3.81,cycle)*(1.-smoothstep(4.49,4.56,cycle))
	return Vector2(.033,-.014)*first+Vector2(-.022,.019)*next


# 手臂與頭已完成本幀擺姿。用兩眼中點到握點的方向，分開求水平與垂直偏角。
func _palm_gaze() -> Vector2:
	var target: Vector3 = j.head.to_local(palm.global_position)-Vector3(0.,.210,.17)
	var forward := maxf(.04,target.z)
	var yaw := atan2(target.x,forward)
	var pitch := atan2(target.y,Vector2(target.x,forward).length())
	return Vector2(clampf(.37*yaw,-.34,.34),clampf(.46*pitch,-.23,.128))


# 視線先到，眉梢與上瞼稍後跟上。朝下看時收瞼，抬眼時略提眉，施法或翻滾中止側看。
func _pose_expression(t: float, weight: float, cast: float, roll: float) -> void:
	var cycle := Presence.glance_clock(t)
	var left := smoothstep(1.49,1.59,cycle)*(1.-smoothstep(2.44,2.57,cycle))
	var right := smoothstep(5.25,5.36,cycle)*(1.-smoothstep(5.96,6.09,cycle))
	var settle := smoothstep(1.78,1.88,cycle)
	var gaze := Vector2(-.157+.034*settle,-.062+.023*settle)*left+Vector2(.119,.045)*right
	gaze += _fixation(cycle)
	var soften := smoothstep(1.60,1.81,cycle)*(1.-smoothstep(2.48,2.82,cycle))
	var perk := smoothstep(5.33,5.52,cycle)*(1.-smoothstep(6.01,6.35,cycle))
	var intent := maxf(hands.carry,hands.toss)
	var feeling := Vector2(perk-.60*soften,.057*perk-.046*soften)*weight*(1.-intent)
	var focus := smoothstep(.06,.32,cast)*(1.-smoothstep(.63,.94,cast))
	var release := smoothstep(.43,.55,cast)*(1.-smoothstep(.59,.78,cast))
	var blink := maxf(_blink(cycle-1.43),_blink(cycle-5.10))
	if floori(t/8.3)%4==2: blink = maxf(blink,.86*_blink(cycle-1.69))
	var tuck := smoothstep(.02,.23,roll)*(1.-smoothstep(.73,.96,roll))
	# 起手時先定睛，頭偏轉時眼睛反向補償。放出法術時短暫睜大再放鬆。
	var wonder := idle.accent*weight*(1.-maxf(intent,tuck))*(1.-idle.wave)*(1.-focus)
	# 忽然抬眼時保留眉毛的上揚，送杖則先放開蓄力時壓低的上瞼。
	feeling.y += .32*release+.336*wonder
	feeling.x += .14*wonder
	gaze = gaze*(1.-minf(1.,idle.gaze.length()*10.+idle.reach))+idle.gaze
	gaze = gaze*weight*(1.-intent)*(1.-smoothstep(.035,.14,absf(presence.lead)))
	gaze.x += presence.lead
	var inspect := presence.inspect*smoothstep(0.,.51,hands.carry)*(1.-hands.toss)*(1.-tuck)*(1.-focus)
	if inspect>0.:
		gaze = gaze.lerp(_palm_gaze(),inspect)
		feeling.y -= .028*inspect
	if focus>0.:
		var ahead: Vector3 = j.head.global_basis.orthonormalized().transposed()*global_basis.z.normalized()
		gaze = gaze.lerp(Vector2(clampf(ahead.x*1.31,-.19,.19),clampf(ahead.y,-.084,.108)),focus)
	focus = maxf(focus,.52*intent)
	# 先看見、再有反應。收唇與眉眼的時序分開，專注和喘氣時讓出嘴角。
	var engaged := smoothstep(1.72,2.06,cycle)*(1.-smoothstep(2.51,2.94,cycle))
	var calm := .32 if costume<Look.MOON else .15
	var smile := (calm+.18*engaged+.37*perk+.76*idle.wave)*weight
	smile *= 1.-.85*wonder
	smile *= (1.-maxf(focus,intent))*(1.-presence.exhale)*(1.-tuck)
	smile = clampf(smile,0.,1.)
	# 平視時嘴角與眼瞼等高，只有轉移視線的表情帶出兩側差異。
	var tilt := (engaged*.63-.41*perk)*smile
	hair.face.set_shader_parameter("response",Vector2(smile,tilt))
	hair.face.set_shader_parameter("feeling",feeling)
	hair.face.set_shader_parameter("glance",gaze)
	hair.face.set_shader_parameter("near_focus",inspect)
	hair.face.set_shader_parameter("blink",maxf(maxf(blink,idle.squint)*(1.-focus),tuck))
	hair.face.set_shader_parameter("focus",focus)
	# 吐氣收圓，送杖時張開發聲。嘴角、唇寬和下顎在臉面與輪廓共用同一組權重。
	var purse := clampf(presence.exhale,0.,1.)*(1.-maxf(focus,tuck))*(1.-release)
	var opening := maxf(release,maxf(.26*purse,.23*wonder))*(1.-tuck)
	# 微笑先抬嘴角，再往兩邊展開。驚訝時唇部放鬆，蓄力時嘴角收緊。
	var spread := smoothstep(.30,.97,smile)
	var half_width := lerpf(15.8+4.12*spread-1.05*focus,15.15,opening)
	half_width = lerpf(half_width,10.8,wonder)
	var lips := Vector4(lerpf(half_width,7.55,purse),4.53*smile-1.06*focus,1.34*tilt,purse)
	for surface: ShaderMaterial in [hair.face,hair.face.next_pass]:
		surface.set_shader_parameter("lip_shape",lips)
		surface.set_shader_parameter("release",opening)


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
# 值為模型空間的旋轉中心高度。身形或服裝改動後，用 wizard_ground_test 再量一次。
const ROLL_HEIGHT := [
	[.680,.686,.683,.661,.625,.607,.568,.556,.581,.596,.583,.509,.409,.386,.351,.285,.226,.273,.339,
		.422,.526,.597,.643,.653,.664,.671,.659,.685,.692,.668,.639,.626,.640,.669,.684,.684,.680],
	[.680,.686,.683,.661,.625,.608,.566,.559,.579,.535,.536,.464,.399,.377,.336,.256,.245,.302,.359,
		.448,.484,.525,.600,.651,.666,.670,.659,.685,.692,.668,.639,.626,.640,.669,.684,.684,.680],
	[.680,.686,.683,.656,.616,.594,.543,.553,.584,.596,.583,.510,.406,.379,.346,.292,.204,.244,.329,
		.434,.552,.634,.692,.706,.673,.668,.660,.667,.677,.653,.627,.616,.633,.666,.684,.684,.680],
	[.680,.686,.683,.661,.625,.608,.565,.571,.580,.457,.475,.439,.365,.317,.297,.285,.288,.379,.436,
		.471,.463,.518,.604,.651,.667,.664,.687,.702,.687,.670,.638,.626,.640,.669,.684,.684,.680],
	[.680,.686,.683,.661,.625,.607,.567,.564,.598,.409,.281,.292,.262,.233,.225,.181,.227,.302,.334,
		.395,.455,.522,.603,.651,.667,.664,.687,.702,.687,.670,.638,.626,.640,.669,.684,.684,.680],
]


func _ground(roll: float) -> void:
	# 右拳撐地時護手比手套厚，提前抬高肩膀給刀柄留空。
	var guard := 0.
	if costume>=Look.MOON:
		guard = .024*(1.-smoothstep(.008,.056,absf(roll-.222)))
		guard += .016*(1.-smoothstep(.043,.092,absf(roll-.65)))
	j.pivot.position.y = _roll_height(ROLL_HEIGHT[costume],roll)+guard
