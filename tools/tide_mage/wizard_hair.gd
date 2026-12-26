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
var wind := Vector2.ZERO
var _locks := Spring.new()
var _tips := Spring.new()
var _fringe := Spring.new()
var _left := Spring.new()
var _right := Spring.new()
var _arm_l: Node3D
var _arm_r: Node3D
var _last_time := -1.
var _head := Transform3D.IDENTITY


func build(head: Node3D, shape_id := Features.ROUND) -> void:
	_arm_l = head.get_node("../arm_l")
	_arm_r = head.get_node("../arm_r")
	face = Features.attach(head,0,shape_id,true)
	portrait = head.get_node("Portrait")
	# 耳朵藏在厚髮下，避免耳輪穿出一小段亮線。
	head.get_node("Skin").scale.x = .915
	face_meshes[shape_id] = portrait.mesh
	for index in [1,2,Features.ROUND]:
		if index!=shape_id: face_meshes[index] = Features.sculpt(index,true)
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


# 額前從偏分向兩側梳開。主束順著眉弓收回耳前，短束與主束錯開。
func _bob_fringe(cut: Geo) -> void:
	var front := Vector3(0,.14,1.)
	_lock(cut,[Vector3(.058,.569,.074),Vector3(.023,.527,.172),
		Vector3(-.056,.453,.246),Vector3(-.132,.362,.238),
		Vector3(-.162,.289,.204),Vector3(-.192,.212,.162)],
		[.018,.063,.061,.043,.029,.0001],front,MIST,BLUEGRAY,.22)
	_lock(cut,[Vector3(.066,.554,.117),Vector3(.060,.483,.230),
		Vector3(.006,.389,.272),Vector3(-.056,.318,.264),
		Vector3(-.104,.275,.245),Vector3(-.148,.242,.207),Vector3(-.186,.215,.175)],
		[.016,.042,.053,.048,.028,.017,.0002],front,MILK,MIST,.21)
	# 眉間只留一束，末段循髮流向外繞，從斜側看仍有厚薄。
	_lock(cut,[Vector3(.067,.500,.206),Vector3(.064,.429,.262),
		Vector3(.033,.348,.280),Vector3(.002,.290,.265),Vector3(-.022,.257,.246),
		Vector3(-.032,.236,.231)],
		[.011,.037,.036,.022,.010,.0001],front,MIST,BLUEGRAY,.22)
	_lock(cut,[Vector3(.058,.495,.234),Vector3(.046,.410,.274),
		Vector3(-.018,.323,.286),Vector3(-.074,.280,.266),Vector3(-.135,.247,.226)],
		[.007,.025,.022,.011,.0001],front,MILK,MIST,.20)
	_lock(cut,[Vector3(.124,.444,.196),Vector3(.148,.370,.223),
		Vector3(.156,.332,.219),Vector3(.180,.301,.195)],
		[.024,.041,.032,.012],Vector3(.55,0.,1.),MIST,BLUEGRAY,.34,false)
	_lock(cut,[Vector3(.042,.571,.086),Vector3(.108,.483,.204),
		Vector3(.113,.387,.249),Vector3(.130,.326,.239),Vector3(.196,.289,.186)],
		[.021,.048,.046,.026,.0001],Vector3(.3,.24,1.),MIST,BLUEGRAY,.36)
	_lock(cut,[Vector3(.054,.540,.148),Vector3(.097,.465,.234),
		Vector3(.103,.383,.260),Vector3(.116,.328,.247),Vector3(.164,.292,.221)],
		[.009,.026,.017,.010,.0001],front,MILK,MIST,.26)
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
		Vector3(-.125,.283,.254),Vector3(-.169,.251,.208),Vector3(-.192,.226,.170)],
		[.004,.018,.014,.008,.0001],front,MIST,BLUEGRAY,.24)
	# 斜看時用底層填平瀏海與鬢角的間隙。
	_lock(cut,[Vector3(-.076,.409,.212),Vector3(-.125,.330,.224),
		Vector3(-.151,.276,.214),Vector3(-.185,.225,.173)],
		[.016,.044,.034,.010],Vector3(-.4,0.,1.),BLUEGRAY,SHADOW,.24,false)
	for s: float in [-1.,1.]:
		var side := Vector3(.68*s,0.,1.)
		# 眼尾外緣向耳側轉，避免髮尖橫穿眼線或在側臉折成鉤狀。
		_lock(cut,[Vector3(.175*s,.304,.208),Vector3(.192*s,.242,.172),
			Vector3(.185*s,.198,.153),Vector3(.164*s,.163,.151),Vector3(.162*s,.122+.012*s,.153)],
			[.004,.012,.009,.005,.0001],side,MILK,MIST,.21)
		_lock(cut,[Vector3(.169*s,.362,.218),Vector3(.190*s,.299,.202),
			Vector3(.202*s,.222,.155),Vector3(.188*s,.156,.152),
			Vector3(.161*s,.120,.148),Vector3(.126*s,.089+.014*s,.142)],
			[.004,.019,.020,.016,.010,.0001],side,MILK,MIST,.24)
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
		Vector3(-.065,.304,.278),Vector3(-.117,.266,.246),Vector3(-.164,.233,.205)],
		[.003,.016,.014,.007,.0001],front,MILK,MIST,.24)
	_lock(cut,[Vector3(.049,.390,.284),Vector3(.012,.339,.295),
		Vector3(-.023,.302,.288),Vector3(-.060,.281,.266),Vector3(-.099,.256,.251)],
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
		var lean := .033*sin(1.94*i+.38)
		var tip := .041+.023*sin(i*3.81+.38)
		_back_lock(cut,angle,lean,tip,.045+.010*sin(i*3.5))
		if i%3!=0:
			_back_lock(cut,angle+.125,.67*lean,tip+.032,.010)


func _back_lock(cut: Geo, angle: float, lean: float, tip: float, width: float) -> void:
	var side := Vector3(sin(angle),0.,-cos(angle))
	var across := Vector3(cos(angle),0.,sin(angle))
	var shell := .007 if width<.02 else 0.
	_lock(cut,[side*.253+Vector3(.008,.451,-.015)+across*.039,
		side*(.281+shell)+Vector3(0,.354,-.016)+across*(.032+.48*lean),
		side*(.283+shell)+Vector3(0,.248,-.022)+across*(.011+.64*lean),
		side*(.282+shell)+Vector3(0,.170,-.026)-across*(.013-.20*lean),
		side*(.263+shell)+Vector3(0,.109,-.029)-across*(.026+.54*lean),
		side*.235+Vector3(0,tip+.020,-.033)-across*(.048+lean),
		side*.201+Vector3(0,tip,-.033)-across*(.075+lean)],
		[.001,.68*width,width,.96*width,.79*width,.39*width,.0001],side,MIST,BLUEGRAY,.17)


# 薄束從耳後向外翻，避開眼睛和頸口。左右兩側保持原本的長短差。
func _loose_ends(cut: Geo) -> void:
	for s: float in [-1.,1.]:
		var side := Vector3(s,0.,-.16)
		_lock(cut,[Vector3(.244*s,.352,.077),Vector3(.270*s,.262,.040),
			Vector3(.274*s,.184,.021),Vector3(.251*s,.113,.029),
			Vector3(.241*s,.078,.054),Vector3(.251*s,.049-.004*s,.038)],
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
		# 把偏分瀏海的末梢抬離上眼線，仍保留中央短束與原本的分線。
		var fringe := smoothstep(.175,.235,p.z)*(1.-smoothstep(.231,.31,p.y))
		p.y += fringe*(.008+.011*smoothstep(.016,.084,-p.x))
		p.z -= .008*fringe
		# 偏分低側的髮尾順著眉弓分開，留出眉峰和眉心。
		var brow := smoothstep(.168,.227,p.z)*(1.-smoothstep(.257,.361,p.y))
		p.y += .008*brow*smoothstep(.025,.10,-p.x)
		p.x += .007*brow*(1.-smoothstep(.028,.103,absf(p.x+.034)))
		# 眼窩後收後，鬢髮在眼尾上方也向耳朵梳，保留正側面的眼裂。
		var eye := smoothstep(.126,.185,absf(p.x))*smoothstep(.065,.158,p.z)
		p.z -= .033*eye*smoothstep(.115,.202,p.y)*(1.-smoothstep(.221,.31,p.y))
		# 轉到 60° 時，遠側兩鬢的長尖需留在鼻底和嘴線的後方。
		var cheek := smoothstep(.065,.118,p.z)*(1.-smoothstep(.112,.158,p.y))
		p.z -= .028*cheek*smoothstep(.083,.119,absf(p.x))
		part._v[i] = p
	var mesh := part.finish_with_outline(.34,Color("151324"))
	hair_material = mesh.material_override
	hair_material.shader = preload("res://tools/tide_mage/wizard_hair.gdshader")


# 和披肩使用相同的抬臂量，將肩線兩端和袖山半徑轉到髮束所在的頭部座標。
func _shoulder(arm: Node3D, to_head: Transform3D) -> Vector4:
	var lift := smoothstep(-.955,-.47,-arm.basis.y.y)
	var center := to_head*(arm.position+Vector3.UP*.012*lift)
	return Vector4(center.x,center.y,center.z,(.088+.007*lift)*to_head.basis.y.length())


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
		# 風沿角色的 X、Z 軸吹，向前的風會抵消跑動時的後拖。
		var gust := wind.limit_length()
		var goal := Vector4(-.123*turn,sway_x+.033*gust.x,lift+.008*gust.length(),drag-.029*gust.y)
		goal *= 1.-.70*sin(PI*roll)
		_locks.advance(goal,dt,19.,16.)
		_tips.advance(goal*1.16,dt,15.,10.2)
		# 前額短束最先收住。+X 是角色左側，這側的鬢髮留得較長。
		_fringe.advance(goal,dt,31.,27.)
		_left.advance(goal,dt,21.,15.)
		_right.advance(goal,dt,25.,19.)
	else:
		_locks.reset()
		_tips.reset()
		_fringe.reset()
		_left.reset()
		_right.reset()
	_head = now
	_last_time = t
	var head: Node3D = locks_root.get_parent()
	var to_head := head.transform.affine_inverse()
	var shoulder_l := _shoulder(_arm_l,to_head)
	var shoulder_r := _shoulder(_arm_r,to_head)
	for mat: ShaderMaterial in [hair_material,hair_material.next_pass]:
		mat.set_shader_parameter("hair_motion",_locks.offset)
		mat.set_shader_parameter("hair_tips",_tips.offset)
		mat.set_shader_parameter("hair_fringe",_fringe.offset)
		mat.set_shader_parameter("hair_left",_left.offset)
		mat.set_shader_parameter("hair_right",_right.offset)
		mat.set_shader_parameter("hair_shoulder_l",shoulder_l)
		mat.set_shader_parameter("hair_shoulder_r",shoulder_r)
