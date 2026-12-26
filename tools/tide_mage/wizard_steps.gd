extends RefCounted
## 森林巫師。完整週期按世界移動距離計算，右腳在 0 前伸，π/2 承重。
const STRIDE := 2.80
const CONTACT := .115
const SIDE_CONTACT := .055
const SOLE := .120*.92 # boots.gd 的鞋底深度，乘上試穿版靴子的垂直倍率。


func stance(stride: float, motion: float, load: float, shoot: float, tuck: float, land: float, wave: float) -> Vector3:
	var shift := sin(stride)*motion
	var idle := (1.-motion)*(1.-maxf(load,shoot))
	var height := lerpf(1.133,1.09-.049*pow(sin(stride),2),motion)+.004*wave
	height -= (.043*load+.077*shoot)*(1.-.73*motion)
	var hips := Vector3(-.026*idle-.022*shift,height,-.03*load+.04*shoot)
	return hips.lerp(Vector3(0,.44,-.32),tuck)-Vector3.UP*(.68+.128*land)


func apply(hero: Node3D, stride: float, motion: float, direction: Vector3, cast: float, tuck: float) -> void:
	var j: Dictionary = hero.j
	var body: Node3D = j.body
	var travel := STRIDE/hero.scale.x
	var brace := smoothstep(.0,.36,cast)*(1.-smoothstep(.64,1.,cast))
	for side: float in [-1.,1.]:
		var suffix := "_r" if side<0. else "_l"
		var phase := fposmod(stride/TAU+.25*side,1.)
		# 支撐時腳與地面等速後移，離地後用同一條連續速度曲線帶回前方。
		var reach := travel*(smoothstep(CONTACT,1.-CONTACT,phase)-phase)
		var offset := direction*reach
		# 橫移時兩腳採併步，收腳仍留出鞋寬，避免雙腿在袍下交叉。
		var splay := absf(direction.x)
		var contact := lerpf(CONTACT,SIDE_CONTACT,splay)
		var swing := minf(phase,1.-phase)
		var lateral := _side_step(swing,contact)*travel*signf(phase-.5)
		offset.x = side*(.112+.208*splay)+direction.x*lateral
		offset.z += side*.055*splay
		# 原地施法只撤後腳，前腳不跟著骨盆滑動。
		var step := brace if side<0. else 0.
		var rest := Vector3(side*.144+.009-.033*step,0,side*.086-.065*step)
		var ankle := rest.lerp(offset,motion)
		var trailing := direction.z*(1.-2.*smoothstep(.27,.65,phase))
		var lift := smoothstep(contact,.234,swing)*(.134+.035*trailing)
		var pitch := motion*smoothstep(.048,.173,swing)*(.126+.33*trailing)
		var yaw := side*lerpf(.349-.085*side,.105,motion)
		var turn := Basis(Vector3.UP,yaw)
		var tilt := Basis(Vector3.RIGHT,pitch)
		# 腳跟或前掌著地時繞接觸點滾動，保持鞋底高度與前後位置。
		var sole := Vector3(0,-SOLE,.176 if pitch>0. else -.079)
		ankle.y = SOLE+lerpf(.031*sin(PI*step),lift,motion)
		ankle += turn*(sole-tilt*sole)
		var target := body.transform.inverse()*(ankle-Vector3.UP*.68)
		var shoe := body.basis.inverse()*turn*tilt
		_bend(j["thigh"+suffix],j["shin"+suffix],j["foot"+suffix],target,shoe,side,tuck)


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
