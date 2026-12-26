extends "res://tools/tide_mage/coiffure.gd"
## 延用短髮的分線，露出眼尾與頦下。只建短髮，不帶試衣間的耳飾、髮針與長髮。
# x 為繞頭部的轉角，y、z、w 分別為髮尖的側移、上提及後拖距離。
# 以阻尼彈簧的解析解更新。細髮比內層髮束更晚跟上，鬆開時會輕微回彈。
class Spring:
	var offset := Vector4.ZERO
	var velocity := Vector4.ZERO

	func advance(goal: Vector4, dt: float, frequency: float, decay: float) -> void:
		var x := offset-goal
		var c := cos(frequency*dt)
		var s := sin(frequency*dt)/frequency
		var fade := exp(-decay*dt)
		offset = goal+fade*((c+decay*s)*x+s*velocity)
		velocity = fade*((c-decay*s)*velocity-(frequency*frequency+decay*decay)*s*x)

	func reset() -> void:
		offset = Vector4.ZERO
		velocity = Vector4.ZERO


var travel := Vector3.BACK
var _locks := Spring.new()
var _tips := Spring.new()
var _last_time := -1.
var _head := Transform3D.IDENTITY


func build(head: Node3D, shape_id := Features.ROUND) -> void:
	face = Features.attach(head,0,shape_id)
	portrait = head.get_node("Portrait")
	# 耳朵藏在厚髮下，避免耳輪穿出一小段亮線。
	head.get_node("Skin").scale.x = .915
	face_meshes[shape_id] = portrait.mesh
	for index in [1,2,Features.ROUND]:
		if index!=shape_id: face_meshes[index] = Features.sculpt(index)
	set_face_shape(shape_id)
	locks_root = _node(head,Vector3.ZERO,"Hair")
	_bob(locks_root)
	face.set_shader_parameter("hair_tone",3)
	face.set_shader_parameter("cut",0)


func set_face_shape(index: int) -> void:
	super(index)
	# 收窄圓頦的臉頰後，耳垂要往鬢髮裡藏，避免正面露出粉色尖角。
	portrait.get_parent().get_node("Skin").position.y = .023 if index==Features.ROUND else 0.


func _hair_pin() -> void:
	pass


# 第二層留出長短差。眉間和耳前的細束會跟著頭部轉動，不把細絲畫死在臉上。
func _bob_fringe(cut: Geo) -> void:
	super(cut)
	var front := Vector3(0,.14,1.)
	_lock(cut,[Vector3(.054,.389,.284),Vector3(.009,.336,.289),
		Vector3(-.046,.285,.280),Vector3(-.085,.255,.261),Vector3(-.109,.245,.253)],
		[.003,.010,.008,.004,.0001],front,MILK,MIST,.22)
	_lock(cut,[Vector3(.056,.403,.279),Vector3(.035,.331,.293),
		Vector3(.004,.277,.282),Vector3(-.004,.254,.272),Vector3(-.002,.238,.263)],
		[.002,.011,.007,.003,.0001],front,MIST,BLUEGRAY,.23)
	_lock(cut,[Vector3(.086,.418,.262),Vector3(.091,.363,.270),
		Vector3(.108,.329,.256),Vector3(.143,.301,.243),Vector3(.162,.281,.221)],
		[.004,.017,.013,.005,.0001],front,MILK,MIST,.20)
	# 側看露出的髮根小縫靠內層髮片擋住，前景留細束分出長短。
	_lock(cut,[Vector3(.078,.407,.216),Vector3(.111,.348,.233),
		Vector3(.149,.305,.217),Vector3(.188,.273,.174)],
		[.008,.029,.023,.0002],Vector3(.4,.15,1.),BLUEGRAY,SHADOW,.21,false)
	_lock(cut,[Vector3(.074,.389,.274),Vector3(.093,.343,.274),
		Vector3(.117,.303,.259),Vector3(.148,.286,.234),Vector3(.161,.266,.214)],
		[.004,.006,.0045,.003,.0001],front,MILK,MIST,.19)
	_lock(cut,[Vector3(-.043,.400,.266),Vector3(-.083,.340,.273),
		Vector3(-.123,.263,.256),Vector3(-.158,.211,.221),Vector3(-.192,.198,.193)],
		[.004,.014,.010,.004,.0001],front,MIST,BLUEGRAY,.24)
	# 斜看時用底層填平瀏海與鬢角的間隙。
	_lock(cut,[Vector3(-.076,.409,.212),Vector3(-.125,.330,.224),
		Vector3(-.151,.276,.214),Vector3(-.165,.227,.193)],
		[.016,.044,.029,.0001],Vector3(-.4,0.,1.),BLUEGRAY,SHADOW,.24,false)
	for s: float in [-1.,1.]:
		var side := Vector3(.68*s,0.,1.)
		# 眼尾外緣向耳側轉，避免髮尖橫穿眼線或在側臉折成鉤狀。
		_lock(cut,[Vector3(.175*s,.304,.208),Vector3(.192*s,.242,.172),
			Vector3(.190*s,.195,.148),Vector3(.174*s,.161,.152),Vector3(.153*s,.124+.008*s,.167)],
			[.004,.010,.006,.003,.0001],side,MILK,MIST,.21)
		_lock(cut,[Vector3(.169*s,.362,.218),Vector3(.190*s,.299,.202),
			Vector3(.202*s,.222,.155),Vector3(.188*s,.156,.152),
			Vector3(.167*s,.120,.154),Vector3(.140*s,.093+.012*s,.154)],
			[.004,.015,.014,.009,.005,.0001],side,MILK,MIST,.24)
		_lock(cut,[Vector3(.237*s,.322,.143),Vector3(.247*s,.242,.097),
			Vector3(.233*s,.166,.075),Vector3(.195*s,.098,.096),Vector3(.159*s,.066,.088)],
			[.005,.021,.017,.010,.0001],side,MIST,BLUEGRAY,.24)
	_wisps(cut)
	_back_layers(cut)
	_loose_ends(cut)


# 髮束表面的小片從寬束裡抽出，尖端沿原本的流向錯開。
func _wisps(cut: Geo) -> void:
	var front := Vector3(0,.12,1.)
	_lock(cut,[Vector3(.014,.420,.273),Vector3(-.024,.358,.290),
		Vector3(-.065,.300,.278),Vector3(-.104,.250,.261),Vector3(-.145,.217,.228)],
		[.003,.016,.012,.005,.0001],front,MILK,MIST,.24)
	_lock(cut,[Vector3(.049,.390,.284),Vector3(.012,.339,.295),
		Vector3(-.026,.291,.288),Vector3(-.048,.263,.275),Vector3(-.058,.242,.260)],
		[.002,.008,.006,.003,.0001],front,MIST,BLUEGRAY,.25)
	_lock(cut,[Vector3(.084,.410,.264),Vector3(.082,.357,.282),
		Vector3(.099,.322,.272),Vector3(.132,.298,.249),Vector3(.153,.285,.232)],
		[.002,.009,.010,.004,.0001],front,MILK,MIST,.19)
	_lock(cut,[Vector3(.095,.420,.254),Vector3(.114,.369,.267),
		Vector3(.132,.325,.248),Vector3(.166,.291,.222),Vector3(.176,.269,.212)],
		[.001,.010,.006,.003,.0001],front,MIST,BLUEGRAY,.22)
	for s: float in [-1.,1.]:
		var side := Vector3(.8*s,0.,1.)
		_lock(cut,[Vector3(.167*s,.346,.219),Vector3(.185*s,.291,.210),
			Vector3(.202*s,.225,.175),Vector3(.186*s,.159,.169),
			Vector3(.158*s,.126,.164),Vector3(.146*s,.102+.006*s,.169)],
			[.002,.012,.016,.010,.003,.0001],side,MILK,MIST,.22)
		_lock(cut,[Vector3(.208*s,.403,.197),Vector3(.232*s,.278,.158),
			Vector3(.238*s,.192,.126),Vector3(.218*s,.134,.115),
			Vector3(.181*s,.095,.128),Vector3(.164*s,.076-.005*s,.125)],
			[.001,.014,.013,.007,.004,.0001],side,MIST,BLUEGRAY,.24)
		_lock(cut,[Vector3(.221*s,.275,.153),Vector3(.231*s,.211,.149),
			Vector3(.218*s,.163,.130),Vector3(.189*s,.111,.146)],
			[.002,.007,.005,.0001],side,MILK,MIST,.24)
		# 由帽簷下穿過耳後，接住鬢角與底髮之間的亮面。
		var temple := Vector3(s,0.,.42)
		_lock(cut,[Vector3(.222*s,.406,.145),Vector3(.249*s,.326,.111),
			Vector3(.267*s,.236,.061),Vector3(.254*s,.160,.058),
			Vector3(.223*s,.098,.078),Vector3(.204*s,.078+.004*s,.081)],
			[.008,.029,.032,.024,.009,.0001],temple,MILK,MIST,.19)
		_lock(cut,[Vector3(.239*s,.355,.101),Vector3(.258*s,.289,.094),
			Vector3(.261*s,.220,.082),Vector3(.241*s,.159,.092),Vector3(.220*s,.128,.086)],
			[.001,.010,.009,.006,.0001],temple,MIST,BLUEGRAY,.23)
		_lock(cut,[Vector3(.244*s,.421,.085),Vector3(.272*s,.353,.037),
			Vector3(.276*s,.280,.008),Vector3(.274*s,.210,-.012),
			Vector3(.256*s,.131,.007),Vector3(.232*s,.073,.041),
			Vector3(.213*s,.041+.006*s,.054)],
			[.004,.034,.041,.034,.026,.014,.0001],Vector3(s,0.,.03),MIST,BLUEGRAY,.17)
		_lock(cut,[Vector3(.244*s,.408,.093),Vector3(.274*s,.339,.067),
			Vector3(.282*s,.273,.022),Vector3(.280*s,.208,.012),Vector3(.268*s,.156,.026)],
			[.002,.009,.011,.007,.0001],temple,MILK,MIST,.19)


# 讓後髮的大小束共享髮流，從帽簷下方開始出露，以弧形貼著後腦收到頸後。
func _back_layers(cut: Geo) -> void:
	for i in range(-4,5):
		var angle := .323*i+.042*sin(i*2.36)+.035
		var lean := .024*sin(1.94*i+.38)
		var tip := .046+.019*sin(i*3.81+.38)
		_back_lock(cut,angle,lean,tip,.035+.010*sin(i*3.5))
		if i%3!=0:
			_back_lock(cut,angle+.125,.67*lean,tip+.032,.010)


func _back_lock(cut: Geo, angle: float, lean: float, tip: float, width: float) -> void:
	var side := Vector3(sin(angle),0.,-cos(angle))
	var across := Vector3(cos(angle),0.,sin(angle))
	var shell := .007 if width<.02 else 0.
	_lock(cut,[side*.253+Vector3(.008,.451,-.015)+across*.039,
		side*(.281+shell)+Vector3(0,.354,-.016)+across*(.032+.48*lean),
		side*(.283+shell)+Vector3(0,.248,-.022)+across*(.011+.64*lean),
		side*(.271+shell)+Vector3(0,.170,-.026)-across*(.013-.20*lean),
		side*(.255+shell)+Vector3(0,.109,-.029)-across*(.026+.54*lean),
		side*.218+Vector3(0,tip,-.033)-across*(.051+lean)],
		[.001,.68*width,width,.96*width,.53*width,.0001],side,MIST,BLUEGRAY,.15)


# 薄束從耳後向外翻，避開眼睛和頸口。左右兩側保持原本的長短差。
func _loose_ends(cut: Geo) -> void:
	for s: float in [-1.,1.]:
		var side := Vector3(s,0.,-.16)
		_lock(cut,[Vector3(.244*s,.352,.077),Vector3(.270*s,.262,.040),
			Vector3(.274*s,.184,.021),Vector3(.251*s,.113,.029),
			Vector3(.241*s,.064,.061),Vector3(.252*s,.031-.012*s,.095)],
			[.002,.013,.018,.014,.006,.0001],Vector3(s,0.,.34),MILK,MIST,.19)
		_lock(cut,[Vector3(.257*s,.334,-.031),Vector3(.275*s,.239,-.062),
			Vector3(.264*s,.141,-.068),Vector3(.249*s,.087,-.098),
			Vector3(.253*s,.051,-.143),Vector3(.266*s,.039+.011*s,-.167)],
			[.003,.023,.019,.012,.005,.0001],side,MIST,BLUEGRAY,.19)
		_lock(cut,[Vector3(.241*s,.332,-.113),Vector3(.266*s,.244,-.127),
			Vector3(.254*s,.162,-.128),Vector3(.226*s,.092,-.164),
			Vector3(.201*s,.048,-.193),Vector3(.209*s,.022+.009*s,-.221)],
			[.003,.020,.026,.018,.008,.0001],side,MILK,MIST,.18)
		_lock(cut,[Vector3(.224*s,.302,-.149),Vector3(.255*s,.206,-.157),
			Vector3(.240*s,.126,-.172),Vector3(.226*s,.086,-.205),Vector3(.223*s,.078,-.235)],
			[.003,.009,.008,.004,.0001],side,MIST,BLUEGRAY,.22)


# 紀錄每束髮絲的橫截面與長度，讓色帶順著頭髮彎曲。
func _lock(g: RefCounted, path: Array, widths: Array, normal: Vector3, base := Color("e6f4ff"), end := Color("9ec5ef"), thickness := .50, rays := true) -> void:
	var first: int = g._v.size()
	g._uv.resize(first)
	super(g,path,widths,normal,base,end,thickness,rays)
	const RING := 17
	var length: int = (g._v.size()-first)/RING-1
	# B 記錄束寬，A 保留各束的反光與擺動差異，GPU 以此調整明暗筆觸。
	var variation := .5+.5*sin(39.*path[1].x+27.*path[1].z)
	var span := clampf(float(widths.max())/.07,0.,1.)
	var tip: Vector3 = path.back()
	var bangs := tip.z>.22 and absf(tip.x)<.11
	for i in length+1:
		var t := float(i)/length
		var center := _curve(path,t) if bangs else Vector3.ZERO
		for j in RING:
			g._uv.append(Vector2(sin(TAU*j/(RING-1)),t))
			var index := first+i*RING+j
			if bangs:
				g._v[index] = g._v[index].lerp(center,.54*smoothstep(.72,1.,t))
			var tint: Color = g._c[index]
			g._c[index] = Color(tint.r,tint.g,span,variation)


func _finish_hair(part: Geo) -> void:
	for i in part._v.size():
		var p := part._v[i]
		var w := smoothstep(.115,.175,absf(p.x))
		var sweep := 1.-smoothstep(.110,.31,p.y)
		# 內層鬢髮從顴骨順勢落下，將中段的橫切邊轉為向下收窄的髮尖。
		var temple := smoothstep(.113,.160,p.z)*(1.-smoothstep(.120,.180,p.y))
		var end := temple*(1.-smoothstep(.112,.172,absf(p.x)))
		p.y -= .026*end
		p.x += .010*end*signf(p.x)
		p.z -= .044*sweep*w*smoothstep(-.010,.16,p.z)
		p.y += .029*(1.-smoothstep(-.15,-.08,p.x))*(1.-smoothstep(.215,.34,p.y))
		p.z += .035*(1.-smoothstep(.022,.20,p.y))*(1.-smoothstep(-.24,-.07,p.z))
		part._v[i] = p
	var mesh := part.finish_with_outline(.34,Color("151324"))
	hair_material = mesh.material_override
	hair_material.shader = preload("res://tools/tide_mage/wizard_hair.gdshader")


func sway(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	var now := locks_root.global_transform.orthonormalized()
	var dt := t-_last_time
	# 比較兩次頭部姿勢，讓待機張望、轉身、加速與急停都有反應。切圖或跳幀不積累衝量。
	if dt>0. and dt<.15 and _head.origin.distance_to(now.origin)<1.6:
		var rate := (_head.basis.inverse()*now.basis).get_euler()/dt
		var turn := clampf(rate.y/4.,-1.,1.)
		var nod := clampf(rate.x/2.,-1.,1.)
		var sway_x := .007*sin(t*2.08)+.004*sin(t*3.73+.63)
		sway_x += motion*(.015*sin(stride-.46)-.029*travel.x)
		var lift := motion*(.008+.011*sin(2.*stride-.84))+.008*absf(turn)
		var drag := .031*motion*travel.z+.015*sin(PI*cast)-.013*nod
		var goal := Vector4(-.123*turn,sway_x,lift,drag)
		goal *= 1.-.70*sin(PI*roll)
		_locks.advance(goal,dt,19.,16.)
		_tips.advance(goal*1.16,dt,15.,10.2)
	else:
		_locks.reset()
		_tips.reset()
	_head = now
	_last_time = t
	for mat: ShaderMaterial in [hair_material,hair_material.next_pass]:
		mat.set_shader_parameter("hair_motion",_locks.offset)
		mat.set_shader_parameter("hair_tips",_tips.offset)
