extends Node3D
## 星潮法師。身體關節共用，裝備分別掛在自己的關節座標，+Z 為正前方。
## 這裡管關節、身形和動作。臉、頭髮、色票和三渲二材質在 tools/anime_mage。
const Geo := preload("res://tools/tide_mage/mesh.gd")
const Mantle := preload("res://tools/tide_mage/mantle.gd")
const Tailor := preload("res://tools/tide_mage/outfit.gd")
const Pupil := preload("res://tools/tide_mage/apprentice.gd")
const Boots := preload("res://tools/tide_mage/boots.gd")
const Wand := preload("res://tools/tide_mage/astrolabe.gd")
const Face := preload("res://tools/anime_mage/anime_face.gd")
const Hair := preload("res://tools/anime_mage/anime_hair.gd")
const Styles := preload("res://tools/anime_mage/anime_styles.gd")
const Dress := preload("res://tools/anime_mage/anime_dress.gd")
const SIZE := .77 # 場景裡的大小，森林和試衣間共用
# 服裝版片原本的骨長。身形不同時，各段沿著骨頭伸縮。
const THIGH := .435
const SHIN := .406
const PALM := .294
const ARM := .304
const DEFAULT := [2,0,0,2,0,2,1,0]
const INK_BOB := [0,0,0,2,0,2,1,2]
const BASE := [0,0,0,0,0,0,0,0]
const CHOICES := [
	["羽切短髮","高束馬尾","海霧長髮"],["自然","專注","開懷"],["無帽","星徽軍帽"],
	["見習短衣","巡星禮服","月潮紗衣"],["無披肩","緋紅圍巾"],["繫帶短靴","騎士長靴","流羽輕靴"],["木芯短杖","星軌長杖"],["霜銀","栗紅","墨藍"]
]
# 沿著骨頭由上往下的粗細倍率。膝蓋和腳踝收細，大腿和小腿肚保留弧度。
const THIGH_FIT := [Vector2(-.50,.80),Vector2(-.44,.80),Vector2(-.36,.86),Vector2(-.22,.94),Vector2(-.05,1.)]
const SHIN_FIT := [Vector2(-.46,.70),Vector2(-.40,.70),Vector2(-.34,.70),Vector2(-.285,.74),Vector2(-.24,.76),
		Vector2(-.16,.90),Vector2(-.10,.90),Vector2(-.03,.82),Vector2(.05,.80)]
const ARM_FIT := [Vector2(-.36,.84),Vector2(-.20,.80),Vector2(-.06,.82),Vector2(.07,.88)]
const WAIST_FIT := [Vector2(-.10,1.),Vector2(.06,.93)] # 裙頭收進皮帶裡
const NECK_DROP := -.002 # 頭部接點往領口降低的量，負值是抬高。下巴下面要看得到一截脖子
const NECK_DEPTH := .016
var j := {}
var hair: Hair
var outfit := Tailor.new()
var mantle: Mantle
var silk: Array[Node3D] = []
var silk_boots: Array[Node3D] = []
var wand: Node3D
var clothing: Array[Node3D] = []
var tall: Array[Node3D] = []
var short: Array[Node3D] = []
var style := DEFAULT.duplicate()
var face_shape := Face.STANDARD
var neck: MeshInstance3D
var _neck_turn := Basis.IDENTITY
var mounts := {}
var thigh_length := .458
var shin_length := .440
var head_size := Vector3.ONE*.655
var torso_size := Vector3(.76,.92,.84)
var skirt_size := Vector3(.80,.84,.86)
var reach := .93
var _tints := {}


func _init() -> void:
	hair = Styles.new()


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
	_joint(j.chest,"head",Vector3.ZERO)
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
	fit_body()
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
	hair.build(j.head)
	neck = _neck()
	_equip_wand(Wand.new())
	dress(DEFAULT)
	_tailor_wardrobe()
	_paint()


# 依服裝換上動漫色票，順便沿骨頭收窄四肢。
func _tailor_wardrobe() -> void:
	var sets := {}
	for n in clothing: sets[n] = Dress.Set.PUPIL
	for n in silk+silk_boots: sets[n] = Dress.Set.TIDE
	for n in tall+short: sets[n] = Dress.Set.BOOTS
	for key: String in mounts:
		var slot := key.get_slice("_",0)
		for n: Node3D in mounts[key]: _tailor(n,sets.get(n,Dress.Set.STAR),slot)
	for part: Node3D in j.head.get_children():
		if part!=hair.portrait: _tailor(part,Dress.Set.FINERY,"hat")


func _tailor(root: Node3D, look: int, slot: String) -> void:
	var star := look==Dress.Set.STAR
	var fit := _limb_fit(slot)
	var recolor := Callable()
	if star and slot=="skirt": fit = _limb.bind(WAIST_FIT)
	if star and slot in ["arm","fore"]: recolor = Dress.elbow.bind(slot=="fore")
	for part: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var surface := part.material_override as ShaderMaterial
		if not surface or surface.shader!=Geo.Toon: continue
		Dress.rework(part,look,slot,_tints,fit,recolor if Dress.style_of(surface)=="cloth" else Callable())


static func _limb_fit(slot: String) -> Callable:
	match slot:
		"thigh": return _limb.bind(THIGH_FIT)
		"shin": return _limb.bind(SHIN_FIT)
		"arm": return _limb.bind(ARM_FIT)
	return Callable()


static func _limb(p: Vector3, table: Array) -> Vector3:
	var k := 1
	while k<table.size()-1 and table[k].x<p.y: k += 1
	var a: Vector2 = table[k-1]
	var b: Vector2 = table[k]
	var s := lerpf(a.y,b.y,smoothstep(a.x,b.x,p.y))
	return Vector3(p.x*s,p.y,p.z*s)


func _paint() -> void:
	for mesh: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		var surface := mesh.material_override as ShaderMaterial
		if not surface or surface.shader!=Geo.Toon: continue
		var finish := _finish_of(mesh,surface)
		mesh.material_override = Dress.material(finish,Dress.WEIGHT.get(finish,0.))
	neck.set_instance_shader_parameter("cast_line",Vector4(1.,.372,.006,1.)) # 下巴落在脖子上的影子
	# 月環上的星砂原本就是漸層金，保留平滑過渡。
	if wand is Wand:
		for part: MeshInstance3D in wand.find_children("*","MeshInstance3D",true,false):
			part.set_instance_shader_parameter("ombre",1.)


func _finish_of(_mesh: MeshInstance3D, surface: ShaderMaterial) -> String:
	return Dress.style_of(surface)


func _equip_wand(weapon: Node3D) -> void:
	wand = weapon
	j.hand_r.add_child(wand)
	wand.build()


func _size_parts(slot: String, size: Vector3) -> void:
	for n: Node3D in mounts[slot]: n.scale = size


# 只改服裝掛點和關節間距。各段依自身長度計算，避免讓上臂縮放一路傳進手和杖頭。
func fit_body() -> void:
	j.chest.position.y = .222*torso_size.y
	j.head.position = _head_anchor()
	_align_neck()
	for part in ["body","chest"]: _size_parts(part,torso_size)
	_size_parts("skirt",skirt_size)
	for side: float in [-1.,1.]:
		var suffix := "_r" if side<0 else "_l"
		j["arm"+suffix].position = Vector3(.204*side,.265,0)*torso_size
		j["fore"+suffix].position.y = -ARM*reach
		j["hand"+suffix].position.y = -PALM*reach
		_size_parts("arm"+suffix,Vector3(.80,reach,.80))
		_size_parts("fore"+suffix,Vector3(.77,reach,.77))
		_size_parts("hand"+suffix,Vector3(.80,.84,.80))
		j["thigh"+suffix].position.x = side*.072
		j["shin"+suffix].position.y = -thigh_length
		j["foot"+suffix].position.y = -shin_length
		_size_parts("thigh"+suffix,Vector3(.79,thigh_length/THIGH,.80))
		_size_parts("shin"+suffix,Vector3(.79,shin_length/SHIN,.80))
		_size_parts("foot"+suffix,Vector3(.66,.92,.68))


# 從領口往上，前頸逐漸向前轉進下巴底下，側頸沿下顎斜升到耳後。
# 同一排頂點在不同角度有不同高度，避免喉前轉折沿著整圈脖子形成橫紋。
func _neck() -> MeshInstance3D:
	const CHIN := .3993
	var skin := Geo.new(j.chest,"skin")
	var rows := []
	for step in range(-8,42):
		var t := step/32.
		var u := clampf(t,0.,1.)
		var base := maxf(-4.*t,0.)
		var rise := u*u
		var flare := rise*rise
		# 頸根收在領內，領口以上先向內收，接近下顎時再向耳後展開。前頸傾向下巴，後頸在髮際下略往內收。
		var width := .046+.011*base*base+.005*pow(1.-u,3.)+.015*rise+.003*flare
		width -= .0055*sin(PI*pow(u,.78))
		var depth := .051+.008*base*base+.004*rise
		var lean := .005+.024*u-.012*rise-.003*base*base-.0011*sin(PI*u)
		var row := []
		for i in 65:
			var a := TAU*i/64.
			var f := cos(a)
			# 前緣漸近水平，後緣留在頭殼內。兩側保留圓滑的頸部截面。
			var top := lerpf(CHIN,.507,.5-.5*f)+.012*(1.-f*f)
			var y := .342-.046*base+.107*u+(top-.449)*rise
			var z := depth*f+lean+.014*flare*maxf(f,0.)
			# 把上緣收進頭殼內，避免斜視或抬頭時看到開口的背面。
			var join := maxf(t-1.,0.)
			y += (.107+2.*(top-.449))*join+.65*join*join
			z += .01*f*join
			# 頸根留在領口，縮短的高度由中上段吸收。喉嚨略後收，只有最上方的幾圈往前彎進頦底。
			var blend := smoothstep(.296,.379,y)
			var tuck := smoothstep(.6875,1.,u)*pow(maxf(f,0.),2.)
			y += .0045*tuck-NECK_DROP*blend
			z += .015*tuck-.0058*blend
			# 保留喉前曲率，從側面削掉後頸中段過直的輪廓。
			z += (.0055*maxf(-f,0.)-.0027*maxf(f,0.))*sin(PI*u)
			row.append(Vector3(width*sin(a),y,z))
		rows.append(row)
	skin.grid(rows,Color("f8d6c2"))
	# 上段法線逐漸朝向頦下，讓下顎的陰影延伸到頸側。陰影邊緣隨喉部高度抬升。
	for i in skin._v.size():
		var p := skin._v[i]
		var below := Vector3(p.x*4.,-1.,-.23).normalized()
		var contact := smoothstep(.405,.438,p.y+NECK_DROP+.37*p.z-.25*absf(p.x))
		skin._n[i] = skin._n[i].lerp(below,contact*.75).normalized()
	return skin.finish_with_outline(.35,Color("a95b60"))


func _head_anchor() -> Vector3:
	return Vector3(0.,(.376-NECK_DROP)*torso_size.y,NECK_DEPTH)


# 換臉或暫停近拍時也要套用同一個轉頭角度。
func _align_neck() -> void:
	var pivot: Vector3 = j.head.position
	neck.transform = Transform3D(_neck_turn.scaled_local(torso_size),pivot-_neck_turn*pivot)


# 三種臉型共用同一種脖子和頭部位置，依序是圓潤、俐落、標準。
func set_face_shape(index: int) -> void:
	face_shape = index
	hair.set_face_shape(index)


func face_name() -> String:
	return Face.NAMES[face_shape]


func dress(options: Array) -> void:
	assert(options.size() == CHOICES.size())
	style = options.duplicate()
	var look := hair as Styles
	look.set_style(style[0],style[1],style[2] == 1)
	outfit.set_gear(style[3] == 1,style[4] == 1)
	for n in clothing: n.visible = style[3] == 0
	for n in silk: n.visible = style[3] == 2
	for n in silk_boots: n.visible = style[5] == 2
	for n in tall: n.visible = style[5] == 1
	for n in short: n.visible = style[5] == 0
	wand.equip(style[6] == 1)
	look.set_color(style[7])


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
	var split := .034+.024*weight+.171*cast+side*.035*weight
	var length := clampf(sqrt(pow(y/cos(split),2)+z*z),.06,thigh_length+shin_length-.0001)
	var hip := -atan2(z,y/cos(split))-acos(clampf((thigh_length*thigh_length+length*length-shin_length*shin_length)/(2.*thigh_length*length),-1.,1.))
	var knee := acos(clampf((length*length-thigh_length*thigh_length-shin_length*shin_length)/(2.*thigh_length*shin_length),-1.,1.))
	var hip_basis := Basis(Vector3.BACK,side*lerpf(split,.28,tuck))*Basis(Vector3.RIGHT,lerpf(hip,-1.93+.12*side,tuck))
	j["thigh"+suffix].basis = hip_basis
	j["shin"+suffix].rotation.x = lerpf(knee,2.39,tuck)
	var toe := .235-.085*side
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
	right.x -= .065*weight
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
	# 頸根在領口下方。翻滾低頭時脖子跟著彎，只留一點轉折給領口，才不會從後腦穿出來。
	var turn: Quaternion = j.head.basis.get_rotation_quaternion()
	_neck_turn = Basis(Quaternion.IDENTITY.slerp(turn,1.-.20*tuck))
	_align_neck()
	wand.rotation.x = PI/2
	var fold := smoothstep(.0,.135,roll)*(1.-smoothstep(.876,1.,roll))
	wand.visible = fold<.998
	wand.scale = Vector3.ONE*maxf(.001,1.-fold)
	hair.sway(t,stride,motion,cast,roll)
	_pose_expression(t,weight,cast,roll)
	if roll>0.0:
		_ground(roll)
	_pose_gear(t,stride,motion,cast,roll)


# 自然：偶爾眨眼。專注：眉頭壓低、眼神變銳利。開懷：笑彎的眼睛和張開的嘴。
func _pose_expression(t: float, weight: float, cast: float, roll: float) -> void:
	var face := hair.face
	var pulse := sin(PI*cast)
	var tuck := smoothstep(.02,.23,roll)*(1.-smoothstep(.73,.96,roll))
	var blink := 1.-smoothstep(.013,.097,absf(fposmod(t+.47,3.47)-1.90))
	var mood := (hair as Styles).expression
	var glad := 1. if mood==2 else 0.
	var keen := 1. if mood==1 else 0.
	# 施法時睜開眼睛看著目標，笑眼先收起來。
	glad *= 1.-smoothstep(.0,.30,pulse)
	face.set_shader_parameter("glance",Vector2(.035*sin(1.8*t),.017*sin(t))*weight)
	face.set_shader_parameter("joy",glad*(1.-tuck))
	face.set_shader_parameter("blink",maxf(maxf(blink,tuck),glad))
	face.set_shader_parameter("focus",maxf(pulse,.85*keen))
	face.set_shader_parameter("response",Vector2(.12+.88*glad-.12*keen,0.))
	face.set_shader_parameter("feeling",Vector2(0.,.18*glad))
	face.set_shader_parameter("release",maxf(.85*glad,.55*smoothstep(.45,.95,pulse)))
	face.set_shader_parameter("lip_shape",Vector4(15.8-2.6*keen+6.*glad,1.6+4.*glad-1.6*keen,0.,0.))


func _pose_gear(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	outfit.sway(t,stride,motion,cast,roll)
	if style[3]==2: mantle.sway(t,stride,motion,cast,roll)
	wand.feet = global_position
	wand.face = j.head.to_global(Vector3(0,.210,.24))
	wand.pose(t,cast,roll,global_basis.z.normalized())


# 翻滾時旋轉中心的高度，量自每套服裝貼地的位置。每三列依序是短衣、禮服、紗衣，
# 前三列無帽，中三列是無帽的馬尾（後腦沒有垂髮墊著，頭可以更低），後三列戴軍帽。
# 圍巾和長髮在翻滾時收短，不算在內。身形或服裝改動後用 room_ground_test.gd 再檢查一次。
const ROLL_LIFT := [
	[.680,.675,.665,.631,.594,.579,.596,.616,.606,.549,.429,.343,.332,.295,.251,.188,.162,.100,.119,
		.270,.379,.435,.478,.513,.554,.594,.662,.711,.708,.684,.653,.631,.626,.644,.670,.674,.680],
	[.680,.675,.665,.631,.594,.579,.596,.616,.606,.549,.429,.342,.332,.295,.252,.185,.163,.147,.128,
		.273,.381,.434,.494,.540,.599,.619,.658,.712,.708,.684,.653,.631,.626,.644,.670,.674,.680],
	[.680,.675,.665,.631,.594,.579,.596,.616,.606,.549,.429,.343,.331,.295,.251,.189,.161,.103,.121,
		.256,.355,.425,.535,.608,.640,.631,.657,.712,.708,.684,.653,.631,.626,.644,.670,.674,.680],
	[.680,.675,.665,.631,.594,.579,.596,.616,.606,.549,.429,.338,.326,.278,.232,.164,.094,.086,.124,
		.269,.379,.435,.478,.513,.554,.594,.662,.711,.708,.684,.653,.631,.626,.644,.670,.674,.680],
	[.680,.675,.665,.631,.594,.579,.596,.616,.606,.549,.429,.338,.325,.279,.232,.161,.161,.148,.128,
		.273,.381,.434,.494,.540,.599,.619,.658,.712,.708,.684,.653,.631,.626,.644,.670,.674,.680],
	[.680,.675,.665,.631,.594,.579,.596,.616,.606,.549,.429,.338,.325,.279,.232,.165,.091,.089,.127,
		.255,.355,.425,.535,.608,.640,.631,.657,.712,.708,.684,.653,.631,.626,.644,.670,.674,.680],
	[.680,.675,.665,.631,.594,.579,.596,.615,.607,.547,.432,.416,.406,.371,.310,.218,.157,.101,.119,
		.270,.379,.435,.478,.513,.554,.594,.662,.711,.708,.684,.653,.631,.626,.644,.670,.674,.680],
	[.680,.675,.665,.631,.594,.579,.596,.615,.607,.547,.432,.416,.406,.371,.311,.217,.156,.149,.128,
		.273,.381,.434,.494,.540,.599,.619,.658,.712,.708,.684,.653,.631,.626,.644,.670,.674,.680],
	[.680,.675,.665,.631,.594,.579,.596,.615,.607,.547,.432,.416,.406,.371,.310,.218,.155,.104,.121,
		.256,.355,.426,.535,.608,.640,.631,.657,.712,.708,.684,.653,.631,.626,.644,.670,.674,.680],
]


func _ground(roll: float) -> void:
	var row: int = 2 if style[2] else int(style[0]==1)
	j.pivot.position.y = _roll_height(ROLL_LIFT[style[3]+3*row],roll)


# 三次 B 樣條在交接時平順過渡，不會在最低點從帽簷換到肩膀時整個人彈起。
static func _roll_height(heights: Array, roll: float) -> float:
	var p := roll*(heights.size()-1)
	var i := mini(floori(p),heights.size()-2)
	var u := p-i
	var v := 1.-u
	var y: float = heights[maxi(i-1,0)]*v*v*v + heights[i]*(4.-6.*u*u+3.*u*u*u)
	y += heights[i+1]*(4.-6.*v*v+3.*v*v*v) + heights[mini(i+2,heights.size()-1)]*u*u*u
	return y/6.
