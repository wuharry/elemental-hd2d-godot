extends "res://tools/anime_mage/anime_hair.gd"
## 試衣間的三款動漫髮型：羽切短髮、高束馬尾、海霧長髮，各有霜銀、栗紅、墨藍三種髮色。
## 髮針、髮扣、羽梳、耳墜、軍帽沿用原本的零件，只換位置、配色和材質。
const TONES := [
	{"base":Vector3(.905,.915,.978),"shade":Vector3(.690,.722,.890),"deep":Vector3(.520,.555,.770),
		"shine":Vector3(1.,1.,1.),"tip_tint":Vector3(.610,.805,.940),"ink":Vector3(.330,.335,.540),"brow":Vector3(.470,.475,.640)},
	{"base":Vector3(.915,.390,.185),"shade":Vector3(.680,.215,.145),"deep":Vector3(.470,.120,.120),
		"shine":Vector3(1.,.810,.560),"tip_tint":Vector3(.520,.130,.155),"ink":Vector3(.270,.070,.095),"brow":Vector3(.470,.165,.140)},
	{"base":Vector3(.245,.270,.485),"shade":Vector3(.150,.158,.330),"deep":Vector3(.096,.096,.225),
		"shine":Vector3(.570,.650,.930),"tip_tint":Vector3(.300,.430,.710),"ink":Vector3(.072,.066,.165),"brow":Vector3(.205,.200,.350)}
]
# 往一側梳開的瀏海，分線在角色左側，髮針別在露出額頭的那一邊。
const SWEPT := [
	[[[24,.566,.011],[26,.535,.031],[33,.488,.040],[48,.405,.046],[57,.330,.050],[63,.262,.046],[61,.200,.034]],[.008,.022,.034,.043,.040,.026,.0001]],
	[[[22,.566,.011],[20,.535,.032],[8,.495,.040],[-24,.420,.047],[-46,.335,.050],[-58,.262,.044],[-60,.196,.033]],[.008,.024,.042,.056,.052,.034,.0001]],
	[[[23,.566,.013],[24,.535,.033],[28,.485,.043],[39,.405,.051],[45,.340,.054],[48,.285,.047],[43,.240,.037]],[.006,.018,.026,.032,.028,.016,.0001]],
	[[[22,.566,.013],[20,.535,.035],[14,.488,.045],[-6,.410,.054],[-27,.325,.057],[-39,.262,.049],[-44,.212,.037]],[.008,.022,.036,.046,.041,.025,.0001]],
	[[[22,.566,.015],[21,.535,.037],[18,.484,.048],[7,.405,.058],[-8,.325,.061],[-18,.268,.052],[-22,.222,.039]],[.008,.020,.030,.037,.032,.019,.0001]],
	[[[23,.566,.016],[23,.535,.038],[23,.480,.049],[17,.405,.059],[9,.338,.062],[4,.288,.054],[6,.250,.044]],[.006,.014,.019,.023,.019,.010,.0001]]
]
const SWEPT_WISPS := [
	[[[-12,.370,.060],[-28,.305,.064],[-34,.236,.052]],[.003,.010,.0001]],
	[[[47,.392,.050],[43,.325,.058],[34,.262,.048]],[.004,.010,.0001]]
]
const Dress := preload("res://tools/anime_mage/anime_dress.gd")
var expression := 0
var loose: ShaderMaterial # 馬尾、長髮跟著自己的關節擺，不套用頭部的彈簧
var short_styles: Node3D
var pony: Node3D
var dawn: Node3D
var fall: Node3D
var sides: Array[Node3D] = []
var cap_root: Node3D
var _maps := []


func build(head: Node3D) -> void:
	_arm_l = head.get_node("../arm_l")
	_arm_r = head.get_node("../arm_r")
	face = Face.attach(head)
	face.set_shader_parameter("iris_dark",Vector3(.035,.070,.235))
	face.set_shader_parameter("iris_mid",Vector3(.085,.395,.790))
	face.set_shader_parameter("iris_glow",Vector3(.430,.915,.985))
	_other_faces(head)
	locks_root = _node(head,Vector3.ZERO,"Hair")
	hair_material = _dye()
	loose = _dye()
	_short(locks_root)
	_tied_hair(locks_root)
	_long(locks_root)
	cap_root = _node(head,Vector3(0.,-.034,0.),"OfficerCap") # 跟著頭頂降低
	_cap(cap_root)
	_earrings(head)
	for pendant: Node3D in pendants: _reshape(pendant.get_node("Metal"),func(p: Vector3) -> Vector3: return Vector3.ZERO if p.z<-.030 else p)
	set_style(2,0,false)
	set_color(0)


# 沿用的金屬飾件只搬動頂點，例如拿掉耳墜的掛鉤、把髮梳的長針彎進瀏海。
static func _reshape(part: MeshInstance3D, move: Callable) -> void:
	var arrays := part.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size(): points[i] = move.call(points[i])
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	part.mesh = mesh


func _loose_hair(part: Geo, at: Vector3) -> void:
	var mesh := part.finish()
	mesh.material_override = loose
	mesh.set_instance_shader_parameter("origin",at)


func _short(root: Node3D) -> void:
	cropped = _node(root,Vector3.ZERO,"BreezeCut")
	var cut := Geo.new(cropped,"hair")
	# 分線下面露出額頭，髮際跟著往上收成尖角。
	_scalp(cut,func(az: float) -> float: return _hairline(az)+.085*exp(-pow((az-26.)/17.,2)))
	_layers(cut)
	for spec: Array in SWEPT: _sheaf(cut,spec[0],spec[1],.30)
	for spec: Array in SWEPT_WISPS: _sheaf(cut,spec[0],spec[1],.45)
	_maps.append(_shadow_map(cut))
	_dress_hair(cut)
	# 兩顆星的髮針別在分線旁邊，壓住往外梳的瀏海。
	var clasp := _node(cropped,_at([50,.330,.070]),"TwinLights")
	clasp.rotation = Vector3(-.06,.86,.34)
	var pin := Geo.new(clasp,"metal")
	pin.tube([Vector3(-.040,.019,-.003),Vector3(.026,-.025,.003)],.0036,LIGHT,7)
	pin.tube([Vector3(-.032,-.024,-.003),Vector3(.041,.011,.001)],.0028,GOLD,7)
	_star(pin,Vector3(.013,-.008,.005),.0200)
	_star(pin,Vector3(-.021,.009,.003),.0105)
	pin.finish()


const CENTER := Vector3(0.,.305,-.024)


# 頭殼上的一點，由頭部中心往外量。往後梳的頭髮會越過頭頂，用方向比方位角好描述。
static func _skull(direction: Vector3, lift: float) -> Vector3:
	const SIZE := Vector3(.176,.190,.202)
	var n := direction.normalized()
	return CENTER+n*(1./(n/SIZE).length()+lift)


# 頭髮全部往後收到同一個髮束，頭頂只留幾道往後的分縷。瀏海是短髮分線的鏡像。
func _tied_hair(root: Node3D) -> void:
	short_styles = _node(root,Vector3.ZERO,"HighTide")
	var cut := Geo.new(short_styles,"hair")
	# 髮際從太陽穴繞過耳朵上緣，再斜著落到後頸。
	var hem := Face.Line.new([Vector2(0.,.345),Vector2(50.,.342),Vector2(70.,.290),Vector2(88.,.236),Vector2(108.,.212),
			Vector2(140.,.180),Vector2(180.,.160)])
	var hairline := func(az: float) -> float: return hem.at(absf(wrapf(az,-180.,180.)))
	_scalp(cut,hairline)
	var knot := Vector3(.52,.06,-.85).normalized()
	var base := _skull(knot,.020)
	for k in 15:
		var az := deg_to_rad(lerpf(-128.,128.,k/14.))
		var high := lerpf(.62,.05,pow(absf(k-7.)/7.,1.5))
		var from := Vector3(sin(az),high,cos(az)).normalized()
		var path := []
		for i in 6:
			var t := i/5.
			path.append(_skull(from.slerp(knot,t*.97),lerpf(.010,.030,sin(PI*minf(1.,t+.12)))))
		var middle: Vector3 = path[3]-CENTER
		_strand(cut,path,[.020,.048,.058,.050,.036,.014],middle.normalized(),.26,false,0.)
	# 耳朵周圍和後頸的頭髮由髮際往上梳，根部收細，髮際線才有自然的齒狀。
	for k in 17:
		var az := lerpf(66.,294.,k/16.)
		var low := _at([az,hairline.call(az)-.016,.005])
		var path := [low]
		var from := (low-CENTER).normalized()
		for i in range(1,5): path.append(_skull(from.slerp(knot,i/4.*.95),.013+.011*sin(PI*i/4.)))
		_strand(cut,path,[.014,.034,.040,.034,.014],(from+Vector3(0,.1,0)).normalized(),.24,false,0.)
	for s: float in [-1.,1.]:
		_ear(s)
		# 兩側留一長一短的鬢髮，垂到鎖骨前面。
		_sheaf(cut,[[s*34.,.566,.011],[s*44.,.535,.030],[s*57.,.470,.038],[s*65.,.385,.049],[s*68.,.290,.062],[s*68.,.190,.070],
				[s*66.,.090,.066],[s*63.,-.010,.062],[s*60.,-.105,.068],[s*57.,-.185,.058]],
				[.008,.026,.040,.043,.042,.038,.033,.026,.017,.0001],.30)
		_sheaf(cut,[[s*62.,.330,.060],[s*62.,.225,.074],[s*60.,.120,.070],[s*55.,.035,.052],[s*50.,-.020,.036]],[.004,.017,.017,.011,.0001],.40)
	for spec: Array in BANGS: _sheaf(cut,_mirror(spec[0]),spec[1],.30)
	for spec: Array in WISPS: _sheaf(cut,_mirror(spec[0]),spec[1],.45)
	_maps.append(_shadow_map(cut))
	_dress_hair(cut)
	pony = _node(short_styles,base,"Pony")
	var cuff := Geo.new(pony,"metal")
	cuff.tube([Vector3.ZERO,Vector3(.030,.012,-.042),Vector3(.055,.026,-.076),Vector3(.076,.036,-.098),Vector3(.086,.040,-.112)],
			[.058,.076,.071,.080,.068],[DARK,GOLD,NAVY,GOLD,LIGHT],18)
	cuff.finish()
	# 馬尾先往上拋再落下，中段最飽滿，末端分成幾束尖梢往外翹。
	var tail := Geo.new(pony,"hair")
	for i in 7:
		var a := TAU*i/7.+.3
		var x := sin(a)
		var z := cos(a)
		var n := sin(5.31*i)
		_strand(tail,[Vector3(.050,.022,-.068),Vector3(.128+.022*x,.078+.026*z,-.158+.020*z),
				Vector3(.215+.062*x,.030+.040*z,-.238+.050*z),Vector3(.262+.088*x,-.140,-.288+.082*z),
				Vector3(.276+.082*x,-.345,-.306+.084*z),Vector3(.300+.070*x,-.540+.03*n,-.330+.070*z),
				Vector3(.352+.060*x,-.700+.06*n,-.384+.050*z),Vector3(.420+.080*x+.03*n,-.815-.05*n,-.468+.040*z)],
				[.056,.064,.076,.078,.068,.054,.034,.0001],Vector3(x,.30,z).normalized(),.62)
	for s: float in [-1.,1.]:
		_strand(tail,[Vector3(.072,.030,-.090),Vector3(.190+.070*s,.052,-.196),Vector3(.262+.128*s,-.110,-.246),
				Vector3(.284+.132*s,-.300,-.262),Vector3(.330+.120*s,-.470,-.302),Vector3(.396+.140*s,-.590,-.372)],
				[.010,.026,.030,.022,.014,.0001],Vector3(.5*s,.2,1.).normalized(),.45)
	_loose_hair(tail,base)


# 馬尾會露出耳朵：外圈一道耳輪，裡面一塊較深的凹窩。其他髮型的耳朵都在頭髮裡面。
func _ear(s: float) -> void:
	var ear := _node(short_styles,Vector3(.150*s,Face.tall(.174),-.012),"Ear")
	ear.basis = Basis(Vector3.UP,.42*s)*Basis(Vector3.RIGHT,-.20)
	var shell := Geo.new(ear,"skin")
	shell.ellipsoid(Vector3(0.,0.,0.),Vector3(.010,.036,.023),Color("f8d6c2"),20,12)
	shell.ellipsoid(Vector3(.001*s,-.031,.007),Vector3(.0085,.013,.0115),Color("f8d6c2"),14,8)
	var rim := []
	var thick := []
	for i in 19:
		var a := lerpf(-.60,3.70,i/18.)
		rim.append(Vector3(.0045*s,.0355*sin(a),.0235*cos(a)))
		thick.append(.0014+.0042*sin(PI*i/18.))
	shell.tube(rim,thick,Color("f8d6c2"),8)
	shell.finish().material_override = Dress.material("skin",.36)
	var hollow := Geo.new(ear,"ink")
	hollow.ellipsoid(Vector3(.0078*s,.004,.001),Vector3(.0042,.0235,.0128),Color("e3a497"),16,10)
	hollow.finish().material_override = Dress.material("ink",0.)


static func _mirror(spots: Array) -> Array:
	return spots.map(func(spot: Array) -> Array: return [-float(spot[0]),spot[1],spot[2]])


# 長髮分三層：蓋住後腦的上層、垂到腰的長層，和胸前兩側的鬢髮。後兩者各有關節，走動時往後揚。
func _long(root: Node3D) -> void:
	dawn = _node(root,Vector3.ZERO,"SeaMist")
	var cut := Geo.new(dawn,"hair")
	_scalp(cut)
	for spec: Array in [[180.,.050,.074,5.],[150.,.082,.066,-6.],[210.,.090,.066,7.],[122.,.052,.062,6.],[238.,.066,.064,-6.],[96.,.092,.058,-5.],[264.,.080,.058,5.]]:
		var az: float = spec[0]
		var tip: float = spec[1]
		var width: float = spec[2]
		var sweep: float = spec[3]
		_sheaf(cut,[[az*.97+5.4,.566,.011],[az*.98+3.,.535,.031],[az,.490,.038],[az,.405,.045],[az,.315,.057],
				[az+sweep*.4,.235,.077],[az+sweep,.155,.088],[az+sweep*1.9,tip,.104]],
				[.010,.032,.052,width,width*1.08,width*1.02,width*.70,.0001],.28)
	for s: float in [-1.,1.]:
		_sheaf(cut,[[s*50.,.566,.011],[s*56.,.535,.030],[s*65.,.480,.038],[s*75.,.390,.045],[s*81.,.300,.052],[s*83.,.205,.062],
				[s*82.,.120,.064],[s*79.,.050,.056]],[.010,.026,.040,.047,.050,.046,.032,.0001],.30)
		_sheaf(cut,[[s*26.,.566,.010],[s*34.,.535,.027],[s*45.,.470,.031],[s*56.,.390,.040],[s*61.,.310,.050],[s*60.,.232,.046]],
				[.008,.026,.046,.050,.036,.0001],.26)
	for spec: Array in BANGS: _sheaf(cut,spec[0],spec[1],.30)
	for spec: Array in WISPS: _sheaf(cut,spec[0],spec[1],.45)
	# 髮旋上翹起的一撮，髮根寬、往同一邊彎，末端分成一長一短。兩根各往左右彎會像觸角。
	var top := Vector3.UP*(Face.tall(.580)-.580)
	_strand(cut,[Vector3(.004,.556,-.030)+top,Vector3(-.004,.606,-.036)+top,Vector3(-.036,.638,-.016)+top,Vector3(-.082,.638,.018)+top,Vector3(-.112,.612,.040)+top],
			[.017,.019,.015,.008,.0001],Vector3(.15,.40,1.),.42)
	_strand(cut,[Vector3(-.012,.556,-.040)+top,Vector3(-.026,.596,-.046)+top,Vector3(-.056,.608,-.036)+top,Vector3(-.084,.592,-.020)+top],
			[.014,.014,.008,.0001],Vector3(.15,.40,1.),.42)
	_maps.append(_shadow_map(cut))
	_dress_hair(cut)
	var pivot := Vector3(0.,.281,-.07)
	fall = _node(dawn,pivot,"Mist")
	var back := Geo.new(fall,"hair")
	for k in 9:
		var u := k/4.-1.
		var az := 180.+68.*u
		var n := sin(k*2.6+.7)
		_drape(back,az,.330,-.62-.11*cos(u*2.2)+.07*n,.046,.060,.030*n+.028*u,pivot,false)
	for k in 8:
		var u := (k+.5)/4.-1.
		var n := sin(k*3.9)
		_drape(back,180.+60.*u,.300,-.50-.10*cos(u*2.)+.06*n,.024,.062,.026*n,pivot,true)
	_loose_hair(back,pivot)
	for s: float in [-1.,1.]:
		var at := _at([s*66.,.300,.052])
		var node := _node(dawn,at,"DriftR" if s<0. else "DriftL")
		sides.append(node)
		var g := Geo.new(node,"hair")
		var out := Vector3(.62*s,0.,1.).normalized()
		var paths := [
			# 正側面看得到整隻眼睛：眼睛高度貼著耳前落下，過了下巴才往胸前彎。
			[[[.178,.345,.074],[.216,.235,.058],[.226,.115,.058],[.216,-.030,.096],[.198,-.170,.148],[.214,-.300,.172],[.236,-.430,.158]],[.012,.036,.042,.040,.034,.024,.0001]],
			[[[.172,.300,.106],[.204,.190,.100],[.208,.070,.104],[.188,-.060,.142],[.170,-.180,.180],[.176,-.285,.196]],[.006,.017,.020,.018,.012,.0001]]
		]
		for spec: Array in paths:
			_strand(g,spec[0].map(func(p: Array) -> Vector3: return Vector3(p[0]*s,Face.tall(p[1])+(.02*s if p[1]<0. else 0.),p[2])-at),spec[1],out,.34)
		_loose_hair(g,at)
	_mist_comb(dawn)
	comb.position = _at([58,.372,.054])
	comb.rotation.y = .86
	# 往前額伸出的長針順著頭的弧度往內彎，貼在瀏海上。
	_reshape(comb.get_node("Metal"),func(p: Vector3) -> Vector3: return p-Vector3(0.,0.,2.7*pow(minf(p.x,0.),2)))


# 一片垂落的長髮。上段貼著後腦，過了肩膀往外展開，髮尾帶 S 形的彎。
func _drape(g: Geo, az: float, top: float, bottom: float, lift: float, width: float, lean: float, pivot: Vector3, inner: bool) -> void:
	var a := deg_to_rad(az)
	var out := Vector3(sin(a),0.,cos(a))
	var across := Vector3(out.z,0.,-out.x)
	var shoulder := _at([az,.120,lift+.030])
	var path := [_at([az,top,lift*.6]),_at([az,.225,lift+.020]),shoulder]
	for i in 4:
		var t := (i+1)/4.
		var y := lerpf(.120,bottom,t)
		var wave := sin(t*5.6+az*.06)*.058*t
		var spread := .035*t+.085*t*t
		path.append(Vector3(shoulder.x,y,shoulder.z)+out*spread+across*(wave+lean*t*1.6)+Vector3(.075*t*t,.035*t*t,-.135*t*t))
	for i in path.size(): path[i] -= pivot
	_strand(g,path,[.030,width*1.10,width*1.22,width*1.20,width*1.02,width*.66,.0001],out+Vector3.UP*.10,.30,inner)


func set_style(hair_id: int, face_id: int, hat_on: bool) -> void:
	cropped.visible = hair_id==0
	short_styles.visible = hair_id==1
	dawn.visible = hair_id==2
	comb.visible = not hat_on
	cap_root.visible = hat_on
	expression = clampi(face_id,0,2)
	face.set_shader_parameter("bangs_map",_maps[clampi(hair_id,0,2)])
	for paint: ShaderMaterial in [hair_material,loose]: paint.set_shader_parameter("brim",.358 if hat_on else 9.)
	# 馬尾的耳墜掛在耳垂上，另外兩款蓋住耳朵，耳墜別在鬢髮外側。
	for i in 2:
		var s := -1. if i==0 else 1.
		pendants[i].position = [Vector3(.228*s,.120,.044),Vector3(.166*s,.145,.000),Vector3(.244*s,.120,.092)][clampi(hair_id,0,2)]
		pendants[i].scale = Vector3.ONE*.84


func set_color(id: int) -> void:
	var tone: Dictionary = TONES[clampi(id,0,2)]
	for paint: ShaderMaterial in [hair_material,loose]:
		for key in ["base","shade","deep","shine","tip_tint"]: paint.set_shader_parameter(key,tone[key])
		paint.next_pass.set_shader_parameter("ink",tone.ink)
	face.set_shader_parameter("brow_ink",tone.brow)


func sway(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	super(t,stride,motion,cast,roll)
	var pulse := sin(PI*cast)
	var tuck := smoothstep(.02,.23,roll)*(1.-smoothstep(.73,.96,roll))
	var bounce := sin(2.*stride-.56)*motion
	var swing := sin(stride+.65)*motion
	plume.rotation.z = .06*sin(t*2.8)+.115*bounce+.22*pulse
	plume.scale = Vector3.ONE*(1.-.81*tuck)
	pony.rotation = Vector3(.046*sin(t*2.)+motion*.30+.137*bounce+.43*pulse-.49*tuck,.081*swing+.12*pulse,.047*sin(t*2.8)+.059*bounce+.13*swing)
	pony.scale = Vector3.ONE*(1.-.82*tuck)
	fall.rotation = Vector3(.020*sin(t*2.25)+.20*motion+.060*bounce+.22*pulse,.060*swing+.055*pulse,.030*sin(t*2.17)+.052*swing)
	fall.scale = Vector3(1.-.13*tuck,1.-.86*tuck,1.-.40*tuck)
	trail.rotation = Vector3(.049*sin(t*2.13)+.34*motion+.077*bounce+.31*pulse,.025+.12*swing,.047*sin(t*2.98)+.11*swing+.21*motion+.23*pulse)
	trail.scale = Vector3.ONE*(1.-.85*tuck)
	for i in 2:
		var s := -1. if i==0 else 1.
		sides[i].rotation = Vector3(-.02+.030*sin(t*2.16+i)+.060*bounce+.090*pulse,.04*swing,s*(.030*sin(t*2.81+i)+.055*swing+.10*pulse))
		sides[i].scale = Vector3(1.,1.-.69*tuck,1.-.16*tuck)
		pendants[i].rotation = Vector3(.095*sin(t*4.)+.24*bounce,0.,.127*swing+.05*sin(t*3.))
