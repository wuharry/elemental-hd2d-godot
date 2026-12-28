extends RefCounted
## 森林巫師。完整週期按世界移動距離計算，右腳在 0 前伸，π/2 承重。
const STRIDE := 2.40
const CONTACT := .099
const SIDE_CONTACT := .055
const SOLE := .120*.92 # boots.gd 的鞋底深度，乘上試穿版靴子的垂直倍率。
const TOE := .133 # 前掌和鞋跟著地的前後位置，照鞋底平面量
const HEEL := -.060
const SETTLE_TIME := .28 # 停步時先放下懸空腳，再收支撐腳。
var run := 1.
var leg := .898 # 大腿加小腿，站高和步幅都照它算
var stand_width := .144 # 站定時單腳離身體中線的距離
var _length := STRIDE
var _moving := false
var _settle := 1.
var _support := 0
var _momentum := Vector3.ZERO
var _lean := Vector3.ZERO
var _plants := [Plant.new(),Plant.new()]
var _heading := INF
var _twist := 0.
var _pivot := 0.
var _lead := 1.
var _floor := Vector3.UP
var _slope := 0.


# 腳掌踩下時記住世界落點與鞋尖方向。離地後交還擺腿軌跡，急轉時限制扭踝與跨腿。
class Plant:
	var holding := false
	var at: Vector3
	var heading: float
	var yaw := 0.
	# 上一個行走姿勢，停步時保持受力點直到另一隻腳落地。
	var position := Vector3.ZERO
	var angle := 0.
	var pitch := 0.
	var lift := 0.
	var swing := 0.
	# 腳踝目標在骨盆調高低之前先求出，兩條腿共用同一個身體變換。
	var goal: Vector3
	var shoe: Basis

	func support(hero: Node3D, ankle: Vector3, toe_angle: float, phase: float, contact: float, weight: float) -> Vector3:
		var facing := hero.global_rotation.y
		yaw = toe_angle
		if phase<=contact and not holding:
			at = hero.to_global(ankle)
			heading = facing+yaw
			holding = true
		if phase>=contact+.10: holding = false
		if holding:
			weight *= 1.-smoothstep(contact,contact+.10,phase)
			var diff := hero.to_local(at)-ankle
			diff.y = 0.
			ankle += diff.limit_length(.14)*weight
			yaw += clampf(angle_difference(facing+yaw,heading),-.53,.53)*weight
		return ankle


func reset() -> void:
	_floor = Vector3.UP
	_slope = 0.
	_moving = false
	_settle = 1.
	_lean = Vector3.ZERO
	_momentum = Vector3.ZERO
	_heading = INF
	_twist = 0.
	_pivot = 0.
	for plant: Plant in _plants: plant.holding = false


# 原地瞄準時先由腰帶動，外側腳轉向，再提另一隻腳跟上。跨過 ±π 只取短弧。
func pivot(yaw: float, elapsed: float, aiming: bool) -> void:
	var angle := angle_difference(_heading,yaw) if is_finite(_heading) else 0.
	_heading = yaw
	if not aiming:
		_twist = move_toward(_twist,0.,elapsed*8.)
		if _twist==0.: _pivot = 0.
		return
	# 讓支撐腳跟和前掌都能留在原位。更大幅度的轉向才讓靴底跟著轉，避免膝蓋倒折。
	_twist = clampf(_twist+angle,-1.06,1.06)
	if _pivot==0.:
		if absf(_twist)<.14: return
		_lead = signf(_twist)
	_pivot += elapsed/.32
	if _pivot>=1.:
		_twist = 0.
		_pivot = 0.


# 直接取角色的碰撞平面，進出斜坡時短暫過渡。世界座標避免原地轉向時坡度跟著腳轉。
func follow_floor(normal: Vector3, elapsed: float) -> void:
	var target := normal if normal.y>.70 and normal.y<.99999 else Vector3.UP
	_floor = _floor.lerp(target,1.-exp(-elapsed*28.)).normalized()
	if _floor.y>.999999: _floor = Vector3.UP
	_slope = Vector2(_floor.x,_floor.z).length()/_floor.y


# 以實際移動距離累積步相。起步先縮短步幅，跑開後才完全伸腿。
func advance(travel: Vector3, elapsed: float) -> float:
	var velocity := (travel/elapsed).limit_length(Player.SPEED)
	_momentum = _momentum.lerp(velocity,1.-exp(-elapsed*8.))
	_lean = _lean.lerp((velocity-_momentum)/Player.SPEED,1.-exp(-elapsed*25.))
	var speed := velocity.length()
	if speed<.055:
		if _moving:
			_support = 0 if _plants[0].swing<_plants[1].swing else 1
			_settle = 0.
		_settle = minf(1.,_settle+elapsed/SETTLE_TIME)
		_moving = false
		return 0.
	_settle = 1.
	var length := lerpf(.45,STRIDE,speed/Player.SPEED)
	length *= 1.-.28*_slope
	_length = lerpf(_length,length,1.-exp(-elapsed*23.)) if _moving else length
	_moving = true
	run = smoothstep(.90,1.65,_length)
	return TAU*travel.length()/_length


func lean(hero: Node3D, direction: Vector3, motion: float) -> Vector3:
	var local := hero.basis.orthonormalized().inverse()*_lean
	var tilt := local*.19+direction*motion*lerpf(.036,.117,run)
	return Vector3(tilt.z,0.,-tilt.x)


func stance(stride: float, motion: float, load: float, shoot: float, tuck: float, land: float, wave: float, splay: float) -> Vector3:
	var shift := sin(stride)*motion
	var idle := (1.-motion)*(1.-maxf(load,shoot))
	# 走路單腳撐高，兩腳交替時下沉。跑起來由膝蓋吸收落地衝力，蹬離後才騰空。
	var support := pow(sin(stride),2)
	var height := SOLE+leg*lerpf(.989,lerpf(.924+.044*support,.947-.047*support,run),motion)+.004*wave
	# 橫移多留屈膝空間，避免腿長不足提早離地。
	height -= .043*splay*motion*(1.-run)
	# 爬坡時屈髖、留出下坡側小腿的伸展空間。
	height -= _slope*lerpf(.19,.213,motion)
	height -= (.043*load+.077*shoot)*(1.-.73*motion)
	var hips := Vector3(-.026*idle-lerpf(.048,.022,run)*shift,height,-.03*load+.04*shoot)
	hips.x -= _lead*.022*sin(TAU*_pivot)*smoothstep(0.,.25,absf(_twist))
	return hips.lerp(Vector3(0,.44,-.32),tuck)-Vector3.UP*(.68+.128*land)


# 身體的 +Z 是正前方。右腳跨出時右髖先前送，第二刀由反方向蓄力。
func _hips(hero: Node3D, stride: float, motion: float, direction: Vector3, cast: float) -> void:
	var body: Node3D = hero.j.body
	var drive := cos(stride+.35)*direction.z*lerpf(.062,.092,run)
	body.rotation.y = lerpf(body.rotation.y,drive,motion)
	if hero.sword_action not in [Player.Action.ATTACK,Player.Action.HEAVY]: return
	var reverse := -1. if hero.combo==2 else 1.
	var weight := (1.20 if hero.sword_action==Player.Action.HEAVY else 1.)*(1.-.40*motion)
	# 刀刃在 .50 命中。先以後腳承重、蹬轉，再把重心交回兩腳間。
	var load := smoothstep(0.,.195,cast)*(1.-smoothstep(.195,.39,cast))
	var strike := smoothstep(.21,.45,cast)*(1.-smoothstep(.52,.84,cast))
	var recover := smoothstep(.62,.82,cast)*(1.-smoothstep(.82,1.,cast))
	body.rotation.y += reverse*weight*(-.118*load+.173*strike-.028*recover)
	body.position += weight*Vector3(reverse*(.041*strike-.035*load),
			-.028*load-.019*strike,.051*strike-.021*load-.010*recover)


func apply(hero: Node3D, stride: float, motion: float, direction: Vector3, cast: float, tuck: float) -> void:
	var j: Dictionary = hero.j
	var body: Node3D = j.body
	if tuck==0.: _hips(hero,stride,motion,direction,cast)
	var floor_up := hero.global_basis.orthonormalized().inverse()*_floor
	var incline := Basis(Quaternion(Vector3.UP,floor_up))
	var travel := _length/hero.scale.x
	var splay := absf(direction.x)
	var contact := lerpf(.264,CONTACT,run)
	var lateral_contact := minf(.222,.216*leg/travel-.018)
	lateral_contact = lerpf(lateral_contact,SIDE_CONTACT,run)
	var ground := lerpf(contact,lateral_contact,splay)
	var brace := smoothstep(.0,.36,cast)*(1.-smoothstep(.64,1.,cast))
	var settle := _settle<1. and tuck==0. and _pivot==0.
	var drop := 0.
	for index in 2:
		var side := -1. if index==0 else 1.
		var suffix := "_r" if side<0. else "_l"
		var phase := fposmod(stride/TAU+.25*side,1.)
		# 支撐時腳與地面等速後移，離地後用同一條連續速度曲線帶回前方。
		var reach := travel*(smoothstep(contact,1.-contact,phase)-phase)
		var offset := direction*reach
		# 橫移時兩腳採併步，收腳仍留出鞋寬，避免雙腿在袍下交叉。
		var swing := minf(phase,1.-phase)
		var lateral := _side_step(swing,lateral_contact)*travel*signf(phase-.5)
		offset.x = side*lerpf(lerpf(.104,.090,run),.30,splay)+direction.x*lateral
		offset.z += side*.055*splay
		# 原地施法只撤後腳，前腳不跟著骨盆滑動。
		var step := brace if side<0. else 0.
		var rest := Vector3(side*stand_width+.009-.033*step,0,side*.086-.065*step)
		var ankle := rest.lerp(offset,motion)
		var trailing := direction.z*(1.-2.*smoothstep(.27,.65,phase))
		var lift := smoothstep(lerpf(.255,ground,run),lerpf(.418,.234,run),swing)
		lift *= lerpf(.056,.120,run)*(1.+.26*trailing)
		lift = lerpf(.031*sin(PI*step),lift,motion)
		# 迎地先抬腳尖，受力時整片鞋底貼地，蹬離時繞前掌抬跟。倒退反轉順序。
		var rock := smoothstep(lerpf(.132,.048,run),lerpf(.263,.142,run),swing)
		var pitch := motion*rock*lerpf(1.,1.23,run)*(.087+.291*trailing)
		var yaw := side*lerpf(.349-.085*side,.105,motion)
		var plant: Plant = _plants[index]
		if _moving and motion>.35 and tuck==0.:
			var weight := smoothstep(.35,.88,motion)
			ankle = plant.support(hero,ankle,yaw,swing,minf(.15,ground),weight)
			ankle.x = side*maxf(.075,side*ankle.x)
			yaw = plant.yaw
		else:
			plant.holding = false
		if _moving:
			plant.position = hero.to_global(ankle)
			plant.angle = hero.global_rotation.y+yaw
			plant.pitch = pitch
			plant.lift = lift
			plant.swing = swing
		elif settle:
			var part := clampf(2.*_settle-(1. if index==_support else 0.),0.,1.)
			var blend := smoothstep(0.,1.,part)
			var from := hero.to_local(plant.position)
			# 停步同時掉頭時，關節可及範圍優先，避免兩腳換邊或腳尖朝後。
			from.x = side*maxf(.062,side*from.x)
			ankle = from.lerp(rest,blend)
			var twist := angle_difference(hero.global_rotation.y,plant.angle)
			yaw = lerpf(clampf(twist,-1.18,1.18),side*(.349-.085*side),blend)
			pitch = plant.pitch*(1.-blend)
			lift = plant.lift*(1.-smoothstep(0.,.26,_settle))+.031*pow(sin(PI*part),2)
			lift += .031*sin(PI*step)*blend
		if _twist!=0.:
			var progress := clampf(2.*_pivot-(0. if side==_lead else 1.),0.,1.)
			var lag := -_twist*(1.-smoothstep(0.,1.,progress))
			ankle = ankle.rotated(Vector3.UP,lag)
			yaw += lag
			lift += .045*pow(sin(PI*progress),2)*smoothstep(0.,.25,absf(_twist))
		var turn := Basis(Vector3.UP,yaw)
		var tilt := Basis(Vector3.RIGHT,pitch)
		# 腳跟或前掌著地時繞接觸點滾動，保持鞋底高度與前後位置。
		var sole := Vector3(0,-SOLE,TOE if pitch>0. else HEEL)
		ankle.y = 0.
		var support_height := -floor_up.dot(ankle)/floor_up.y
		ankle.y = support_height+lift
		ankle += incline*(Vector3.UP*SOLE+turn*(sole-tilt*sole))
		plant.goal = ankle-Vector3.UP*.68
		plant.shoe = incline*turn*tilt
		if settle or _pivot>0.:
			# 腳還未收回時先屈膝，否則上身站直會把支撐腳拉離地面。
			var delta: Vector3 = body.transform*j["thigh"+suffix].position-plant.goal
			var full := leg-.001
			drop = maxf(drop,delta.y-sqrt(maxf(0.,full*full-delta.x*delta.x-delta.z*delta.z)))
	body.position.y -= minf(.16,drop)
	var inv := body.transform.inverse()
	for index in 2:
		var plant: Plant = _plants[index]
		var suffix := "_r" if index==0 else "_l"
		_bend(j["thigh"+suffix],j["shin"+suffix],j["foot"+suffix],
				inv*plant.goal,inv.basis*plant.shoe,-1. if index==0 else 1.,tuck)


# 蹬地後逐漸煞住側向速度，再收回身下。另一隻腳同時開始向外跨。
func _side_step(phase: float, contact: float) -> float:
	const BRAKE := .036
	if phase<contact: return phase
	var t := phase-contact
	if t<BRAKE: return phase-.5*t*t/BRAKE
	var progress := (t-BRAKE)/(.5-contact-BRAKE)
	return (contact+.5*BRAKE)*cos(PI*.5*progress)


# 用大腿和小腿的實際長度反算膝蓋。膝尖朝腳尖方向，收身時銜接原翻滾姿勢。
func _bend(thigh: Node3D, shin: Node3D, foot: Node3D, target: Vector3, shoe: Basis, side: float, tuck: float) -> void:
	var a := -shin.position.y
	var b := -foot.position.y
	var delta := target-thigh.position
	var axis := delta.normalized()
	var length := clampf(delta.length(),.06,a+b-.0001)
	var d := (length*length+a*a-b*b)/(2.*length)
	var forward := Vector3(shoe.z.x,0,shoe.z.z).slide(axis).normalized()
	var joint := axis*d+forward*sqrt(maxf(0.,a*a-d*d))
	var upper := Basis(Quaternion(Vector3.DOWN,joint.normalized()))
	var lower := Basis(Quaternion(Vector3.DOWN,(axis*length-joint).normalized()))
	var fold := Basis(Vector3.BACK,side*.28)*Basis(Vector3.RIGHT,-1.93+.12*side)
	thigh.basis = upper.slerp(fold,tuck)
	shin.basis = (upper.inverse()*lower).slerp(Basis(Vector3.RIGHT,2.39),tuck)
	foot.basis = (thigh.basis*shin.basis).inverse()*shoe.slerp(Basis(Vector3.RIGHT,.91),tuck)
