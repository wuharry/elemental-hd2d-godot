extends Node3D
## 星潮法師。身體關節共用，裝備分別掛在自己的關節座標，+Z 為正前方。
const Hair := preload("res://tools/tide_mage/coiffure.gd")
const Geo := preload("res://tools/tide_mage/mesh.gd")
const Mantle := preload("res://tools/tide_mage/mantle.gd")
const Tailor := preload("res://tools/tide_mage/outfit.gd")
const Pupil := preload("res://tools/tide_mage/apprentice.gd")
const Boots := preload("res://tools/tide_mage/boots.gd")
const Wand := preload("res://tools/tide_mage/astrolabe.gd")
const THIGH := .435
const SHIN := .406
const PALM := .294
const ARM := .304
const DEFAULT := [2,0,0,2,0,2,1,0]
const INK_BOB := [0,0,0,2,0,2,1,2]
const BASE := [0,0,0,0,0,0,0,0]
const FACE_NAMES := ["原版","斜收","柔弧"]
const CHOICES := [
	["羽切短髮","高束馬尾","海霧長髮"],["自然","專注","開懷"],["無帽","星徽軍帽"],
	["見習短衣","巡星禮服","月潮紗衣"],["無披肩","緋紅圍巾"],["繫帶短靴","騎士長靴","流羽輕靴"],["木芯短杖","星軌長杖"],["霜銀","栗紅","墨藍"]
]
var j := {}
var hair := Hair.new()
var outfit := Tailor.new()
var mantle: Mantle
var silk: Array[Node3D] = []
var silk_boots: Array[Node3D] = []
var wand: Node3D
var clothing: Array[Node3D] = []
var tall: Array[Node3D] = []
var short: Array[Node3D] = []
var style := DEFAULT.duplicate()
var face_shape := 2
var necks: Array[MeshInstance3D] = []
var _neck_turn := Basis.IDENTITY
var fitted := false
var mounts := {}
var thigh_length := THIGH
var shin_length := SHIN
var head_size := Vector3.ONE*.70
var torso_size := Vector3.ONE
var reach := 1.


func _joint(parent: Node3D, key: String, at: Vector3) -> void:
	var bone := Node3D.new()
	bone.name = key
	parent.add_child(bone)
	bone.position = at
	j[key] = bone


func _anchors(parts: Array[Node3D], names: Array) -> Dictionary:
	var sockets := {}
	for key in names:
		var slot := Node3D.new()
		j[key].add_child(slot)
		parts.append(slot)
		if not mounts.has(key): mounts[key] = []
		mounts[key].append(slot)
		sockets[key] = slot
	return sockets


func _ready() -> void:
	_joint(self,"pivot",Vector3(0,.68,0))
	_joint(j.pivot,"body",Vector3(0,.275,0))
	_joint(j.body,"skirt",Vector3.ZERO)
	_joint(j.body,"chest",Vector3(0,.222,0))
	_joint(j.chest,"head",Vector3(0,.371,.005))
	var legs := []
	var torso := ["body", "chest", "skirt"]
	for side in [-1.,1.]:
		var suffix := "_r" if side<0 else "_l"
		_joint(j.chest,"arm"+suffix,Vector3(.204*side,.265,0))
		_joint(j["arm"+suffix],"fore"+suffix,Vector3(0,-ARM,0))
		_joint(j["fore"+suffix],"hand"+suffix,Vector3(0,-PALM,0))
		_joint(j.body,"thigh"+suffix,Vector3(.100*side,-.006,0))
		_joint(j["thigh"+suffix],"shin"+suffix,Vector3(0,-THIGH,0))
		_joint(j["shin"+suffix],"foot"+suffix,Vector3(0,-SHIN,0))
		for part in ["arm","fore","hand"]: torso.append(part+suffix)
		for part in ["thigh","shin","foot"]: legs.append(part+suffix)
	_build_look(torso,legs)
	set_proportions(true)
	pose(0,0,0,0,0)


func _build_look(torso: Array, legs: Array) -> void:
	mantle = Mantle.new()
	outfit.build(_anchors([],torso))
	mantle.build(_anchors(silk,torso))
	Pupil.new().build(_anchors(clothing,torso))
	var boots := Boots.new()
	boots.build(_anchors(tall,legs))
	boots.build_basic(_anchors(short,legs))
	boots.build_silk(_anchors(silk_boots,legs))
	hair.build(j.head,face_shape)
	for index in FACE_NAMES.size():
		necks.append(_neck(index))
	_equip_wand(Wand.new())
	dress(DEFAULT)


func _equip_wand(weapon: Node3D) -> void:
	wand = weapon
	j.hand_r.add_child(wand)
	wand.build()


# 只改服裝掛點和關節間距。各段依自身長度計算，避免讓上臂縮放一路傳進手和杖頭。
func _size_parts(slot: String, size: Vector3) -> void:
	for n: Node3D in mounts[slot]: n.scale = size if fitted else Vector3.ONE


func set_proportions(use_fitted: bool) -> void:
	fitted = use_fitted
	# 等比圓潤頭殼（約 6.4 頭身勻稱比例，不壓扁也不變小針頭），服裝與肩膀結構維持原樣。
	head_size = Vector3(.548,.548,.548) if fitted else Vector3.ONE*.70
	torso_size = Vector3(.835,.985,.875) if fitted else Vector3.ONE
	thigh_length = .492 if fitted else THIGH
	shin_length = .542 if fitted else SHIN
	reach = 1.085 if fitted else 1.
	j.chest.position.y = .222*torso_size.y
	j.head.position.y = (.376 if fitted else .352)*torso_size.y
	_fit_neck()
	for part in ["body","chest","skirt"]: _size_parts(part,torso_size)
	for side: float in [-1.,1.]:
		var suffix := "_r" if side<0 else "_l"
		j["arm"+suffix].position = Vector3(.204*side,.265,0)*torso_size
		j["fore"+suffix].position.y = -ARM*reach
		j["hand"+suffix].position.y = -PALM*reach
		for part in ["arm","fore"]:
			_size_parts(part+suffix,Vector3(.82,reach,.83))
		_size_parts("hand"+suffix,Vector3(.88,.90,.88))
		j["thigh"+suffix].position.x = side*(.086 if fitted else .100)
		j["shin"+suffix].position.y = -thigh_length
		j["foot"+suffix].position.y = -shin_length
		_size_parts("thigh"+suffix,Vector3(.835,thigh_length/THIGH,.845))
		_size_parts("shin"+suffix,Vector3(.84,shin_length/SHIN,.85))
		_size_parts("foot"+suffix,Vector3(.88,.92,.90) if fitted else Vector3.ONE)


# 從領口往上，前頸逐漸向前轉進下巴底下，側頸沿下顎斜升到耳後。
# 同一排頂點在不同角度有不同高度，避免喉前轉折沿著整圈脖子形成橫紋。
func _neck(index: int) -> MeshInstance3D:
	var skin := Geo.new(j.chest,"skin")
	var rows := []
	var colors := []
	var chin_y: float = [.405,.414,.404,.3993][index]
	var reach_z: float = [.023,.026,.019,.014][index]
	var rounded := index==Hair.Features.ROUND
	for step in range(-8,42):
		var t := step/32.
		var u := clampf(t,0.,1.)
		var base := maxf(-4.*t,0.)
		var rise := u*u
		var flare := rise*rise
		var width := .045+.016*base*base+.009*flare
		var depth := .045+.014*base*base+.009*flare
		var lean := .001+.007*u
		if rounded:
			# 頸根收在領內，前頸傾向下巴，後頸在髮際下略往內收。
			# 頦下略往外接，下段朝領口展開，避免轉到斜側時側頸呈直筒。
			width = .046+.011*base*base+.005*pow(1.-u,3.)+.015*rise+.003*flare
			depth = .051+.008*base*base+.004*rise
			lean = .005+.024*u-.012*rise-.003*base*base-.0011*sin(PI*u)
		var row := []
		var color := []
		for i in 65:
			var a := TAU*i/64.
			var f := cos(a)
			# 前緣漸近水平，後緣留在頭殼內。兩側保留圓滑的頸部截面。
			var top := lerpf(chin_y,.507,.5-.5*f)
			if rounded: top += .012*(1.-f*f)
			var y := .342-.046*base+.107*u+(top-.449)*rise
			var z := depth*f+lean+reach_z*flare*maxf(f,0.)
			# 把上緣收進頭殼內，避免斜視或抬頭時看到開口的背面。
			var join := maxf(t-1.,0.)
			y += (.107+2.*(top-.449))*join+.65*join*join
			z += .01*f*join
			row.append(Vector3(width*sin(a),y,z))
			color.append(Color("f8d6c2").lerp(Color("da9d93"),smoothstep(.350,.405,y)))
		rows.append(row)
		colors.append(color)
	skin.grid(rows,colors)
	# 上段法線逐漸朝向頦下，讓下顎的陰影延伸到頸側。陰影邊緣隨喉部高度抬升。
	for i in skin._v.size():
		var p := skin._v[i]
		var contact := smoothstep(.393,.436,p.y+.50*p.z-.18*absf(p.x))
		var below := Vector3(p.x*4.,-1.,-.23).normalized()
		if rounded:
			contact = smoothstep(.407,.440,p.y+.37*p.z-.25*absf(p.x))
		skin._n[i] = skin._n[i].lerp(below,contact*.75).normalized()
	return skin.finish_with_outline(.35,Color("a95b60"))


func _fit_neck() -> void:
	for index in necks.size():
		necks[index].visible = index==face_shape
	j.head.position.z = .002 if face_shape>=2 else .005
	_align_neck()


# 換臉或暫停近拍時也要套用同一個轉頭角度。
func _align_neck() -> void:
	var pivot: Vector3 = j.head.position
	var base_y := 0. if fitted else -.016
	necks[face_shape].transform = Transform3D(_neck_turn.scaled_local(torso_size),
			pivot-_neck_turn*(pivot-Vector3.UP*base_y))


func set_face_shape(index: int) -> void:
	assert(index>=0 and (not hair.face or hair.face_meshes.has(index)))
	face_shape = index
	if hair.face:
		hair.set_face_shape(index)
		_fit_neck()


func dress(options: Array) -> void:
	assert(options.size() == CHOICES.size())
	style = options.duplicate()
	hair.set_style(style[0],style[1],style[2] == 1)
	outfit.set_gear(style[3] == 1,style[4] == 1)
	for n in clothing: n.visible = style[3] == 0
	for n in silk: n.visible = style[3] == 2
	for n in silk_boots: n.visible = style[5] == 2
	for n in tall: n.visible = style[5] == 1
	for n in short: n.visible = style[5] == 0
	wand.equip(style[6] == 1)
	hair.set_color(style[7])
	hair.face.set_shader_parameter("cut",style[0])


func cycle(slot: int, direction := 1) -> void:
	var next := style.duplicate()
	next[slot] = posmod(next[slot]+direction,CHOICES[slot].size())
	dress(next)


# 讓上臂指向肘，前臂指向手。指定掌心位置，讓武器握點與身體重心分開調整。
func _arm(side: float, position_on_chest: Vector3, pole: Vector3) -> void:
	var suffix := "_r" if side < 0 else "_l"
	var shoulder: Node3D = j["arm"+suffix]
	var elbow: Node3D = j["fore"+suffix]
	var delta := position_on_chest*torso_size - shoulder.position
	var axis := delta.normalized()
	var upper := ARM*reach
	var lower := PALM*reach
	var length := clampf(delta.length(),.03,upper+lower-.0001)
	var d := (length*length+upper*upper-lower*lower)/(2.*length)
	var joint := axis*d + pole.slide(axis).normalized()*sqrt(maxf(.0,upper*upper-d*d))
	shoulder.basis = Basis(Quaternion(Vector3.DOWN,joint.normalized()))
	elbow.basis = shoulder.basis.inverse()*Basis(Quaternion(Vector3.DOWN,(axis*length-joint).normalized()))


func _leg(side: float, stride: float, run: float, weight: float, h: float, cast: float, tuck: float) -> void:
	var suffix := "_r" if side < 0 else "_l"
	var phase := fposmod(stride/TAU+(.50 if side>0 else 0.),1.)
	var support := 1.-4.*phase if phase<.50 else -cos(TAU*(phase-.50))
	var lift := sin(TAU*(phase-.5)) if phase>.50 else 0.
	var z := .355*support*run + side*(.086*weight+.186*cast)
	var y := h-.006-.120-.145*lift*run
	var split := .034+(.024 if fitted else .113)*weight+.171*cast+side*.035*weight
	var length := clampf(sqrt(pow(y/cos(split),2)+z*z),.06,thigh_length+shin_length-.0001)
	var hip := -atan2(z,y/cos(split))-acos(clampf((thigh_length*thigh_length+length*length-shin_length*shin_length)/(2.*thigh_length*length),-1.,1.))
	var knee := acos(clampf((length*length-thigh_length*thigh_length-shin_length*shin_length)/(2.*thigh_length*shin_length),-1.,1.))
	var hip_basis := Basis(Vector3.BACK,side*lerpf(split,.28,tuck))*Basis(Vector3.RIGHT,lerpf(hip,-1.93+.12*side,tuck))
	j["thigh"+suffix].basis = hip_basis
	j["shin"+suffix].rotation.x = lerpf(knee,2.39,tuck)
	var toe := (.235-.085*side) if fitted else .26
	var shoe := Basis(Vector3.UP,side*(.114+toe*weight+.17*cast))*Basis(Vector3.RIGHT,.40*lift*run)
	j["foot"+suffix].basis = (hip_basis*j["shin"+suffix].basis).inverse()*shoe.slerp(Basis(Vector3.RIGHT,.91),tuck)


# 各造型可替換四肢與重心的動作，回傳視線方向給共用的頸部補償。
func _pose_body(wave: float, stride: float, motion: float, cast: float, weight: float, tuck: float, roll: float) -> Basis:
	var land := smoothstep(.70,.86,roll)*(1.-smoothstep(.86,1.,roll))
	var load := smoothstep(0.,.38,cast)*(1.-smoothstep(.425,.546,cast))
	var shoot := smoothstep(.41,.558,cast)*(1.-smoothstep(.68,.99,cast))
	var windup := sin(PI*cast)
	var step := cos(stride)*motion
	var h := .951-.076*step*step+.004*wave-.084*shoot-.043*load-.011*weight
	h += (thigh_length-THIGH)+(shin_length-SHIN)
	h = lerpf(h,.44,tuck)-.128*land
	j.body.position = Vector3(.034*sin(stride)*motion-.026*weight,h-.68,-.32*tuck)
	j.body.rotation = Vector3(0,.046*step,.016*motion*sin(stride))
	j.chest.rotation = Vector3(.009*wave+.11*motion-.195*load+.209*shoot+1.51*tuck+.20*land,
		.15*weight-.173*step+.56*load-.59*shoot,-.026*weight+.012*wave-.14*load+.127*shoot+.13*tuck)
	# 待機時頸部補償肩膀的傾斜。眼睛連線保持水平，下巴與鼻樑朝正前。
	var focus := Basis.from_euler(Vector3(-.018+.006*wave+.006*load+.068*shoot,-.02*step+.13*load-.11*shoot,.038*load))
	j.skirt.rotation.x = .055*motion+.036*load-.59*tuck
	var left := Vector3(.375,-.304,.036+.221*step)
	left = left.lerp(Vector3(.381+.009*wave,-.312,.091),weight)
	left = left.lerp(Vector3(.48,.14,.42),load).lerp(Vector3(.54,-.06,-.22),shoot)
	var right := Vector3(-.421,-.241,.154-.146*step)
	right = right.lerp(Vector3(-.457,-.039+.013*wave,.289),weight)
	right = right.lerp(Vector3(-.54,.385,.20),load).lerp(Vector3(-.155,.139,.584),shoot)
	if fitted: right.x -= .065*weight
	_arm(-1.,right.lerp(Vector3(-.265,-.059,.421),tuck),Vector3(-.43,-1,-.53))
	_arm(1.,left.lerp(Vector3(.283,-.04,.399),tuck),Vector3(.41,-.33,-1.))
	j.hand_l.rotation = Vector3(-.02+.14*weight,.31-.06*weight,.105-.24*weight)
	var tilt := Basis.from_euler(Vector3(-.204+.078*step-1.01*motion-.31*load+1.60*shoot,
		-.20-.08*windup,.185+.031*wave+.45*load-.18*shoot+.22*motion))
	j.hand_r.global_basis = global_basis*tilt*Basis(Vector3.RIGHT,-PI/2)
	for side: float in [-1.,1.]:
		_leg(side,stride,motion,weight,h,windup,tuck)
	return focus


func pose(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	var wave := sin(t*2.68)
	var windup := sin(PI*cast)
	var tuck := smoothstep(.015,.264,roll)*(1.-smoothstep(.724,.976,roll))
	var twist := smoothstep(.111,.859,roll)
	var weight := (1.-motion)*(1.-smoothstep(0.,.30,windup))*(1.-tuck)
	j.pivot.rotation = Vector3(TAU*twist,0,-.37*tuck)
	j.pivot.position = Vector3(0,.68+.10*tuck,0)
	var focus := _pose_body(wave,stride,motion,cast,weight,tuck,roll)
	var rolled: Basis = (j.body.basis*j.chest.basis)*Basis.from_euler(Vector3(1.02,.0,.0))
	j.head.basis = (j.body.basis*j.chest.basis).inverse()*focus.slerp(rolled,tuck)*Basis.from_scale(head_size)
	# 喉部形狀隨下巴轉，避免抬杖時胸口的扭轉把前頸帶到臉側。
	# 頸根在領口下方，翻滾收身時將旋轉交回胸口。
	var turn: Quaternion = j.head.basis.get_rotation_quaternion()
	_neck_turn = Basis(Quaternion.IDENTITY.slerp(turn,1.-tuck))
	_align_neck()
	wand.rotation.x = PI/2
	var fold := smoothstep(.0,.135,roll)*(1.-smoothstep(.876,1.,roll))
	wand.visible = fold<.998
	wand.scale = Vector3.ONE*maxf(.001,1.-fold)
	hair.sway(t,stride,motion,cast,roll)
	_pose_expression(t,weight,cast,roll)
	if roll>0.0:
		_ground(tuck,roll)
	_pose_gear(t,stride,motion,cast,roll)


func _pose_expression(t: float, weight: float, _cast: float, _roll: float) -> void:
	hair.face.set_shader_parameter("glance",Vector2(.035*sin(1.8*t),.017*sin(t))*weight)


func _pose_gear(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	outfit.sway(t,stride,motion,cast,roll)
	if style[3]==2: mantle.sway(t,stride,motion,cast,roll)
	wand.feet = global_position
	wand.face = j.head.to_global(Vector3(0,.210,.24))
	wand.pose(t,cast,roll,global_basis.z.normalized())


func _ground(tuck: float, _roll: float) -> void:
	var low := INF
	for sample in [[j.head,Vector3(0,.29,0),.316*head_size.y],[j.chest,Vector3(0,.16,0),.198],
			[j.skirt,Vector3(0,-.17,-.25),.039],[j.body,Vector3.ZERO,.172],[j.foot_r,Vector3.ZERO,.12],[j.foot_l,Vector3.ZERO,.12],
			[j.foot_r,Vector3(0,-.07,.236 if fitted else .19),.052],[j.foot_l,Vector3(0,-.07,.236 if fitted else .19),.052],
			[j.shin_r,Vector3.ZERO,.098],[j.shin_l,Vector3.ZERO,.098],
			[j.fore_r,Vector3.ZERO,.094],[j.fore_l,Vector3.ZERO,.094]]:
		low = minf(low,to_local(sample[0].to_global(sample[1])).y-sample[2])
	low = _hat_low(low)
	j.pivot.position.y += (-low+.011)*smoothstep(.0,.17,tuck)


func _hat_low(low: float) -> float:
	if style[2]:
		return minf(low,to_local(j.head.to_global(Vector3(.02,.515,-.02))).y-.198)
	return low
