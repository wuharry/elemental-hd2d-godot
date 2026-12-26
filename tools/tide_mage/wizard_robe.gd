extends RefCounted
## 黑短髮小法師的短袍。用原稿的肩披、緞帶、琥珀釦和菱形襬紋，
## 沿用試衣間的關節、鞋楦和握杖點。+Z 面向前方。

const Geo := preload("res://tools/tide_mage/mesh.gd")
const Tailor := preload("res://tools/tide_mage/outfit.gd")
const Boots := preload("res://tools/tide_mage/boots.gd")
const LINING := Color("21162f")
const DARK := Color("332042")
const VELVET := Color("502960")
const VIOLET := Color("693b79")
const MAUVE := Color("8c559f")
const IRIS := Color("ac79c1")
const INDIGO := Color("3c2556")
const SATIN := Color("ce6174")
const PLUM := Color("520f2e")
const WINE := Color("892141")
const ROSE := Color("b53552")
const BRASS := Color("b4662c")
const GOLD := Color("ffc264")
const LIGHT := Color("fff0aa")
const SKIN := Color("f8d6c2")

var cut := Tailor.new()
var _hem := Node3D.new()
var _skirt_joint: Node3D
var _ribbons: Array[Node3D] = []
var _cuffs: Array[Node3D] = []
var _hips: Array[Node3D] = []
var _shoulders: Array[Node3D] = []
var _cape: Array[MeshInstance3D] = []


func build(j: Dictionary) -> void:
	_bodice(j.chest)
	_bow(j.chest)
	_waist(j.body)
	j.skirt.add_child(_hem)
	_skirt_joint = j.skirt.get_parent()
	_skirt(_hem)
	var boots := Boots.new()
	for s: int in [-1,1]:
		var suffix := "_r" if s < 0 else "_l"
		_shoulders.append(j["arm"+suffix].get_parent())
		_sleeve(j["arm"+suffix],j["fore"+suffix],s)
		_hand(j["hand"+suffix],s<0)
		_hips.append(j["thigh"+suffix].get_parent())
		_stocking(j["thigh"+suffix],j["shin"+suffix],s)
		boots._foot(j["foot"+suffix],true)


func pose(t: float, stride: float, motion: float, cast: float, roll: float, gesture := 0.) -> void:
	var tuck := smoothstep(.015,.264,roll)*(1.-smoothstep(.724,.976,roll))
	var spell := sin(PI*cast)
	# 前襬由抬得較高的大腿撐起。翻滾時裙骨本身也在旋轉，扣掉已經抬起的角度。
	var rise := 0.
	for hip in _hips:
		var leg := -hip.basis.y
		rise = maxf(rise,atan2(leg.z,-leg.y))
	var sweep := sin(stride-.58)*motion
	_hem.rotation = Vector3(-maxf(0.,rise-.48)-_skirt_joint.rotation.x,
			.056*sweep+.011*sin(2.2*t),.035*sweep)
	_hem.scale = Vector3(1.+.045*spell,1.-.19*tuck,1.+.05*motion)
	for i in 2:
		var lift := smoothstep(-.955,-.47,-_shoulders[i].basis.y.y)
		for part in _cape:
			part.set_blend_shape_value(i,lift)
		var side := 2.*i-1.
		var breeze := sin(3.*t+.6*i)
		_ribbons[i].rotation = Vector3(-.06-.045*breeze-.13*motion-.22*spell,
				.08*breeze,.063*sweep+side*(.019*breeze+.12*spell))
		_cuffs[i].scale.y = 1.-.14*tuck-(.15*motion+.12*spell if i==0 else .13*gesture)


func _bodice(root: Node3D) -> void:
	var cloth := Geo.new(root)
	var gold := Geo.new(root,"metal")
	cut._profile(cloth,[[-.149,.135,.098],[-.090,.137,.107],[-.04,.142,.114],
		[.04,.152,.117],[.125,.179,.133,.006],[.182,.186,.135,.009],
		[.239,.192,.121,.003],[.276,.191,.105],[.318,.082,.073]],
		[LINING,DARK,VELVET,VELVET,VIOLET,VELVET,DARK,VELVET,DARK],32)
	for s: float in [-1.,1.]:
		cloth.tube([Vector3(.063*s,-.09,.096),Vector3(.067*s,.024,.104),
			Vector3(.088*s,.124,.124),Vector3(.141*s,.239,.086)],.006,DARK)
	for i in 3:
		var p := Vector3(0,.022+.047*i,.119+.010*i)
		gold.ellipsoid(p,Vector3(.009,.009,.005),GOLD,10,6)
	# 領緣貼頸，向兩肩放寬。前端在胸針兩側收起，背後的 V 尖較低。
	cut._profile(cloth,[[.299,.10,.087],[.327,.078,.076],[.349,.075,.070],
			[.351,.068,.064],[.351,.059,.052],[.345,.044,.037]],
			[DARK,VELVET,DARK,WINE,WINE,LINING],48)
	cloth.finish()
	gold.finish()
	cloth = Geo.new(root)
	gold = Geo.new(root,"metal")
	var collar := func(u: float,v: float) -> Vector3:
		var a := TAU*u
		var f := cos(a)
		var flare := 1.-v
		var shoulder := pow(absf(sin(a)),4.)
		var hem := .151+.108*pow(maxf(f,0.),10.)-.086*pow(maxf(-f,0.),10.)+.012*cos(4.*a)+.037*shoulder
		var y := lerpf(hem,.334,v)+(.045+.013*shoulder)*sin(PI*v)
		var x := .076+.277*(1.-pow(v,1.65))
		var z := .074+.096*flare+.017*sin(v*PI)+.111*shoulder*flare
		return Vector3(x*sin(a),y,z*f)
	cut._panel(cloth,collar,[0,.024,.067,.086,.14,.32,.47,.58,.72,.81,.89,1.],
			[LINING,BRASS,GOLD,INDIGO,DARK,VELVET,VIOLET,MAUVE,MAUVE,VIOLET,VELVET,DARK],96)
	cut._seam(gold,collar,Vector2(0,.041),Vector2(1,.041),96,.009,GOLD)
	# 內領向兩側展開。肩披前緣收在菱形胸針後，留出領結和寬袖之間的深色間隙。
	var yoke := func(u: float,v: float) -> Vector3:
		var f := cos(TAU*u)
		var corner := .54-.42*pow(maxf(f,0.),10.)-.31*pow(maxf(-f,0.),16.)
		var p: Vector3 = collar.call(u,lerpf(corner,1.,v))
		return p+Vector3(sin(TAU*u),1.,f)*.009
	cut._panel(cloth,yoke,[0.,.06,.12,.42,.80,1.],[DARK,IRIS,INDIGO,INDIGO,DARK,LINING],96)
	cut._seam(cloth,yoke,Vector2(0,0),Vector2(1,0),96,.004,DARK)
	cut._seam(gold,yoke,Vector2(0,.85),Vector2(1,.85),96,.0035,GOLD)
	_embroider(gold,yoke,Vector2(.5,.39),Vector2(.032,.31))
	_lift_shoulders(cloth.finish())
	_lift_shoulders(gold.finish())


# 菱形空心金繡貼著曲面，箔邊內折，中央保留外袍本色。
func _embroider(gold: Geo, panel: Callable, at: Vector2, span: Vector2) -> void:
	var corners := [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
	for i in 4:
		var stroke := func(u: float,v: float) -> Vector3:
			var d: Vector2 = corners[i].lerp(corners[(i+1)%4],u)
			var uv := at+d*span*lerpf(.60,1.,v)
			var p: Vector3 = panel.call(uv.x,uv.y)
			var du: Vector3 = panel.call(uv.x+.0005,uv.y)-p
			var dv: Vector3 = panel.call(uv.x,uv.y+.0005)-p
			return p+du.cross(dv).normalized()*(.003+.005*sin(PI*v))
		cut._panel(gold,stroke,[0.,.25,.81,1.],
				[BRASS,GOLD,LIGHT if i in [1,2] else GOLD,BRASS],8)


# 用布面自己的座標縫星，讓星尖沿著袖筒、褶襉和肩線貼合。
func _star_stitch(gold: Geo, panel: Callable, at: Vector2, span: Vector2) -> void:
	var rows := []
	for amount: float in [0.,.35,.70,1.]:
		var ring := []
		for i in 9:
			var a := PI*.25*i
			var uv := at+Vector2(sin(a),cos(a))*span*amount*(.38 if i%2 else 1.)
			var p: Vector3 = panel.call(uv.x,uv.y)
			var du: Vector3 = panel.call(uv.x+.0005,uv.y)-p
			var dv: Vector3 = panel.call(uv.x,uv.y+.0005)-p
			ring.append(p+du.cross(dv).normalized()*(.003+.003*(1.-amount)))
		rows.append(ring)
	gold.grid(rows,[LIGHT,LIGHT,GOLD,GOLD])


# 左右手抬起時各自撐開肩披。布面和金線用同一條變形曲線，領口及胸針不動。
func _lift_shoulders(part: MeshInstance3D) -> void:
	var base := part.mesh.surface_get_arrays(0)
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	var lifts: Array[Array] = []
	for s: float in [-1.,1.]:
		mesh.add_blend_shape("Right" if s<0. else "Left")
		var delta := PackedVector3Array()
		for p: Vector3 in base[Mesh.ARRAY_VERTEX]:
			var w := smoothstep(.085,.210,s*p.x)
			delta.append(Vector3(.07*p.x,.35+.08*(p.y-.24)-p.y,.22*p.z)*w)
		var lift := []
		lift.resize(Mesh.ARRAY_MAX)
		lift[Mesh.ARRAY_VERTEX] = delta
		var normals := PackedVector3Array()
		normals.resize(delta.size())
		lift[Mesh.ARRAY_NORMAL] = normals
		if base[Mesh.ARRAY_TANGENT] != null:
			var tangents := PackedFloat32Array()
			tangents.resize(delta.size()*4)
			lift[Mesh.ARRAY_TANGENT] = tangents
		lifts.append(lift)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,lifts)
	part.mesh = mesh
	_cape.append(part)


func _bow(root: Node3D) -> void:
	var ribbon := Geo.new(root)
	var gold := Geo.new(root,"metal")
	var gem := Geo.new(root,"jewel")
	var pin := Vector3(0,.277,.184)
	for s: float in [-1.,1.]:
		# 從中央結繞至外緣再折回的緞帶，兩道折痕由釦下散開。
		var loop := func(u: float,v: float) -> Vector3:
			var a := TAU*u
			var fold := .5-.5*cos(a)
			var w := 2.*v-1.
			return pin+Vector3(s*(.010+(.137-.012*w*w-.014*w)*fold),
					(.022+.033*fold)*w-.075*fold,
					-.027*fold+.028*sin(a)+.010*cos(w*PI*1.6))
		cut._panel(ribbon,loop,[0,.06,.10,.25,.48,.70,.88,.94,1.],
				[PLUM,ROSE,WINE,ROSE,PLUM,WINE,ROSE,SATIN,WINE],32)
		for edge: float in [0.,1.]:
			var seam := func(u: float,v: float) -> Vector3:
				var p: Vector3 = loop.call(.5*u,edge)
				return p.lerp(loop.call(1.-.5*u,edge),v)
			cut._panel(ribbon,seam,[0,1.],[WINE,PLUM],14)
		var tail := Node3D.new()
		root.add_child(tail)
		_ribbons.append(tail)
		tail.position = pin
		var silk := Geo.new(tail)
		var strip := func(u: float,v: float) -> Vector3:
			var w := 2.*u-1.
			var r := 1.-v
			return Vector3(s*(.070*r+w*(.016+.030*sin(r*2.2))),
					-r*(.194+.031*absf(w)+.007*s-.010*w),
					.035*sin(r*PI)-.028*r+.009*cos(w*PI)-.01*w*r)
		cut._panel(silk,strip,[0,.03,.10,.26,.55,.82,1.],[PLUM,ROSE,WINE,ROSE,WINE,WINE,PLUM],16)
		for edge: float in [0.,1.]:
			cut._seam(silk,strip,Vector2(edge,0),Vector2(edge,1),10,.0033,PLUM)
		silk.finish()
	var center := pin+Vector3.BACK*.040
	var rim := [Vector3.UP*.055,Vector3.RIGHT*.059,Vector3.DOWN*.055,Vector3.LEFT*.059]
	for i in 4:
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[(i+1)%4]
		var c := center+a*.58+Vector3.BACK*.008
		var d := center+b*.58+Vector3.BACK*.008
		gold.quad(center+a,center+b,d,c,LIGHT if i in [0,3] else GOLD)
		gold.quad(pin+a*.81,pin+b*.81,center+b,center+a,BRASS)
		gem.tri(c,d,center+Vector3.BACK*.025,
				[Color("ff7938"),Color("bc2c24"),Color("940f26"),Color("ffb744")][i])
	ribbon.finish()
	gold.finish()
	gem.finish()


func _waist(root: Node3D) -> void:
	var sash := Geo.new(root)
	cut._profile(sash,[[-.107,.133,.107],[-.074,.18,.124],[.008,.184,.128],
			[.093,.163,.130],[.168,.143,.119]], [LINING,LINING,DARK,VELVET,DARK])
	cut._profile(sash,[[.085,.162,.137],[.095,.171,.142],[.109,.166,.136],
			[.139,.161,.132],[.157,.157,.127],[.168,.145,.119]],
			[LINING,PLUM,DARK,DARK,PLUM,LINING],32)
	var gold := Geo.new(root,"metal")
	var belt := func(u: float,v: float) -> Vector3:
		var a := TAU*u
		var taper := .011*v
		return Vector3((.173-taper)*sin(a),.094+.059*v+.011*sin(a),(.145-taper)*cos(a))
	cut._panel(sash,belt,[0,.06,.22,.70,.88,1.],[LINING,PLUM,PLUM,WINE,PLUM,LINING],48)
	for h: float in [.075,.91]:
		for u: float in [0.,.5]:
			cut._seam(gold,belt,Vector2(u+.025,h),Vector2(u+.475,h),24,.0027,GOLD)
	for u: float in [.12,.38,.62,.88]:
		cut._seam(gold,belt,Vector2(u,0),Vector2(u,1),6,.006,BRASS)
	for u: float in [0.,.5]:
		var corners := [Vector2(0,1.25),Vector2(.055,.5),Vector2(0,-.25),Vector2(-.055,.5)]
		for i in 4:
			cut._seam(gold,belt,Vector2(u,0)+corners[i],Vector2(u,0)+corners[(i+1)%4],6,.006,GOLD)
		# 皮帶釦以琥珀切面呼應胸針，背面留較小的單星。
		if u==0.:
			var p: Vector3 = belt.call(0,.5)
			for i in 4:
				var a: Vector2 = corners[i]-Vector2(0,.5)
				var b: Vector2 = corners[(i+1)%4]-Vector2(0,.5)
				gold.tri(p+Vector3.BACK*.018,p+Vector3(a.x,.060*a.y,.007)*.60,
						p+Vector3(b.x,.060*b.y,.007)*.60,[LIGHT,Color("e56b1d"),BRASS,GOLD][i])
		else:
			_star_stitch(gold,belt,Vector2(u,.5),Vector2(.026,.42))
	gold.finish()
	sash.finish()


func _skirt(root: Node3D) -> void:
	var cloth := Geo.new(root)
	var gold := Geo.new(root,"metal")
	# 八個褶襉，中心以較寬的前片承接菱形金繡。內襯在金邊下方露出細窄一圈。
	var bell := func(u: float,v: float) -> Vector3:
		var a := u*TAU
		var drape := pow(1.-v,1.30)
		var crease := .019*cos(8.*a)-.007*cos(16.*a)
		var r := .149+(.252+crease)*drape
		var h := -.308+.033*cos(a)-.008*cos(8.*a)-.008*pow(absf(cos(a)),22.)
		return Vector3(r*sin(a),lerpf(h,.122,v),r*.808*cos(a))
	var lining := func(u: float,v: float) -> Vector3:
		var p: Vector3 = bell.call(u,v)
		var inner := lerpf(.96,.85,smoothstep(0.,.25,v))
		return Vector3(inner*p.x,p.y-.018*(1.-v),inner*p.z)
	cut._panel(cloth,lining,[0,.024,.10,.35,.61,.82,1.],[LINING,PLUM,WINE,LINING,LINING,LINING,LINING],96)
	cut._panel(cloth,bell,[0,.011,.034,.066,.071,.13,.35,.61,.82,1.],
			[DARK,BRASS,GOLD,LIGHT,INDIGO,VIOLET,VIOLET,VELVET,DARK,LINING],128)
	for h: float in [.012,.065]:
		cut._seam(gold,bell,Vector2(0,h),Vector2(1,h),128,.0034,GOLD if h>.02 else BRASS)
	for offset: float in [0.,.5]:
		var facing := func(u: float,v: float) -> Vector3:
			var a := offset+(u-.5)*.125
			var p: Vector3 = bell.call(a,.071+.915*v)
			return p+Vector3(sin(TAU*a),.52,cos(TAU*a))*.004
		cut._panel(cloth,facing,[0,.05,.17,.30,.48,.63,.82,1.],
				[INDIGO,VELVET,VELVET,VIOLET,VELVET,VELVET,DARK,LINING],24)
		_embroider(gold,facing,Vector2(.5,.211),Vector2(.353,.21))
		cut._seam(gold,facing,Vector2(.5,.40),Vector2(.5,.97),14,.0059,GOLD)
		for s: float in [-1.,1.]:
			var u := offset+s*.0625
			cut._seam(cloth,bell,Vector2(u,.068),Vector2(u,.97),12,.0045,DARK)
			# 兩側金邊靠褶線挑起，呼應像素稿的階梯形摺角。
			var fluke := func(a: float,v: float) -> Vector3:
				var base := Vector2(offset+s*(.084+.051*a),.043)
				var peak := Vector2(offset+s*.117,.168)
				var uv := base.lerp(peak,v)
				var p: Vector3 = bell.call(uv.x,uv.y)
				return p+.004*Vector3(sin(uv.x*TAU),.61,cos(uv.x*TAU))
			cut._panel(gold,fluke,[0.,.4,.7,.99],[GOLD,GOLD,BRASS,LIGHT],9)
	cloth.finish()
	gold.finish()


func _sleeve(upper: Node3D,lower: Node3D,s: int) -> void:
	var shoulder := Geo.new(upper)
	cut._profile(shoulder,[[-.362,.008,.009],[-.337,.053,.054],[-.301,.065,.066],
		[-.232,.061,.064],[-.158,.068,.071],[-.096,.078,.081],[-.038,.086,.087],
		[.009,.079,.082],[.045,.063,.064],[.059,.031,.030],[.068,.002,.002]],
		[DARK,DARK,VELVET,VIOLET,VELVET,DARK,VELVET,VIOLET,VIOLET,VELVET,DARK])
	shoulder.finish()
	var inner := Geo.new(lower)
	cut._profile(inner,[[-.282,.030,.034],[-.237,.044,.048],[-.136,.052,.054],
			[-.076,.061,.064],[.006,.062,.063],[.04,.033,.041]],[DARK,PLUM,LINING,DARK,VELVET,DARK])
	inner.finish()
	var wrist := Geo.new(lower,"skin")
	cut._profile(wrist,[[-.31,.022,.024],[-.28,.031,.032],[-.239,.035,.037],[-.194,.04,.042]],SKIN,16)
	wrist.finish()
	# 鐘形袖外側長，內側短。袖口包邊折入酒紅內襯，伸手時能看到縫線。
	var cuff := Node3D.new()
	lower.add_child(cuff)
	_cuffs.append(cuff)
	var cloth := Geo.new(cuff)
	var gold := Geo.new(cuff,"metal")
	var bell := func(u: float,v: float) -> Vector3:
		var a := TAU*u
		var drape := 1.-v
		var r := .063+(.098+.006*cos(6.*a))*pow(drape,1.46)
		var edge := -.219-.066*s*sin(a)+.014*cos(a)
		return Vector3(r*sin(a)+s*.047*drape,lerpf(edge,.021,v),r*cos(a))
	var inside := func(u: float,v: float) -> Vector3:
		var p: Vector3 = bell.call(u,v)
		return Vector3(.91*p.x,p.y+.003,.91*p.z)
	cut._panel(cloth,inside,[0,.09,.33,.84],[PLUM,WINE,PLUM,LINING],48)
	var facing := func(u: float,v: float) -> Vector3:
		var edge: Vector3 = inside.call(u,0.)
		return edge.lerp(bell.call(u,0.),v)
	cut._panel(cloth,facing,[0,1.],[PLUM,BRASS],48)
	cut._panel(cloth,bell,[0,.086,.11,.12,.26,.39,.41,.50,.72,.87,1.],
			[BRASS,GOLD,LIGHT,DARK,INDIGO,INDIGO,VIOLET,VIOLET,VELVET,VELVET,DARK],48)
	for h: float in [0.,.11,.185]:
		cut._seam(gold,bell,Vector2(0,h),Vector2(1,h),48,.0050 if h<.12 else .0027,GOLD)
	_embroider(gold,bell,Vector2(.25*s,.305),Vector2(.056,.16))
	cloth.finish()
	gold.finish()


func _hand(root: Node3D,grip: bool) -> void:
	var skin := Geo.new(root,"skin")
	if grip:
		_grip(skin)
	else:
		_open_hand(skin)
	skin.finish_with_outline(.38,Color("9d5651"))


func _open_hand(skin: Geo) -> void:
	var shade := Color("e7a593")
	var palm := Vector3(0,.009,0)
	skin.ellipsoid(palm,Vector3(.029,.053,.048),SKIN,20,12)
	for i in 4:
		var z := -.035+.023*i
		var length: float = [.059,.074,.083,.078][i]
		var knuckle := Vector3(palm.x,-.019,z)
		var arc := [knuckle,Vector3(0,-.038,z),Vector3(-.005,-length*.8,z*1.13),
				Vector3(-.013,-length,z*1.16),Vector3(-.017,-length-.004,z*1.14)]
		skin.tube(arc,[.015,.014,.013,.012,.010],[SKIN,SKIN,SKIN,SKIN,shade],10)
		skin.ellipsoid(arc[-1],Vector3.ONE*.0102,SKIN,10,6)
	var tip := Vector3(-.031,-.030,.048)
	var joint := Vector3(-.024,.004,.047)
	skin.tube([palm+Vector3(.006,.016,.023),joint,tip],[.022,.018,.014],SKIN,12)
	skin.ellipsoid(tip,Vector3.ONE*.014,SKIN,10,6)


# 杖軸沿 +Z，掌根在手部縮放後對準手腕 (0, .055, 0)。掌背從指節往袖口收窄。
func _grip(skin: Geo) -> void:
	var rows := []
	for p: Vector4 in [Vector4(-.033,-.028,0,0),Vector4(-.035,-.021,.011,.039),
			Vector4(-.037,-.010,.016,.046),Vector4(-.037,.006,.017,.047),
			Vector4(-.031,.021,.020,.045),Vector4(-.018,.035,.029,.042),
			Vector4(-.007,.049,.031,.035),Vector4(0,.061,.028,.031),
			Vector4(0,.069,.023,.025),Vector4(0,.077,0,0)]:
		var ring := []
		for i in 21:
			var a := TAU*i/20.
			ring.append(Vector3(p.x+p.z*sin(a),p.y,p.w*cos(a)))
		rows.append(ring)
	skin.grid(rows,SKIN)
	# 沿握柄彎曲，指尖依指長收向掌心。小指較短，食指往中指靠攏。
	var blush := Color("f2c1ac")
	for i in 4:
		var z: float = [-.032,-.011,.011,.034][i]
		var r: float = [.0105,.0116,.012,.0115][i]
		var end: float = [-.28,.13,.38,.24][i]
		var curl: float = [.002,.004,.005,.004][i]
		var arc := [Vector3(-.036,-.006,z*.84),Vector3(-.032,-.021,z),
				Vector3(-.019,-.029-curl,z+.002),Vector3(.001,-.032-curl,z+.004),
				Vector3(.019,-.026-curl,z+.003),Vector3(.029,-.018,z),
				Vector3(.033*cos(end),.033*sin(end),z*.91)]
		skin.tube(arc,[r,1.14*r,1.02*r,r,r,.96*r,.91*r],[SKIN,SKIN,SKIN,SKIN,SKIN,blush,blush],12)
		skin.ellipsoid(arc[-1],Vector3.ONE*.92*r,blush,12,8)
	# 拇指從虎口繞到食指外面，末節壓在中指側面。
	var thumb := [Vector3(-.009,.048,.014),Vector3(.011,.038,.028),
			Vector3(.030,.027,.034),Vector3(.042,.015,.032),Vector3(.050,.003,.024),
			Vector3(.052,-.007,.015),Vector3(.050,-.016,.009)]
	skin.tube(thumb,[.023,.020,.017,.016,.015,.014,.012],SKIN,14)
	skin.ellipsoid(thumb[-1],Vector3.ONE*.0122,SKIN,12,8)


func _stocking(thigh: Node3D,shin: Node3D,s: int) -> void:
	var knit := Geo.new(thigh)
	var silk := Color("493751")
	# 在袍內貼合腰線，避免收膝時髖側頂穿裙褶。
	cut._profile(knit,[[-.492,.002,.003],[-.477,.043,.046],[-.440,.064,.065,.004],
		[-.393,.066,.070,.003],[-.318,.073,.076,.003],[-.232,.082,.085,.005],
		[-.14,.089,.094,.002],[-.063,.075,.081,-.003],[.041,.052,.057,-.004],[.083,.015,.023]],
		[LINING,DARK,silk,silk,silk,DARK,LINING,LINING,LINING,LINING])
	knit.finish()
	var leg := Geo.new(shin)
	var trim := Geo.new(shin,"metal")
	cut._profile(leg,[[-.32,.055,.060],[-.24,.066,.069,-.006],[-.18,.073,.075,-.011],
			[-.123,.073,.076,-.012],[-.069,.067,.069,-.006],[-.03,.063,.069,.001],
			[.003,.061,.067,.002],[.034,.042,.048]], [LINING,DARK,silk,silk,DARK,silk,silk,DARK])
	# 短靴摺邊和交叉金繩固定在小腿，鞋身則跟著腳掌抬起。
	const HIDE := Color("73342f")
	const TAN := Color("ae5d37")
	const SHADE := Color("492431")
	cut._profile(leg,[[-.454,.036,.045],[-.431,.062,.068],[-.395,.073,.078,.005],
			[-.360,.066,.076,.004],[-.329,.071,.078,.003],[-.280,.074,.079],[-.254,.076,.079]],
			[SHADE,HIDE,TAN,HIDE,TAN,HIDE,SHADE])
	cut._profile(leg,[[-.284,.068,.074],[-.282,.085,.089],[-.276,.09,.091],
			[-.235,.086,.089],[-.23,.077,.08],[-.235,.063,.067]], [SHADE,SHADE,HIDE,TAN,HIDE,SHADE])
	for i in 3:
		var y := -.373+.036*i
		for side: float in [-1.,1.]:
			var eye := Vector3(.041*side,y,.067)
			trim.ellipsoid(eye,Vector3(.008,.008,.007),BRASS,10,6)
			if i<2:
				trim.tube([eye,Vector3(0,y+.018,.085+side*.003),
						Vector3(-eye.x,y+.036,.067)],.0053,GOLD,7)
	cut._star(trim,Vector3(.09*s,-.256,0),Vector3.BACK*.017,Vector3.UP*.021,GOLD)
	leg.finish()
	trim.finish()
