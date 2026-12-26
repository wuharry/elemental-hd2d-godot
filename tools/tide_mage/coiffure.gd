extends RefCounted
## 銀潮觀星師。頭部以頰、額、下頷的截面放樣，每束頭髮有截面、流向與尖端。
const Geo := preload("res://tools/tide_mage/mesh.gd")
const Features := preload("res://tools/tide_mage/features.gd")
const GOLD := Color("feb961")
const LIGHT := Color("fff2ae")
const DARK := Color("783e32")
const NAVY := Color("182240")
const BLUE := Color("314879")
const RED := Color("b4203a")
const TIDE := Color("28f2ed")
const INK := Color("142445")
var face: ShaderMaterial
var portrait: MeshInstance3D
var face_meshes := {}
var fringe: Node3D
var pony: Node3D
var pendants := []
var plume: Node3D
var cap_root: Node3D
var locks_root: Node3D
var cropped: Node3D
var long_sides: Node3D
var hair_material: ShaderMaterial
var expression := 0
var short_styles: Node3D
var dawn: Node3D
var sweep: Node3D
var fall: Node3D
var comb: Node3D
var trail: Node3D
var sides: Array[Node3D] = []


func _node(parent: Node3D,p: Vector3,title: String) -> Node3D:
	var joint := Node3D.new()
	joint.name = title
	parent.add_child(joint)
	joint.position = p
	return joint


func _curve(points: Array, u: float) -> Vector3:
	var a := float(points.size()-1)*clampf(u,0,1)
	var i := mini(floori(a),points.size()-2)
	return (points[i] as Vector3).cubic_interpolate(points[i+1],points[maxi(0,i-1)],points[mini(i+2,points.size()-1)],a-i)


# 帶狀髮束的前面寬緩，背面收成銳邊。依前一截面的法線定出下一截的扭轉。
# 髮絲高光直接沿著束面畫，避開窄圓管在遠景閃爍的問題。
func _lock(g: RefCounted, path: Array, widths: Array, normal: Vector3, base := Color("e6f4ff"), end := Color("9ec5ef"), thickness := 0.50, rays := true) -> void:
	var rings := []
	var paint := []
	var fg := Vector3.ZERO
	var steps := 6*(path.size()-1)
	var count := 16
	var phase: float = path[1].x*21. + path[1].z*13.
	for k in steps+1:
		var t := float(k)/steps
		var pos := _curve(path,t)
		var dir := (_curve(path,t+.003)-_curve(path,t-.003)).normalized()
		var norm := normal.slide(dir).normalized()
		if k>0:
			var prior := fg.slide(dir).normalized()
			norm = (prior*.88 + norm*.12).normalized()
		if norm.is_zero_approx(): norm=Vector3.UP.slide(dir).normalized()
		fg=norm
		var left := dir.cross(norm).normalized()
		var s := t*(widths.size()-1)
		var index := mini(floori(s),widths.size()-2)
		var radius: float = cubic_interpolate(widths[index],widths[index+1],
			widths[maxi(index-1,0)],widths[mini(index+2,widths.size()-1)],s-index)
		radius=maxf(radius,.0001)
		var border := []
		var shades := []
		var tone := base.lerp(end,smoothstep(.28,.99,t))
		var ink := tone.lerp(Color("4c537b"),.56)
		var glint := .37+.055*sin(phase)
		for i in count+1:
			var a := TAU*i/count
			var u := sin(a)
			var y := cos(a)
			var ridge := y*(.26+.74*absf(y))*(.90+.16*u)
			var tint := ink.lerp(tone,.10+.90*smoothstep(-.22,.79,y))
			if y>.08 and rays:
				# 髮流的內側偏冷，轉折附近分成兩三段反光。
				var shade := smoothstep(-.82,-.38,u)*(1.-smoothstep(-.37,.30,u))
				var band := 1.-smoothstep(.015,.057,absf(t-glint-.041*u+.018*cos(a*5.+phase)))
				var flare := .62+.37*cos(a*7.+phase)
				var strand := smoothstep(.14,.42,t)*(1.-smoothstep(.64,.84,t))
				tint=tint.lerp(ink,.26*shade*strand)
				tint=tint.lerp(Color("fffae1"),flare*band*y)
				tint=tint.lerp(Color("fffbe8"),.36*strand*(1.-smoothstep(.0,.28,absf(u-.38))))
			border.append(pos+radius*(u*left+ridge*thickness*norm))
			shades.append(tint)
		rings.append(border)
		paint.append(shades)
	g.grid(rings,paint)


func set_face_shape(index: int) -> void:
	# 只換網格，讓眨眼、施法、表情、髮色和視線繼續使用原來的材質。
	portrait.mesh = face_meshes[index]
	Features.apply_shape(face,index)


# 本人短髮、馬尾、瀏海共用染劑。髮扣、帽徽和其他角色維持自己的色彩。
func _finish_hair(part:Geo) -> void:
	var piece:=part.finish()
	if hair_material==null:
		hair_material=piece.material_override.duplicate() as ShaderMaterial
	piece.material_override=hair_material


func build(head: Node3D, shape_id := 0) -> void:
	face = Features.attach(head,0,shape_id)
	portrait = head.get_node("Portrait")
	face_meshes[shape_id] = portrait.mesh
	# 在進場時備好另外兩張臉，第一次按 9 也不必停下來生成頂點。
	for index in Features.MOUTH.size():
		if index!=shape_id: face_meshes[index] = Features.sculpt(index)
	locks_root=_node(head,Vector3.ZERO,"Hair")
	short_styles=_node(locks_root,Vector3.ZERO,"ShortStyles")
	var hair:=Geo.new(short_styles,"hair")
	hair.loft([Vector4(.046,.016,.015,-.110),Vector4(.086,.174,.134,-.112),Vector4(.196,.234,.186,-.094),
		Vector4(.33,.252,.222,-.066),Vector4(.426,.246,.244,-.034),Vector4(.525,.192,.198,-.023),
		Vector4(.57,.074,.104,-.021),Vector4(.58,.01,.01,-.01)],
		[Color("364378"),Color("405482"),Color("5874af"),Color("91addc"),Color("d1e7ff"),Color("e8f9ff"),Color("efffff"),Color("f1f9ff")],48)
	# 收束至後腦，髮梢俐落貼頸，鬢角保留可見耳墜的負空間。
	for i in range(-7,8):
		var a:=i*.245
		var axis:=Vector3(sin(a),0,-cos(a))
		var wave:=sin(i*4.67)
		_lock(hair,[axis*.194+Vector3(0,.495,-.030),axis*.252+Vector3(0,.385,-.016),
			axis*.244+Vector3(0,.227,-.013),axis*.214+Vector3(0,.128+.022*wave,-.036),
			axis*(.182+.038*wave)+Vector3(.010,.016+.036*wave,-.048)],
			[.060,.072,.064,.044,.0008],axis+Vector3.UP*.23,Color("cde7ff"),Color("4462b2"),.36,i%2==0)
	_finish_hair(hair)
	_crown(short_styles)
	_bangs(short_styles)
	_tied_hair(short_styles)
	_bob(locks_root)
	_dawn(locks_root)
	cap_root=_node(head,Vector3.ZERO,"OfficerCap")
	_cap(cap_root)
	_earrings(head)
	set_style(2,0,false)


# 海霧長髮。額前保留鬆開的分線，背部髮旋由同一個偏心頂點向外展開。
const MILK := Color("f7f3e5")
const MIST := Color("e1e5f1")
const BLUEGRAY := Color("9baac8")
const FROST := Color("abd6dd")
const SHADOW := Color("72829d")
const LAGOON := Color("2b889e")
const AMBER := Color("d19849")


func _dawn(head: Node3D) -> void:
	dawn = _node(head, Vector3.ZERO, "SeaMist")
	var core := Geo.new(dawn,"hair")
	core.loft([
		Vector4(.021,.028,.066,-.129),Vector4(.084,.198,.146,-.128),
		Vector4(.166,.248,.180,-.116),Vector4(.286,.254,.230,-.075),
		Vector4(.378,.260,.256,-.033),Vector4(.452,.236,.241,-.018),
		Vector4(.518,.184,.196,-.020),Vector4(.570,.114,.128,-.019),
		Vector4(.59,.001,.002,-.018)], [SHADOW,SHADOW,BLUEGRAY,BLUEGRAY,MIST,MIST,MILK,MILK,MILK],48)
	var whorl := Vector3(-.052,.580,-.022)
	for i in range(-8,9):
		var a := i*TAU/17.
		var axis := Vector3(sin(a),0.,cos(a))
		var side := Vector3(axis.z,0,-axis.x)
		var rear := .5-.5*axis.z
		var breeze := sin(i*5.2483)
		var shift := side*(.034+.034*rear)
		var tip := axis*(.224+.042*rear)+Vector3(0,.373-.346*rear+.036*breeze,-.048)+shift
		# 後側髮束貼著後腦的圓弧繼續往下，蓋過外層長髮的接縫。
		var turn := smoothstep(.45,.79,rear)
		var nape := axis*.256+Vector3(.004,.382-.163*rear,-.018)-shift*.19
		nape=nape.lerp(axis*.278+Vector3(.0,.211+.054*breeze,-.074)-shift*.36,turn)
		tip=tip.lerp(axis*.306+Vector3(.0,.030+.058*breeze,-.136)+shift*.39,turn)
		_lock(core,[whorl,axis*.092+Vector3(-.022,.571,-.017)-side*.038,
			axis*.180+Vector3(-.011,.524,-.015)-shift,
			axis*.240+Vector3(0.,.453-.034*rear,-.008)-shift*.80,
			nape,tip],
			[.003,.038,.066,.070,.060,.0003],Vector3.UP+axis*.32,
			MILK.lerp(MIST,.49+.45*breeze),MIST.lerp(BLUEGRAY,.15+.70*rear),.31,i%3!=1)
	# 髮旋上兩撮逆生的短束。
	_lock(core,[whorl,Vector3(-.018,.606,.026),Vector3(.035,.600,.065),Vector3(.092,.561,.115)],
			[.006,.011,.009,.0002],Vector3.UP,MILK,MIST,.34)
	_lock(core,[whorl,Vector3(-.119,.625,.033),Vector3(-.192,.610,.104),
			Vector3(-.231,.560,.114),Vector3(-.256,.547,.139)],
			[.007,.015,.011,.006,.0001],Vector3.UP,MILK,MIST,.35)
	_finish_hair(core)
	_mist_fringe()
	_mist_back()
	_mist_comb()


func _mist_fringe() -> void:
	sweep = _node(dawn, Vector3.ZERO,"Fringe")
	var g := Geo.new(sweep,"hair")
	# 瀏海薄貼額面，減少厚重管狀突起，兩側包臉鬢髮柔順襯托鵝蛋瓜子臉。
	_lock(g,[Vector3(-.102,.527,.072),Vector3(-.048,.510,.207),Vector3(.019,.440,.262),
		Vector3(.084,.372,.272),Vector3(.140,.318,.244),Vector3(.176,.264,.212)],
		[.032,.072,.068,.050,.026,.0001],Vector3(.14,.51,1.),MIST,Color("b0bfd7"),.22)
	_lock(g,[Vector3(-.078,.522,.117),Vector3(-.016,.494,.244),Vector3(.019,.426,.280),
		Vector3(.058,.368,.292),Vector3(.106,.306,.262),Vector3(.126,.256,.246)],
		[.018,.052,.052,.033,.016,.0001],Vector3(.16,.39,1.),MILK,MIST,.20)
	_lock(g,[Vector3(-.044,.549,.152),Vector3(.048,.504,.226),Vector3(.136,.404,.232),
		Vector3(.178,.328,.202),Vector3(.210,.264,.160)],
		[.018,.054,.049,.032,.0001],Vector3(.4,.48,1.),MILK,MIST,.19)
	_lock(g,[Vector3(-.062,.536,.142),Vector3(-.064,.446,.258),Vector3(-.030,.368,.282),
		Vector3(-.002,.314,.282),Vector3(.014,.276,.266),Vector3(.006,.240,.250)],
		[.027,.062,.047,.030,.015,.0001],Vector3(.01,.17,1.),MILK,Color("c4cadb"),.21)
	_lock(g,[Vector3(-.082,.512,.166),Vector3(-.064,.456,.260),Vector3(-.040,.404,.290),Vector3(-.014,.322,.286),
		Vector3(-.034,.252,.268)],[.015,.023,.023,.010,.0002],Vector3.BACK,MILK,MIST,.18)
	_lock(g,[Vector3(-.080,.514,.132),Vector3(-.110,.442,.238),Vector3(-.134,.362,.248),
		Vector3(-.178,.290,.216),Vector3(-.198,.238,.164)],[.033,.068,.047,.026,.0002],
		Vector3(-.5,.22,1.),MIST,BLUEGRAY,.22)
	_lock(g,[Vector3(-.078,.525,.155),Vector3(-.094,.444,.258),Vector3(-.118,.372,.276),
		Vector3(-.156,.320,.254),Vector3(-.186,.264,.216)],
		[.019,.037,.032,.016,.0001],Vector3(-.25,.31,1.),MILK,MIST,.20)
	_lock(g,[Vector3(-.070,.484,.211),Vector3(-.102,.412,.258),Vector3(-.092,.334,.274),
		Vector3(-.086,.294,.266),Vector3(-.098,.254,.256)],
		[.007,.015,.013,.008,.0001],Vector3(-.33,0.,1.),MILK,MIST,.18)
	_lock(g,[Vector3(-.048,.519,.239),Vector3(.010,.462,.280),Vector3(.056,.354,.292),
		Vector3(.080,.298,.272),Vector3(.098,.256,.254)],[.010,.014,.010,.005,.0002],Vector3.BACK,MILK,MIST,.19)
	_lock(g,[Vector3(-.106,.483,.214),Vector3(-.138,.406,.260),Vector3(-.158,.334,.252),
		Vector3(-.184,.292,.230),Vector3(-.206,.266,.198)],[.004,.014,.009,.005,.0003],Vector3.BACK,MILK,MIST,.18)
	for s:float in [-1.,1.]:
		var outward := Vector3(.55*s,.045,1.)
		_lock(g,[Vector3(.140*s,.484,.160),Vector3(.206*s,.399,.168),
			Vector3(.218*s,.263,.132),Vector3(.202*s,.142,.132),
			Vector3(.186*s,.082,.152),Vector3(.162*s,.030,.174)],
			[.058,.068,.048,.035,.018,.0002],outward,MILK,BLUEGRAY,.24)
		_lock(g,[Vector3(.112*s,.479,.182),Vector3(.176*s,.394,.222),
			Vector3(.200*s,.284,.174),Vector3(.178*s,.174,.160),Vector3(.150*s,.096,.190)],
			[.028,.045,.032,.020,.0002],outward,MILK,MIST,.28)
		_lock(g,[Vector3(.128*s,.465,.171),Vector3(.174*s,.379,.228),
			Vector3(.194*s,.264,.188),Vector3(.176*s,.178,.182),
			Vector3(.150*s,.128,.194)],
			[.016,.013,.009,.006,.0001],outward,MILK,BLUEGRAY,.24)
		_lock(g,[Vector3(.190*s,.441,.118),Vector3(.252*s,.342,.108),
			Vector3(.260*s,.236,.070),Vector3(.234*s,.122,.042),
			Vector3(.242*s,.060,.014),Vector3(.288*s,.018,-.038)],
			[.024,.060,.060,.036,.015,.0001],outward,MIST,BLUEGRAY,.32)
		_lock(g,[Vector3(.168*s,.47,.119),Vector3(.236*s,.401,.144),
			Vector3(.270*s,.329,.124),Vector3(.268*s,.212,.086),Vector3(.278*s,.164,.048)],
			[.008,.019,.015,.010,.0001],outward,MILK,MIST,.28)
	_finish_hair(g)


func _mist_back() -> void:
	var pivot := Vector3(0.,.281,-.07)
	fall=_node(dawn,pivot,"Mist")
	var back := Geo.new(fall,"hair")
	for i in range(-7,8):
		var a := i*.24
		var axis := Vector3(sin(a),0.,-cos(a))
		var across := Vector3(cos(a),0.,sin(a))
		var phase := sin(i*3.94)
		var d := cos(i*1.744)
		var long := .46+.13*d+.11*cos(a)+.04*phase
		var wind := Vector3(.095+.025*phase,0.,-.101-.069*d)
		var long_axis := axis*(.277+.051*d)+wind
		_lock(back,[axis*.207+Vector3(0,.141,.006),axis*.259+Vector3(0,-.035,.019),
			axis*.262+Vector3(0,-.158,-.024)+across*.029,
			axis*.276+Vector3(.019,-.256,-.067)-across*.034,
			long_axis+Vector3(-.06,-.281-.25*long,.015)+across*.041,
			long_axis+Vector3(.059,-.35-.40*long,-.112)+across*(.03+.061*d),
			long_axis+Vector3(.149+.048*d,-.29-.71*long,-.155)+across*(.08+.056*phase)],
			[.009,.077,.085,.087,.056+.015*d,.027+.012*phase,.0001],
			axis+Vector3.UP*.13,MIST.lerp(BLUEGRAY,.39-.36*d),FROST.lerp(SHADOW,.45+.26*d),.45,i%3!=0)
		# 後腦較短的一層沿髮旋往外飛散，讓較長的髮尾有留白。
		_lock(back,[axis*.19+Vector3(.0,.184,.019),axis*.229+Vector3(.0,.069,.022),
			axis*.294+Vector3(0,-.068-.031*phase,-.018),axis*.310+Vector3(.004,-.168-.051*d,-.036)+across*.043,
			axis*(.35+.016*phase)+Vector3(.013,-.259-.07*d,-.074)+across*.042,
			axis*(.396+.016*phase)+Vector3(.047,-.304-.096*d,-.128)+across*.024],
			[.013,.069,.076,.052,.025+.006*d,.0002],axis+Vector3.UP*.16,MIST.lerp(BLUEGRAY,.59),MIST.lerp(BLUEGRAY,.76+.20*phase),.36,i%2!=0)
		if i%3==1 or i%3==-1:
			_lock(back,[axis*.309+Vector3(.0,-.085,-.02),axis*.314+Vector3(0,-.168,-.046),
				axis*.332+Vector3(.004,-.235-.031*phase,-.089),axis*.352+Vector3(.047,-.286-.08*d,-.159),
				axis*.374+Vector3(.102,-.333-.106*d,-.216)],
				[.009,.027,.024,.011,.0001],axis+Vector3.UP*.16,MIST,FROST,.45)
	_finish_hair(back)
	for s: float in [-1.,1.]:
		var at := Vector3(s*.226,.188,.122)
		var lock := _node(dawn,at,"Drift")
		sides.append(lock)
		var g := Geo.new(lock,"hair")
		var axis := Vector3(.6*s,0.,1.)
		var shift := s*.038
		_lock(g,[Vector3(.004*s,.124,-.059),Vector3(-.005*s,.017,-.039),
			Vector3(-.034*s,-.111,.005),Vector3(-.012*s,-.238,.091),Vector3(.032*s,-.35,.132),
			Vector3(.005*s,-.465-shift,.155),Vector3(-.031*s,-.591-shift,.143),
			Vector3(.046*s,-.655-shift,.12)],
			[.013,.069,.057,.044,.033,.028,.013,.0002],axis,MIST,FROST,.51)
		_lock(g,[Vector3(.010*s,.067,-.039),Vector3(-.013*s,-.065,.01),
			Vector3(.008*s,-.203,.079),Vector3(.074*s,-.325,.108),
			Vector3(.062*s,-.419-shift,.126),Vector3(-.058*s,-.512-shift,.174)],
			[.034,.041,.032,.024,.011,.0003],axis,MILK,BLUEGRAY,.36)
		_lock(g,[Vector3(-.021*s,-.093,.019),Vector3(-.075*s,-.202,.093),
			Vector3(-.031*s,-.308,.173),Vector3(.03*s,-.409-shift,.189),
			Vector3(.023*s,-.599-shift,.17)],
			[.006,.012,.011,.009,.0001],axis,MILK,FROST,.26,false)
		_finish_hair(g)


func _mist_comb() -> void:
	# 星砂羽梳的嵌片從一個銷釘向耳後散開。外緣的金絲與中心藍晶有各自的材質。
	comb = _node(dawn,Vector3(.256,.359,.188),"Sextant")
	comb.rotation.y = .68
	var gilt := Geo.new(comb,"metal")
	var shell := Geo.new(comb,"cloth")
	var gem := Geo.new(comb,"jewel")
	for i in 5:
		var a := 1.12-.50*i
		var run := Vector3(cos(a),sin(a),.126-.043*i)
		var width := Vector3(-sin(a),cos(a),.02)
		var reach:float=[.136,.204,.174,.139,.097][i]
		var flare:float=[.031,.044,.031,.033,.024][i]
		var peak := []
		var edge := []
		var rows := []
		var tint := []
		for k in 13:
			var t := k/12.
			var u := sin(PI*t)
			var w := u*flare
			var at := run*(t*reach)+width*(.036*t*t)+Vector3.BACK*(.033*u+.001*t*t-.007)
			var p := at+Vector3.BACK*w*.45
			rows.append([at-width*w,at-width*.72*w,p,at+width*.67*w,at+width*w])
			var c := LAGOON.lerp(Color("a2ebeb"),t)
			var light := Color("77d2de").lerp(MILK,t)
			if i%2==0:
				c=BLUEGRAY.lerp(MIST,t)
				light=MIST.lerp(MILK,t)
			tint.append([AMBER,c,light,c,MILK])
			peak.append(p)
			edge.append(at+width*w)
		shell.grid(rows,tint)
		gilt.tube(edge,.0025,GOLD,5)
		if i%2:
			gilt.tube(peak,.0029,LIGHT,5)
	for i in 3:
		var at := Vector3(-.011-.048*i,-.028-.009*i,.026-.006*i)
		gilt.tube([at,at+Vector3(-.042,.041,-.006)],[.004,.003],GOLD)
		gilt.ellipsoid(at,Vector3.ONE*.007,LIGHT,8,6)
	var center := Vector3(0,0,.014)
	gilt.ellipsoid(center,Vector3(.047,.05,.018),AMBER,16,8)
	var outer := []
	for k in 33:
		var a := k*TAU/32.
		outer.append(center+Vector3(.062*sin(a),.060*cos(a),.003))
	gilt.tube(outer,.003,GOLD,6)
	_star(gilt,center+Vector3.BACK*.011,.073)
	for i in 8:
		var a := PI*i/4.
		var b := PI*(i+1)/4.
		var p := Vector3(0.,0.,.056)
		gem.tri(p+Vector3.BACK*.021,p+Vector3(.024*sin(a),.032*cos(a),0.),
			p+Vector3(.024*sin(b),.032*cos(b),0.),[TIDE,LAGOON,Color("b4fff5"),LAGOON][i%4])
	gilt.finish()
	shell.finish()
	gem.finish()
	trail = _node(comb, Vector3(.098,-.017,.005),"Silk")
	var ribbon := Geo.new(trail,"cloth")
	var braid := Geo.new(trail,"metal")
	for i in 2:
		var edge := []
		var rows := []
		var tint := []
		for k in 19:
			var t := k/18.
			# 休息時絲帶落在肩膀外側，跑動後整段向後揚起。
			var bend := .074*sin(t*5.8)+.031*sin(t*(8.7+1.2*i))
			var p := Vector3(bend+(.567+.070*i)*t,-(.726-.111*i)*t+.018*sin(7.6*t),
				(-.213-.086*i)*t*t+.049*sin(6.*t))
			var axis := Vector3(.39,.71-.78*sin(t*3.),.62-.4*sin(t*3.))*(.017+.020*sin(t*PI))
			if k==18: axis=axis*.06
			edge.append(p-axis)
			rows.append([p-axis,p,p+axis])
			var color := LAGOON.lerp(FROST,t) if i==0 else MIST.lerp(MILK,t)
			tint.append([color,color.lightened(.23),color])
		ribbon.grid(rows,tint)
		braid.tube(edge,.0026,GOLD,5)
		_star(braid,edge[-1],.025)
	ribbon.finish()
	braid.finish()


func _bangs(head: Node3D) -> void:
	fringe=_node(head,Vector3.ZERO,"Bangs")
	long_sides=_node(fringe,Vector3.ZERO,"LongSides")
	var strands:=Geo.new(long_sides,"hair")
	var bang:=Geo.new(fringe,"hair")
	for s:float in [-1.,1.]:
		var side:=Vector3(.63*s,0,1.)
		# 夜蘭／坎蒂絲式俐落內收側鬢，從耳上順著下顎折角貼向尖下巴兩側。
		_lock(bang,[Vector3(.148*s,.455,.140),Vector3(.212*s,.335,.130),Vector3(.202*s,.197,.134),
			Vector3(.176*s,.082,.138),Vector3(.136*s,.012,.152)],
			[.058,.060,.048,.030,.0003],side,Color("aed0fa"),Color("4761b0"),.34)
		_lock(strands,[Vector3(.120*s,.49,.174),Vector3(.206*s,.36,.176),Vector3(.196*s,.221,.172),
			Vector3(.174*s,.096,.168),Vector3(.180*s,-.058,.208),Vector3(.168*s,-.147-.052*s,.256)],
			[.044,.056,.036,.038,.025,.0002],side,Color("e7f6ff"),Color("4b9ed9"),.42)
		_lock(strands,[Vector3(.202*s,.331,.168),Vector3(.212*s,.209,.160),Vector3(.194*s,.075,.176),
			Vector3(.192*s,-.025,.206),Vector3(.208*s,-.105,.210)],
			[.016,.018,.014,.010,.0002],side,Color("e1eeff"),Color("7dbdf9"),.33)
		_lock(bang,[Vector3(.120*s,.469,.175),Vector3(.182*s,.374,.214),
			Vector3(.184*s,.266,.202),Vector3(.148*s,.152,.212)],
			[.040,.036,.022,.0004],side,Color("e6f4ff"),Color("9ec5ef"),.34)
	# 額前分線偏側，髮梢薄貼額面輕掠眉緣。
	_lock(bang,[Vector3(-.072,.49,.146),Vector3(-.124,.410,.232),Vector3(-.134,.332,.246),
		Vector3(-.172,.278,.220),Vector3(-.196,.242,.202)],
		[.050,.072,.048,.027,.0001],Vector3(-.4,.25,1),Color("bbd4ef"),Color("8caee1"),.22)
	_lock(bang,[Vector3(-.088,.488,.178),Vector3(-.030,.430,.256),Vector3(.086,.370,.256),
		Vector3(.154,.336,.228),Vector3(.194,.270,.190)],
		[.042,.070,.045,.028,.0003],Vector3(0,.04,1),Color("c7e3f9"),Color("8fa6df"),.21)
	_lock(bang,[Vector3(-.078,.481,.194),Vector3(-.018,.414,.260),Vector3(.044,.372,.274),
		Vector3(.112,.326,.260),Vector3(.166,.276,.224)],
		[.048,.054,.042,.024,.0002],Vector3(0,.18,1),Color("edf7ff"),Color("b7cdf7"),.20)
	_lock(bang,[Vector3(-.098,.462,.176),Vector3(-.060,.406,.254),Vector3(-.024,.342,.276),
		Vector3(-.002,.294,.278),Vector3(.012,.248,.264)],
		[.043,.058,.041,.021,.0002],Vector3(-.09,.25,1),Color("def2ff"),Color("92b8ee"),.22)
	_lock(bang,[Vector3(-.088,.451,.211),Vector3(-.078,.396,.258),Vector3(-.058,.338,.274),
		Vector3(-.028,.264,.260)],
		[.039,.041,.021,.0002],Vector3(-.08,.28,1),Color("d1eeff"),Color("718dce"),.21)
	_lock(bang,[Vector3(-.074,.455,.242),Vector3(-.128,.382,.268),Vector3(-.146,.290,.246),
		Vector3(-.174,.238,.218)],
		[.029,.031,.017,.0002],Vector3(-.32,.16,1),Color("e6f4ff"),Color("9ec5ef"),.19)
	_finish_hair(bang)
	_finish_hair(strands)


func _tied_hair(head: Node3D) -> void:
	pony=_node(head,Vector3(.144,.34,-.246),"HighTide")
	var cuff:=Geo.new(pony,"metal")
	cuff.tube([Vector3.ZERO,Vector3(.039,.001,-.05),Vector3(.073,.013,-.087),Vector3(.101,.024,-.109),Vector3(.112,.028,-.126)],
		[.074,.093,.088,.099,.086],[DARK,GOLD,NAVY,GOLD,LIGHT],18)
	cuff.finish()
	var hair:=Geo.new(pony,"hair")
	for i in 8:
		var a:=TAU*i/8
		var x:=sin(a)
		var z:=cos(a)
		var n:=sin(7.93*i)
		var length:=.95+.139*n
		_lock(hair,[Vector3(.043,0,-.059),Vector3(.151+.036*x,.035+.046*z,-.177+.012*z),
			Vector3(.263+.092*x,-.027+.074*z,-.26+.046*z),Vector3(.312+.13*x,-.244,-.32+.128*z),
			Vector3(.334+.102*x,-.498,-.323+.137*z),Vector3(.416+.119*x,-.685+.072*n,-.415+.101*z),
			Vector3(.505+.119*x,-.824+.113*n,-.551+.062*z),Vector3(.522+.147*x+.062*n,-length,-.727-.087*n+.037*z)],
			[.038,.067,.091,.094,.078,.063,.042,.0002],Vector3(x,.35,z),
			Color("dfedff"),Color("26bdcd") if i%3!=0 else Color("3259b7"),.72)
	for i:float in [-1.,1.]:
		_lock(hair,[Vector3(.113,.002,-.12),Vector3(.267+.108*i,.042,-.21),Vector3(.333+.196*i,-.236,-.219),
			Vector3(.34+.183*i,-.488,-.198),Vector3(.44+.168*i,-.701,-.284),Vector3(.568+.22*i,-.842,-.463)],
			[.017,.038,.044,.024,.017,.0003],Vector3(.3*i,.1,1),Color("e9faff"),Color("69f7ee"),.41)
	_finish_hair(hair)


func set_style(hair_id:int, face_id:int, hat_on:bool) -> void:
	for pendant: Node3D in pendants:
		pendant.position.z = .029 if hair_id==0 else .096
	locks_root.visible=hair_id>=0
	short_styles.visible=hair_id==1
	dawn.visible=hair_id==2
	comb.visible=not hat_on
	cropped.visible=hair_id==0
	pony.visible=hair_id==1
	long_sides.visible=hair_id==1
	cap_root.visible=hat_on
	expression=clampi(face_id,0,2)
	face.set_shader_parameter("expression",expression)


func set_color(id:int) -> void:
	var tone := clampi(id,0,2)
	hair_material.set_shader_parameter("hair_tone",tone)
	face.set_shader_parameter("hair_tone",tone)
	if hair_material.next_pass is ShaderMaterial:
		var inks := [Color("514b70"),Color("4b2421"),Color("12112a")]
		hair_material.next_pass.set_shader_parameter("ink",inks[tone])


func _crown(root: Node3D) -> void:
	# 無帽時整片髮頂都能看見，包括偏心的髮旋和後側的分線。
	var crown:=Geo.new(root,"hair")
	for i in range(-8,9):
		var a:=TAU*i/17.
		var axis:=Vector3(sin(a),0,cos(a))
		var tangent:=Vector3(axis.z,0,-axis.x)
		var drop:=.040*sin(i*4.763)-.096*(1.-axis.z)
		_lock(crown,[Vector3(-.068,.542,-.017),axis*.106+Vector3(-.044,.566,.006),
			axis*.204+Vector3(-.009,.496,.008)-tangent*.038,
			axis*.234+Vector3(0,.421+drop*.3,.0)-tangent*.042,
			axis*.235+Vector3(0,.343+drop,-.008)+tangent*.048],
			[.019,.042,.066,.065,.0001],axis*.26+Vector3.UP,Color("e7f6ff"),Color("8eb3ef"),.36,i%2==0)
	_finish_hair(crown)


# 羽切短髮自成一組，髮梢沿頰線收回，不疊戴馬尾的底髮與鬢角。
func _bob(root: Node3D) -> void:
	cropped = _node(root,Vector3.ZERO,"BreezeCut")
	var cut := Geo.new(cropped,"hair")
	var rings := []
	var shades := []
	# 由髮尾至髮旋，額頭留出兩側不同高度的分線與眉眼空間。
	for row in 33:
		var t := sin(row*PI/64.)
		var ring := []
		var color := []
		for k in 97:
			var a := TAU*k/96.-PI
			var front := 1.-smoothstep(.55,1.36,absf(a))
			var hem := .041+.011*cos(4.*a)+.005*sin(11.*a)
			hem = lerpf(hem,.352+.030*sin(4.*a),front)
			var y := lerpf(hem,.584,t)
			var dome := clampf((y-.347)/.237,0.,1.)
			var turn := 1.-smoothstep(.025,.26,y)
			var flow := a+.075*sin(7.*y-2.*a)
			var r := sqrt(1.-dome*dome)*(1.-.18*turn+.009*cos(12.*flow))
			var x := .250*r*sin(a)+.026*dome*dome
			var z := .268*r*cos(a)-.013-.022*turn
			ring.append(Vector3(x,y,z))
			var value := .68*smoothstep(.05,.43,y)+.08*sin(11.*flow)+.07*cos(23.*flow)
			color.append(SHADOW.lerp(MIST,clampf(value,0.,1.)))
		rings.append(ring)
		shades.append(color)
	cut.grid(rings,shades)
	# 後側連成圓弧，加寬壓薄消除內部描邊與破洞。
	for i in range(-6,7):
		var a := .252*i
		var axis := Vector3(sin(a),0,-cos(a))
		var tangent := Vector3(cos(a),0,sin(a))
		var k := sin(i*3.72+.43)
		_lock(cut,[Vector3(.026,.572,-.015)+axis*.063,
			axis*.213+Vector3(.015,.496,-.018)+tangent*.02,
			axis*.258+Vector3(0,.361,-.016)+tangent*.026,
			axis*.255+Vector3(0,.232,-.022),axis*.233+Vector3(0,.108,-.030)-tangent*.014,
			axis*.185+Vector3(0,.027+.008*k,-.034)-tangent*.039],
			[.018,.056,.074,.069,.058,.0002],axis+Vector3.UP*.22,MIST,BLUEGRAY,.20,i%3!=1)
	# 耳前髮束順著顴骨往後梳，正側面留出眼尾與下顎。
	for s:float in [-1.,1.]:
		var n := Vector3(.64*s,0,1.)
		var drop := .009*s
		_lock(cut,[Vector3(.072*s,.542,.062),Vector3(.174*s,.456,.133),
			Vector3(.219*s,.336,.141),Vector3(.219*s,.210,.094),
			Vector3(.196*s,.125,.079),Vector3(.176*s,.092,.096),Vector3(.136*s,.067+drop,.117)],
			[.010,.058,.070,.058,.042,.024,.0001],n,MIST,BLUEGRAY,.22)
		_lock(cut,[Vector3(.061*s,.523,.104),Vector3(.158*s,.448,.199),
			Vector3(.189*s,.332,.195),Vector3(.198*s,.225,.135),
			Vector3(.183*s,.172,.128),Vector3(.161*s,.130,.150),Vector3(.112*s,.100+drop,.164)],
			[.015,.046,.052,.044,.034,.019,.0002],n,MIST,Color("b3bcdc"),.20)
		_lock(cut,[Vector3(.166*s,.362,.214),Vector3(.182*s,.275,.181),
			Vector3(.181*s,.197,.156),Vector3(.162*s,.157,.169),Vector3(.140*s,.127,.177)],
			[.008,.014,.010,.006,.0001],n,MILK,BLUEGRAY,.19)
		_lock(cut,[Vector3(.204*s,.311,.188),Vector3(.206*s,.198,.124),
			Vector3(.192*s,.139,.106),Vector3(.172*s,.105,.124),Vector3(.144*s,.077+drop,.130)],
			[.016,.029,.020,.010,.0001],n,MIST,BLUEGRAY,.21)
		_lock(cut,[Vector3(.191*s,.481,.103),Vector3(.239*s,.378,.102),
			Vector3(.245*s,.269,.080),Vector3(.235*s,.174,.057),Vector3(.211*s,.108,.014)],
			[.009,.036,.042,.028,.0002],Vector3(s,0,.42),MIST,SHADOW,.22)
	_bob_fringe(cut)
	_finish_hair(cut)
	_hair_pin()


func _hair_pin() -> void:
	# 雙星髮針靠近右側分線，下壓至軍帽下緣以內。
	var clasp := _node(cropped,Vector3(.187,.315,.224),"TwinLights")
	clasp.rotation = Vector3(-.04,.67,.31)
	var pin := Geo.new(clasp,"metal")
	pin.tube([Vector3(-.038,.018,-.005),Vector3(.024,-.024,.002)],.0033,LIGHT,7)
	pin.tube([Vector3(-.030,-.023,-.005),Vector3(.039,.010,.0)],.0024,GOLD,7)
	_star(pin,Vector3(.013,-.008,.004),.0185)
	_star(pin,Vector3(-.021,.009,.002),.0095)
	pin.finish()


func _bob_fringe(cut: Geo) -> void:
	var forward := Vector3(0,.24,1.)
	# 額前偏分，主束向外收尖，另留一小縷在兩眉之間。
	_lock(cut,[Vector3(-.110,.357,.203),Vector3(-.143,.291,.210),
		Vector3(-.155,.237,.204),Vector3(-.170,.215,.185)],
		[.028,.036,.030,.001],Vector3(-.40,.10,1.),MIST,BLUEGRAY,.19,false)
	_lock(cut,[Vector3(.058,.569,.074),Vector3(.023,.527,.172),
		Vector3(-.056,.453,.246),Vector3(-.132,.362,.238),
		Vector3(-.158,.281,.215),Vector3(-.190,.207,.176)],
		[.018,.063,.061,.043,.022,.0001],forward,MIST,BLUEGRAY,.22)
	_lock(cut,[Vector3(.066,.554,.117),Vector3(.060,.483,.230),
		Vector3(.006,.389,.272),Vector3(-.056,.318,.264),
		Vector3(-.102,.258,.245),Vector3(-.128,.222,.230),Vector3(-.168,.191,.203)],
		[.016,.042,.053,.047,.026,.013,.0002],forward,MILK,Color("bfcde2"),.21)
	_lock(cut,[Vector3(.067,.500,.206),Vector3(.064,.429,.262),
		Vector3(.033,.348,.280),Vector3(-.005,.291,.276),Vector3(-.024,.223,.256)],
		[.011,.037,.033,.017,.0001],forward,MIST,BLUEGRAY,.22)
	_lock(cut,[Vector3(.058,.495,.234),Vector3(.046,.410,.274),
		Vector3(-.018,.323,.286),Vector3(-.065,.275,.274),Vector3(-.106,.232,.248)],
		[.007,.025,.018,.009,.0001],forward,MILK,MIST,.20)
	_lock(cut,[Vector3(.037,.427,.270),Vector3(-.002,.352,.284),
		Vector3(-.041,.299,.278),Vector3(-.055,.276,.264),Vector3(-.076,.248,.254)],
		[.005,.013,.010,.005,.0001],forward,MIST,BLUEGRAY,.22)
	_lock(cut,[Vector3(-.041,.408,.262),Vector3(-.090,.332,.266),
		Vector3(-.115,.270,.260),Vector3(-.141,.216,.230),Vector3(-.175,.189,.204)],
		[.009,.019,.018,.010,.0001],forward,MILK,MIST,.20)
	_lock(cut,[Vector3(.086,.415,.263),Vector3(.054,.357,.284),
		Vector3(.027,.299,.274),Vector3(.024,.266,.261)],
		[.006,.012,.006,.0001],forward,MIST,BLUEGRAY,.26)
	_lock(cut,[Vector3(.124,.444,.196),Vector3(.148,.370,.223),
		Vector3(.156,.332,.219),Vector3(.180,.301,.195)],
		[.024,.041,.032,.012],Vector3(.55,0.,1.),MIST,BLUEGRAY,.34,false)
	_lock(cut,[Vector3(.042,.571,.086),Vector3(.108,.483,.204),
		Vector3(.113,.387,.249),Vector3(.130,.326,.239),Vector3(.196,.289,.186)],
		[.021,.048,.046,.026,.0001],Vector3(.3,.24,1.),MIST,BLUEGRAY,.36)
	_lock(cut,[Vector3(.054,.540,.148),Vector3(.097,.465,.234),
		Vector3(.103,.383,.260),Vector3(.116,.328,.247),Vector3(.164,.292,.221)],
		[.009,.026,.017,.010,.0001],forward,MILK,MIST,.26)


# 帽身向左傾，另一側拉高。帽牆、帽簷、編繩和星章各自建模。
func _cap_point(a:float,h:float,r:float,d:float,offset:=0.) -> Vector3:
	var x:=offset+r*.94*sin(a)
	return Vector3(x,h+.145*x-.018*cos(2.*a),d*.97*cos(a)-.012)


func _cap(parent: Node3D) -> void:
	var cloth:=Geo.new(parent,"cloth")
	var wire:=Geo.new(parent,"metal")
	var leather:=Geo.new(parent,"cloth")
	var rows:=[]
	var shades:=[]
	for p:Array in [
		[.405,.258,.242,.0,INK],[.413,.332,.351,.0,NAVY],[.429,.336,.350,.0,BLUE],
		[.487,.334,.344,.0,NAVY],[.502,.329,.34,.0,INK],[.509,.354,.35,-.02,NAVY],
		[.52,.371,.354,-.033,BLUE],[.553,.383,.348,-.049,Color("354b80")],
		[.596,.364,.331,-.059,Color("273965")],[.641,.28,.273,-.052,Color("253259")],
		[.665,.166,.176,-.047,Color("243358")],[.674,0.,0.,-.032,BLUE]]:
		var row:=[]
		for k in 65:
			var a:=TAU*k/64.
			var point:=_cap_point(a,p[0],p[1],p[2],p[3])
			var fold:=smoothstep(.49,.554,p[0])*smoothstep(.0,.264,p[1])
			point.y+=.018*cos(2.*a)*(1.-smoothstep(.0,.264,p[1]))
			point.y+=fold*(.019*sin(3.*a)+.009*sin(6.*a)-.035*(1.-cos(a))-.045*sin(a))
			point.x+=fold*.019*sin(4.*a)
			row.append(point)
		rows.append(row)
		shades.append(p[4])
	cloth.grid(rows,shades)
	var top:=[]
	var base:=[]
	for k in 65:
		var a:=TAU*k/64.
		base.append(_cap_point(a,.421,.336,.353))
		top.append(_cap_point(a,.499,.339,.347))
	wire.tube(top,.006,GOLD,6)
	wire.tube(base,.0049,GOLD,6)
	var bill:=[]
	for q:Array in [[0.,0.],[.82,0.],[1.,0.],[1.,.013],[.85,.014],[0.,.012]]:
		var ring:=[]
		for k in 41:
			var t:=k/40.
			var a:float=lerpf(-1.33,1.09,t)
			var reach:float=q[0]*(.025+.111*sin(t*PI))
			var at:=_cap_point(a,.422,.307,.326)
			at+=Vector3(.32*reach*sin(a),-.18*reach+.013*sin(PI*t)-q[1],reach*cos(a))
			ring.append(at)
		bill.append(ring)
	leather.grid(bill,[INK,NAVY,BLUE,INK,INK,NAVY])
	wire.tube(bill[1],.0048,GOLD,6)
	for strand in 2:
		var cord:=[]
		for k in 73:
			var t:=k/72.
			var a:=lerpf(-1.39,1.23,t)
			var h:=.486-(.046-.021*strand)*sin(PI*t)+.002*cos(t*TAU*15.)
			var at:=_cap_point(a,h,.343,.359)
			cord.append(at)
			if k==0 or k==72:
				wire.ellipsoid(at,Vector3(.022,.022,.022),GOLD,10,6)
		wire.tube(cord,.007,GOLD if strand==0 else LIGHT,6)
	cloth.finish()
	wire.finish()
	leather.finish()
	_badge(parent)
	_feather(parent)


func _star(g: RefCounted, c: Vector3, scale: float) -> void:
	for i in 8:
		var a:=PI*i/4
		var b:=a+PI/4
		var v:=c+Vector3(sin(a),1.22*cos(a),0)*scale*(1. if i%2==0 else .36)
		var q:=c+Vector3(sin(b),1.22*cos(b),0)*scale*(.36 if i%2==0 else 1.)
		g.tri(c+Vector3(0,0,scale*.46),v,q,LIGHT if i%2 else GOLD)


func _badge(parent:Node3D) -> void:
	var mount:=_node(parent,Vector3(.166,.54,.294),"Polaris")
	mount.rotation=Vector3(-.12,.51,.102)
	var wire:=Geo.new(mount,"metal")
	var plate:=Geo.new(mount,"cloth")
	var jewel:=Geo.new(mount,"jewel")
	plate.ellipsoid(Vector3.ZERO,Vector3(.09,.102,.03),Color("122344"),24,9)
	for j in 2:
		var loop:=[]
		for i in 33:
			var a:=PI*i/16
			loop.append(Vector3(sin(a)*(.085-.019*j),cos(a)*(.09-.019*j),.018+.011*j))
		wire.tube(loop,.0069 if j==0 else .003,GOLD,6)
	for s:float in [-1.,1.]:
		for i in 3:
			var a:=Vector3(s*.054,-.048+.021*i,.016)
			var b:=a+Vector3(s*(.065+i*.022),.023+i*.009,-.022)
			wire.quad(a,b+Vector3(0,.019,0),b,a-Vector3(0,.015,0),LIGHT if i==2 else GOLD)
	_star(wire,Vector3(0,0,.036),.083)
	jewel.ellipsoid(Vector3(0,0,.074),Vector3(.018,.027,.014),TIDE,8,6)
	wire.finish()
	plate.finish()
	jewel.finish()


func _feather(parent:Node3D) -> void:
	plume=_node(parent,Vector3(.273,.538,.173),"Scarlet")
	var silk:=Geo.new(plume,"cloth")
	var wire:=Geo.new(plume,"metal")
	for i in 3:
		var quill:=[]
		var rows:=[]
		var shades:=[]
		for k in 29:
			var t:=k/28.
			var at:=Vector3((.184+.052*i)*t+.012*sin(PI*t),
				(.299-.117*i)*t+.035*sin(t*PI),-.31*t*t)
			var w:float=(.061-.009*i)*pow(maxf(.0001,sin(t*PI)),.73)
			var cross_dir:=Vector3(-.81+.269*i,.49+.16*i,.05)
			var ring:=[]
			var slit:=.52 if k%4==0 else 1.
			quill.append(at+Vector3(0,0,.003))
			for j in 9:
				var x:=j*.25-1.
				var offset:=cross_dir*w*x+Vector3(.033,.061-.021*i,-.045)*absf(x)*sin(PI*t)
				offset.z-=.017*x*x
				ring.append(at+offset*lerpf(1.,slit,pow(absf(x),4)))
			rows.append(ring)
			var c:=RED.lerp(Color("ff4d43"),.76*t+.12*sin(k*2.))
			shades.append([RED,c,c,c,RED,Color("9d193a"),RED,c,c])
		silk.grid(rows,shades)
		wire.tube(quill,.0032,GOLD,5)
	silk.finish()
	wire.finish()


func _earrings(head:Node3D) -> void:
	for s:float in [-1.,1.]:
		var jewel:=_node(head,Vector3(.242*s,.162,.096),"Jewel")
		pendants.append(jewel)
		var metal:=Geo.new(jewel,"metal")
		var drop:=Geo.new(jewel,"jewel")
		metal.tube([Vector3(-.046*s,.012,-.085),Vector3.ZERO],.006,GOLD)
		_star(metal,Vector3.ZERO,.026)
		metal.tube([Vector3.ZERO,Vector3(0,-.06,.002)],.004,LIGHT)
		drop.loft([Vector4(-.136,.001,.001,0),Vector4(-.094,.017,.017,0),Vector4(-.072,.016,.016,0),Vector4(-.06,.002,.002,0)],
			[TIDE,Color("1889c1"),TIDE,LIGHT],6)
		metal.finish()
		drop.finish()


func sway(t:float, stride:float, motion:float, cast:float, roll:float) -> void:
	var pulse:=sin(PI*cast)
	var tuck:=smoothstep(.02,.23,roll)*(1.-smoothstep(.73,.96,roll))
	var blink:=1.-smoothstep(.013,.097,absf(fposmod(t+.47,3.47)-1.90))
	face.set_shader_parameter("blink",maxf(blink,tuck))
	face.set_shader_parameter("focus",pulse)
	var bob:=sin(2.*stride-.56)*motion
	var swing:=sin(stride+.65)*motion
	plume.rotation.z=.06*sin(t*2.8)+.115*bob+.22*pulse
	plume.scale=Vector3.ONE*(1.-.81*tuck)
	fringe.rotation.x=-.029*bob-.026*pulse
	pony.rotation=Vector3(.046*sin(t*2.)+motion*.30+.137*bob+.43*pulse-.49*tuck,
		.081*swing+.12*pulse,.047*sin(t*2.8)+.059*bob+.13*swing)
	pony.scale=Vector3.ONE*(1.-.82*tuck)
	sweep.rotation.x = -.012*bob-.018*pulse
	fall.rotation = Vector3(.026*sin(t*2.25)+.24*motion+.076*bob+.28*pulse,.076*swing+.068*pulse,.04*sin(t*2.17)+.064*swing)
	fall.scale = Vector3(1.-.13*tuck,1.-.53*tuck,1.-.19*tuck)
	trail.rotation = Vector3(.049*sin(t*2.13)+.34*motion+.077*bob+.31*pulse,.025+.12*swing,.047*sin(t*2.98)+.11*swing+.21*motion+.23*pulse)
	trail.scale = Vector3.ONE*(1.-.85*tuck)
	for i in 2:
		var sign_x := -1. if i==0 else 1.
		sides[i].rotation = Vector3(-.04+.035*sin(t*2.16+i)+.066*bob+.101*pulse,.04*swing,sign_x*(.047*sin(t*2.81+i)+.063*swing+.13*pulse))
		sides[i].scale = Vector3(1.,1.-.69*tuck,1.-.16*tuck)
		pendants[i].rotation=Vector3(.095*sin(t*4.)+.24*bob,0,.127*swing+.05*sin(t*3.))
