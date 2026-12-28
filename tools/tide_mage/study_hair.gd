extends "res://tools/tide_mage/coiffure.gd"
## 獨立轉台。髮旋到下緣以曲面包覆，臉側與瀏海使用帶狀髮束。
const BRASS := Color("9d542e")
const HONEY := Color("ecc180")
const IVORY := Color("fff1bd")
const DEEP := Color("1e1937")
const AZURE := Color("4dc9ef")
const PEARL := Color("e4f3ff")
var tone: Color
var shade: Color
var edge: Color


# 頭髮專用的網格。橫向座標沿著每束扁橢圓的實際寬度伸縮，縱向從髮根到髮梢。
class Locks extends Geo:
	const Fiber := preload("res://tools/tide_mage/portrait_hair.gdshader")
	var sun: bool
	var braid: bool

	func _init(parent: Node3D, warm: bool, long_lock := false) -> void:
		super(parent,"hair")
		sun = warm
		braid = long_lock

	func grid(rows: Array, colors: Variant) -> void:
		super.grid(rows,colors)
		var middle: Array = rows[rows.size()/2]
		var looped: bool = middle[0].is_equal_approx(middle[-1])
		var width := middle.size()-1
		for k in rows.size():
			var t := float(k)/(rows.size()-1)
			for i in width+1:
				var s := float(i)/width
				var u := sin(TAU*s) if looped else 2.*s-1.
				# 後腦底層和中央整片瀏海由下往上建，沒有單一髮束的輪廓。
				_uv.append(Vector2(s,0.) if width>64 else Vector2(u,t))

	func finish() -> MeshInstance3D:
		var mi := super.finish()
		var mat := ShaderMaterial.new()
		mat.shader = Fiber
		mat.set_shader_parameter("desert",sun)
		mat.set_shader_parameter("braid",braid)
		mat.next_pass = mi.material_override.next_pass.duplicate()
		mat.next_pass.set_shader_parameter("weight",.30)
		mat.next_pass.set_shader_parameter("ink",Color("24162e") if sun else Color("11112a"))
		mi.material_override = mat
		return mi


func fit(j: Dictionary, person: int) -> void:
	var sun := person==1
	var h := Node3D.new()
	h.name = "Coiffure"
	j.head.add_child(h)
	if sun:
		# 髮冠與頭帶同心，縮窄外廓時保持瀏海相對眼睛的高度。
		h.scale = Vector3(.954,.953,1.)
		h.position.y = .010
	else:
		# 以眼線作縮放支點，帽頂、髮梢和別針保持相對位置。
		h.scale = Vector3(.872,.863,.963)
		h.position.y = .029
	tone = Color("49366f") if sun else Color("211e46")
	shade = Color("211736") if sun else Color("0d0c27")
	edge = Color("534383") if sun else Color("474180")
	var strands := Locks.new(h,sun)
	var metal := Geo.new(h,"metal")
	var stone := Geo.new(h,"jewel")
	_shell(strands,sun)
	if sun:
		_fringe_sun(strands)
		_solar_arc(metal,stone)
		_halo_band(h)
		_solar_rays(h)
		_tresses(j)
	else:
		_fringe_moon(strands)
		_pin(metal,stone)
		_stray_moon(h)
	_polish(strands,sun)
	if not sun: _sweep_moon(strands)
	strands.finish()
	var clasp := metal.finish()
	if not sun:
		# 銀羽邊線隨冷色金屬調整，保留其他轉台金飾使用的暖褐色。
		var silver := clasp.material_override.duplicate() as ShaderMaterial
		silver.next_pass = silver.next_pass.duplicate()
		silver.next_pass.set_shader_parameter("ink",Color("344369"))
		silver.next_pass.set_shader_parameter("weight",.38)
		clasp.material_override = silver
	stone.finish()


# 後腦與前額分別求平滑法線，保留髮束分界的深色線和髮尾的染色。
func _polish(g: Geo,sun: bool) -> void:
	for i in g._v.size():
		var p: Vector3 = g._v[i]
		var n: Vector3 = g._n[i]
		var axis := (p-Vector3(0,.316,-.004)).normalized()
		var fill := smoothstep(.10,.37,p.y)
		var color: Color = g._c[i]
		var rim := smoothstep(.82,.999,absf(axis.x))
		var shadow := 1.-smoothstep(.1,.44,p.y)
		color = color.lerp(shade,shadow*.31+rim*.18)
		# 在高光帶上分出窄亮弧與兩側暗紋。
		var angle := atan2(p.x,p.z)
		var band_center := .382+.045*sin(3.*angle+.26)+.016*cos(11.*angle)
		var h := p.y-band_center
		var strand := .5+.5*sin(angle*46.+p.y*21.+1.3*sin(angle*16.))
		var brush := (.45+strand*.52)*(1.-smoothstep(.013,.037,absf(h+.013*strand)))
		color = color.lerp(Color("948ecd") if sun else Color("606493"),brush*.25)
		color = color.lerp(shade,.19*smoothstep(.91,.99,strand)*fill)
		color = color.lerp(Color("4556a5"),.46*shadow if not sun else .0)
		g._c[i] = color
		if n.dot(axis)<0: n = -n
		g._n[i] = n.lerp(axis,.22+.45*fill).normalized()
		if sun:
			p.y += .023*smoothstep(.46,.57,p.y)
			# 太陽冠的兩側髮梢繞過顴骨，再向內貼近嘴角。
			var lock := smoothstep(.054,.085,absf(p.x))*smoothstep(.105,.174,p.z)*(1.-smoothstep(.18,.224,absf(p.x)))
			var tip := 1.-smoothstep(.103,.171,p.y)
			p.x += signf(p.x)*lock*(.008*(1.-smoothstep(.159,.216,p.y))-.017*tip)
			p.y -= .013*lock*tip
			# 黑緞壓住中央髮束，側鬢從頭帶兩側繞到前方。
			var belt := 1.-smoothstep(.041,.087,absf(p.y-.391))
			var inner := 1.-smoothstep(.117,.144,absf(p.x))
			var limit := .291-.036*pow(absf(p.x)/.154,2.)
			p.z -= maxf(p.z-limit,0.)*belt*inner
			if p.y>.328 and p.z>.154:
				var flow := .5+.5*sin(64.*p.x-.8*sin(13.*p.y+sin(42.*p.x)))
				g._c[i] = g._c[i].lerp(shade,.34*smoothstep(.75,.94,flow))
		else:
			# 耳周髮絲向後收，在眼角前方保留一條較長的鬢髮。
			var ear := Vector2((p.z-.030)/.082,(p.y-.198)/.077).length()
			p.x *= 1.-.104*(1.-smoothstep(.54,.94,ear))*smoothstep(.18,.23,p.x)
			if p.z>.128:
				var sweep := smoothstep(.14,.23,p.z)*(1.-smoothstep(.215,.357,p.y))
				var fringe := sweep*(1.-smoothstep(-.005,.100,p.x))
				p.x += .023*fringe
				p.y += .009*fringe
				p.x += .031*sweep*smoothstep(.065,.108,p.x)
			p.y += .028*smoothstep(.44,.58,p.y)
		# 耳後的髮量留在枕骨上緣，沿髮尾收向後頸。
		var nape := smoothstep(.012,.196,-p.z)*(1.-smoothstep(.067,.34,p.y))
		p.z *= 1.-.16*nape
		p.x *= 1.-.067*nape
		if sun:
			p = _temple_sun(p)
		g._v[i] = p


func _strand(g: Geo, section: Array, normal := Vector3.BACK, value:=0., depth:=.21) -> void:
	var path := []
	var width := []
	for v: Vector4 in section:
		path.append(Vector3(v.x,v.y,v.z))
		width.append(v.w)
	var root_col := tone.lerp(edge,value) if value>0. else tone.lerp(shade,-value)
	_lock(g,path,width,normal,root_col,root_col.lerp(edge,.42),depth,false)


func _shell(g: Geo,sun: bool) -> void:
	var rings := []
	var colors := []
	for i in 37:
		var t := sin(i*PI/72.)
		var ring := []
		var ink := []
		for k in 145:
			var a := TAU*k/144.-PI
			var front := 1.-smoothstep(.49,1.39 if sun else 1.065,absf(a))
			var hem := (.100 if sun else .135)+.019*cos(4.*a)+.011*sin(7.*a)
			# 讓內層髮殼繞過耳尖，耳垂和耳鉤留在鬢髮外面。
			if not sun:
				var ear_arch := 1.-smoothstep(.095,.323,absf(absf(a)-1.446))
				hem = lerpf(hem,.251,ear_arch)
			var y := lerpf(lerpf(hem,(.266 if sun else .404),front),.579,t)
			var v := clampf((y-.35)/.229,0.,1.)
			var r := sqrt(1.-v*v)
			if not sun: y += .013*smoothstep(.430,.58,y)
			var flow := a+.04*sin(8.*y+2.*a)
			var flip := (1.-smoothstep(.09,.27,y))
			r *= 1.+.005*sin(13.*flow)-flip*(.123 if sun else .14)
			var occipital := .026*smoothstep(.14,.87,-cos(a))*smoothstep(.145,.405,y)
			ring.append(Vector3((.247 if sun else .246)*r*sin(a),y,(.259+occipital)*r*cos(a)-.009-.013*flip))
			var f := .23+.57*smoothstep(.08,.39,y)+.14*sin(17.*flow)+.08*cos(29.*flow)
			ink.append(shade.lerp(tone,f))
		rings.append(ring)
		colors.append(ink)
	g.grid(rings,colors)
	# 交錯的後髮沿顱頂切線垂下，先向外張，再收進後頸。
	# 每束使用扁橢圓截面和至少兩列式樣相同的髮流，避免切面露出。
	for i in range(-7,8):
		var angle := .206*i
		var normal := Vector3(sin(angle),0,-cos(angle))
		var horizontal := Vector3(cos(angle),0,sin(angle))
		var phase := sin(i*2.3+.44)
		var sweep := .027*phase+.015*cos(i*.95)
		var end := .079+.009*phase if sun else .096+.019*phase
		var spine := [
			normal*.075+Vector3(.012,.563,.0),
			normal*.138+Vector3(.009,.520,-.016)+horizontal*.014,
			normal*.221+Vector3(0,.438,-.015)+horizontal*.019,
			normal*.249+Vector3(0,.337,-.013)+horizontal*.016,
			normal*.254+Vector3(0,.231,-.013)-horizontal*.002,
			normal*.249+Vector3(0,.165,-.022)-horizontal*.013,
			normal*(.235+.015*phase)+Vector3(0,end+.034,-.033)-horizontal*(.031+sweep*.42),
			normal*(.211+.022*phase)+Vector3(0,end,-.022)-horizontal*(.057+sweep)]
		_lock(g,spine,[.001,.028,.037,.046,.045,.043,.029,.0001],
			normal+Vector3.UP*.2,tone.lerp(shade,.22+.15*phase),tone.lerp(edge,.53),.25,false)
		var ridge := []
		for k in spine.size():
			var offset := sin(PI*k/7.)*smoothstep(1.,4.,k)
			ridge.append(spine[k]+normal*(.014*offset)+horizontal*(.020*offset)
					+Vector3.UP*(.009 if k==7 else .002))
		_lock(g,ridge,[.0001,.005,.009,.012,.009,.005,.003,.0001],
			normal+Vector3.UP*.14,tone.lerp(shade,.1),edge,.21,false)


func _fringe_sun(g: Geo) -> void:
	# 下緣保留額心的低點，順著兩側眉弓略抬。束間以色階與凹陷分界，
	# 不讓側面的鬢髮或尖端擋住眼睛。
	var rows := []
	var shades := []
	for k in 39:
		var v := k/38.
		var points := []
		var tints := []
		for i in 145:
			var u := i/72.-1.
			var f := absf(u)
			var wave := .05*sin(PI*v)+.014*v
			var slit := 1.-smoothstep(.001,.050,absf(f-(.572 if u<0 else .657)))
			var short := 1.-smoothstep(.001,.024,absf(f-(.37 if u<0 else .412)))
			var hem := .198+.055*sin(f*2.30)-.009*pow(f,4.)
			hem -= .003*slit+.002*short
			var x := u*lerpf(.17,.094,v)+wave*(.26-.62*f)
			var y := lerpf(hem,.523,v)
			var z := .267+.023*sin(PI*v)-.122*pow(v,3.)-.044*u*u+.003*cos(18.*u+v*2.)-.003*slit*(1.-v)
			points.append(Vector3(x,y,z))
			var line := pow(.5+.5*cos(17.8*u+1.8*v),3.)
			var c := tone.lerp(edge,.24+.43*line).lerp(shade,.22*v+.27*pow(f,3.))
			tints.append(c.lerp(shade,.33*maxf(slit,short)*(1.-v)+.45*(1.-smoothstep(.0,.022,v))))
		rows.append(points)
		shades.append(tints)
	g.grid(rows,shades)
	# 將齊瀏海的末端折進鬢角。這層藏在外側髮束下，側轉時遮住眉尾上方的縫。
	for s:float in [-1.,1.]:
		var fold := []
		var colors := []
		for j in 16:
			var t := j/15.
			var row := []
			var palette := []
			for k in 17:
				var u := k/16.
				var y := lerpf(.239-.026*u,.364,t)
				row.append(Vector3(s*(.129+.078*u-.005*t),y,.231+.009*t-.077*u-.017*u*u))
				palette.append(shade.lerp(tone,.74-.38*u-.14*t))
			fold.append(row)
			colors.append(palette)
		g.grid(fold,colors)
		var side := Vector3(.68*s,0,1)
		_strand(g,[Vector4(.013*s,.573,.047,.018),Vector4(.080*s,.514,.179,.069),Vector4(.089*s,.424,.261,.065),Vector4(.090*s,.308,.258,.049),Vector4(.097*s,.297,.211,.0002)],Vector3(.16*s,.27,1.),.10)
		_strand(g,[Vector4(.028*s,.554,.128,.012),Vector4(.110*s,.470,.219,.040),Vector4(.132*s,.355,.237,.032),Vector4(.134*s,.284,.216,.0002)],side,-.3)
		_strand(g,[Vector4(.015*s,.576,.039,.020),Vector4(.134*s,.500,.171,.052),Vector4(.178*s,.387,.193,.053),Vector4(.179*s,.239,.173,.045),Vector4(.159*s,.154,.180,.036),Vector4(.092*s,.101,.190,.0001)],side,.08,.28)
		_strand(g,[Vector4(.093*s,.554,.07,.025),Vector4(.204*s,.426,.127,.063),Vector4(.225*s,.302,.101,.060),Vector4(.214*s,.160,.114,.045),Vector4(.168*s,.091,.145,.0001)],side,-.22)
		_strand(g,[Vector4(.185*s,.475,.1,.008),Vector4(.241*s,.339,.01,.050),Vector4(.251*s,.172,.004,.049),Vector4(.218*s,.062,.012,.0001)],Vector3(s,0,.38),-.26)
		_strand(g,[Vector4(.189*s,.399,.188,.009),Vector4(.194*s,.239,.193,.019),Vector4(.181*s,.142,.191,.008),Vector4(.141*s,.108,.185,.0001)],side,.43)
		_strand(g,[Vector4(.117*s,.517,.134,.015),Vector4(.199*s,.397,.152,.019),Vector4(.235*s,.274,.124,.014),Vector4(.209*s,.106,.128,.0001)],side,.1)
	_strand(g,[Vector4(-.017,.577,.046,.011),Vector4(.035,.510,.197,.078),Vector4(.041,.413,.263,.054),Vector4(.022,.311,.280,.014),Vector4(.010,.268,.261,.0001)],Vector3(0,.15,1.),-.1)


func _halo_band(h:Node3D) -> void:
	var band := Geo.new(h,"cloth")
	var rows := []
	var tints := []
	for r in 9:
		var k := r/8.
		var pts := []
		var values := []
		for i in 43:
			var u := i/21.-1.
			var v := u*u
			pts.append(Vector3(.151*u,.376+.046*v+(k-.5)*(.106-.024*v),.302-.032*v-.024*pow(v,3.)+.005*sin(k*PI)))
			values.append(Color("151126").lerp(Color("38253f"),.39*(1.-v)*k))
		rows.append(pts)
		tints.append(values)
	band.grid(rows,tints)
	band.tube(rows[0],.002,DEEP)
	band.tube(rows[-1],.002,DEEP)
	band.finish()


func _solar_rays(h:Node3D) -> void:
	# 髮流沿顳角轉到臉頰，髮冠附近只留尖細的弧。
	var sheen := Locks.new(h,true)
	var glint := Color("7463a4")
	for s:float in [-1.,1.]:
		var n := Vector3(.54*s,.12,1.)
		_lock(sheen,[Vector3(.048*s,.568,.152),Vector3(.110*s,.511,.208),Vector3(.152*s,.424,.220),Vector3(.167*s,.318,.215),Vector3(.173*s,.202,.201),Vector3(.112*s,.113,.186)],
			[.0001,.004,.008,.009,.003,.0001],n,shade,Color("302453"),.11,false)
		_lock(sheen,[Vector3(.110*s,.503,.192),Vector3(.161*s,.420,.211),Vector3(.182*s,.331,.210),Vector3(.181*s,.228,.198),Vector3(.164*s,.158,.194)],
			[.0001,.006,.011,.005,.0001],n,glint,Color("493866"),.10,false)
		_lock(sheen,[Vector3(.159*s,.491,.149),Vector3(.212*s,.391,.144),Vector3(.223*s,.316,.136),Vector3(.222*s,.204,.137),Vector3(.194*s,.132,.132)],
			[.0001,.003,.009,.004,.0001],n,glint,Color("64568d"),.14,false)
	var body := Color("48396c")
	var line := Color("352754")
	var plume_tip := Color("645396")
	for s:float in [-1.,1.]:
		_wisp(sheen,[Vector4(.163*s,.435,.197,0),Vector4(.169*s,.365,.227,.019),Vector4(.166*s,.262,.212,.014),Vector4(.152*s,.217,.196,0)],line,plume_tip,.58,.42*s)
		_wisp(sheen,[Vector4(.194*s,.421,.179,0),Vector4(.212*s,.342,.187,.019),Vector4(.203*s,.229,.176,.017),Vector4(.172*s,.141,.173,0)],body,plume_tip,.36,.63*s)
		_wisp(sheen,[Vector4(.145*s,.377,.226,0),Vector4(.158*s,.305,.234,.009),Vector4(.154*s,.275,.228,.006),Vector4(.147*s,.250,.212,0)],line,body,.44,.55*s)
		_wisp(sheen,[Vector4(.093*s,.348,.262,0),Vector4(.074*s,.295,.271,.008),Vector4(.064*s,.245,.266,0)],line,plume_tip,.53,.2*s)
		_wisp(sheen,[Vector4(.126*s,.341,.235,0),Vector4(.12*s,.296,.252,.021),Vector4(.116*s,.262,.254,.008),Vector4(.110*s,.256,.232,0)],body,line,.66,.32*s)
		_wisp(sheen,[Vector4(.017*s,.574,.080,0),Vector4(.057*s,.549,.173,.028),Vector4(.074*s,.488,.249,.018),Vector4(.067*s,.407,.278,0)],body,plume_tip,.67,.23*s)
		_wisp(sheen,[Vector4(.032*s,.551,.184,0),Vector4(.096*s,.509,.218,.017),Vector4(.121*s,.423,.239,.014),Vector4(.133*s,.383,.224,0)],line,body,.47,.30*s)
		_wisp(sheen,[Vector4(.062*s,.535,.162,0),Vector4(.122*s,.477,.212,.008),Vector4(.128*s,.376,.234,0)],body,plume_tip,.21,.31*s)
		_wisp(sheen,[Vector4(.214*s,.336,.156,0),Vector4(.228*s,.254,.116,.011),Vector4(.222*s,.124,.104,.009),Vector4(.203*s,.076,.101,0)],line,plume_tip,.43,.80*s)
	_wisp(sheen,[Vector4(-.027,.595,.05,0),Vector4(.020,.561,.169,.018),Vector4(.065,.503,.221,.014),Vector4(.046,.425,.266,0)],body,plume_tip,.66,.27)
	for i in sheen._v.size():
		sheen._v[i] = _temple_sun(sheen._v[i])
	sheen.finish()


# 主髮束和疊在外面的細絲沿同一條弧繞過眼尾。
func _temple_sun(p: Vector3) -> Vector3:
	var temple := smoothstep(.079,.126,absf(p.x))*smoothstep(.117,.195,p.y)*(1.-smoothstep(.224,.286,p.y))
	p.z -= .358*maxf(0.,p.z-.107)*temple
	return p


# 小面積髮片靠曲面與尖端本身分束。沿髮流畫一側的細絲和短反光，
# 兩端縮到同一點，側看時不會露出橫切面。
func _wisp(g:Geo, profile:Array, base:Color, tip:Color, shine:float, tilt:=0.) -> void:
	var path := []
	for v:Vector4 in profile:
		path.append(Vector3(v.x,v.y,v.z))
	var steps := 12*(profile.size()-1)
	var rows := []
	var paint := []
	for i in steps+1:
		var t := float(i)/steps
		var k := t*(profile.size()-1)
		var a := mini(floori(k),profile.size()-2)
		var radius := maxf(.00001,cubic_interpolate(profile[a].w,profile[a+1].w,profile[maxi(0,a-1)].w,profile[mini(a+2,profile.size()-1)].w,k-a))
		var center := _curve(path,t)
		var tangent := (_curve(path,t+.005)-_curve(path,t-.005)).normalized()
		var axis := Vector3(tilt,.18,1).slide(tangent).normalized()
		var wide := tangent.cross(axis).normalized()
		var points := []
		var colors := []
		for s in 13:
			var x := s/6.-1.
			var arch := 1.-x*x
			points.append(center+radius*(wide*x+axis*.117*arch))
			var color := base.lerp(tip,smoothstep(.16,.98,t))
			var slit := smoothstep(.09,.38,t)*(1.-smoothstep(.63,.99,t))
			var strokes := smoothstep(.68,.95,sin(x*8.+t*4.))
			var band := absf(shine-t+.061*x+.032*strokes)
			var shine_mask := 1.-smoothstep(.007,.038,band)
			color = color.lerp(shade,.33*smoothstep(.56,1.,x)+.13*strokes*slit)
			color = color.lerp(edge,.45*slit*(1.-smoothstep(.04,.24,absf(x+.5))))
			color = color.lerp(Color("bdc6ee"),.19*shine_mask*(.54+.42*strokes)*arch)
			colors.append(tone.lerp(edge,.15).lerp(color,smoothstep(.20,.51,t)))
		rows.append(points)
		paint.append(colors)
	var start := g._v.size()
	g.grid(rows,paint)
	for i in range(start,g._v.size()):
		var p:Vector3 = g._v[i]
		var n:Vector3 = g._n[i]
		var smooth := (p-Vector3(0,.317,-.004)).normalized()
		var weight := smoothstep(.03,.31,p.y)
		g._n[i] = n.lerp(smooth,.68+.26*weight).normalized()


func _bangs_moon(g:Geo) -> void:
	var gloss := Color("383768")
	var top := Color("23214a")
	var blue := Color("4a5698")
	_wisp(g,[Vector4(-.057,.432,.267,0),Vector4(-.107,.366,.281,.024),Vector4(-.124,.285,.273,.025),Vector4(-.155,.205,.244,.012),Vector4(-.18,.149,.208,0)],top,edge,.386,-.35)
	_wisp(g,[Vector4(.014,.486,.224,0),Vector4(-.041,.397,.290,.018),Vector4(-.088,.294,.29,.037),Vector4(-.114,.198,.275,.016),Vector4(-.146,.131,.255,0)],gloss,blue,.49,-.3)
	_wisp(g,[Vector4(.034,.484,.230,0),Vector4(.018,.42,.282,.011),Vector4(-.032,.316,.299,.043),Vector4(-.057,.215,.293,.020),Vector4(-.121,.126,.258,0)],top,Color("3d4285"),.54,-.22)
	_wisp(g,[Vector4(.057,.441,.245,0),Vector4(.036,.396,.284,.009),Vector4(.017,.31,.302,.020),Vector4(-.008,.212,.287,.017),Vector4(-.052,.152,.268,0)],gloss,edge,.502,.02)
	_wisp(g,[Vector4(-.018,.359,.301,0),Vector4(-.043,.257,.307,.016),Vector4(-.068,.178,.290,.011),Vector4(-.077,.144,.264,0)],Color("272550"),Color("4f73b4"),.168,-.28)
	_wisp(g,[Vector4(.046,.436,.261,0),Vector4(.049,.372,.283,.005),Vector4(.032,.257,.284,.006),Vector4(-.009,.18,.274,0)],gloss,blue,.336,.14)
	# 遠眼下方以兩縷不同長度的髮絲銜接鬢角。
	_wisp(g,[Vector4(.024,.345,.285,0),Vector4(-.003,.226,.298,.022),
		Vector4(-.021,.168,.296,.013),Vector4(-.054,.129,.281,0)],top,blue,.43,.14)
	_wisp(g,[Vector4(-.016,.273,.304,0),Vector4(-.034,.202,.315,.010),
		Vector4(-.047,.157,.303,.014),Vector4(-.080,.121,.278,0)],gloss,blue,.48,-.18)
	# 斜瀏海靠鼻樑的兩束細髮比內層略短，側轉也能看清眼頭。
	_wisp(g,[Vector4(.032,.370,.303,0),Vector4(.007,.281,.310,.009),Vector4(-.023,.207,.302,.007),Vector4(-.046,.151,.276,0)],Color("302e56"),blue,.33,.2)
	_wisp(g,[Vector4(-.034,.313,.311,0),Vector4(-.056,.220,.315,.012),Vector4(-.085,.164,.304,.011),Vector4(-.108,.133,.269,0)],top,blue,.37,-.4)
	_wisp(g,[Vector4(.161,.319,.24,0),Vector4(.181,.27,.243,.011),Vector4(.174,.229,.243,.010),
		Vector4(.151,.196,.244,.006),Vector4(.104,.157,.241,0)],top,edge,.24,.45)
	_wisp(g,[Vector4(.186,.296,.224,0),Vector4(.167,.229,.233,.013),
		Vector4(.156,.201,.235,.007),Vector4(.129,.165,.236,0)],top,edge,.24,.45)
	_wisp(g,[Vector4(.199,.325,.188,0),Vector4(.197,.227,.216,.011),Vector4(.189,.157,.204,.019),Vector4(.146,.117,.216,0)],top,Color("495290"),.17,.53)
	_wisp(g,[Vector4(.227,.274,.148,0),Vector4(.233,.220,.153,.009),Vector4(.211,.13,.167,.007),Vector4(.160,.061,.186,0)],gloss,blue,.35,.70)
	_wisp(g,[Vector4(.046,.546,.167,0),Vector4(.082,.433,.269,.02),Vector4(.123,.354,.257,.009),Vector4(.149,.317,.245,0)],top,edge,.62,.31)


func _stray_moon(h:Node3D) -> void:
	var hair := Locks.new(h,false)
	var blue := Color("575994")
	var blue_tip := Color("548fda")
	var root_ink := Color("26204a")
	var n := Vector3(-.3,.26,.94)
	_lock(hair,[Vector3(.248,.327,.098),Vector3(.247,.269,.076),Vector3(.239,.240,.054),Vector3(.220,.218,.030)],
		[.003,.022,.022,.0001],Vector3(1,.16,.26),root_ink,Color("211e42"),.28,false)
	_lock(hair,[Vector3(.044,.436,.282),Vector3(.033,.325,.285),Vector3(.014,.237,.280),Vector3(-.041,.157,.260)],
		[.001,.011,.004,.0001],n,root_ink,blue,.15,false)
	_bangs_moon(hair)
	_lock(hair,[Vector3(-.042,.322,.295),Vector3(-.042,.205,.282),Vector3(-.074,.141,.267)],
		[.0001,.010,.0001],n,root_ink,blue_tip,.16,false)
	_lock(hair,[Vector3(.180,.355,.229),Vector3(.184,.240,.221),Vector3(.167,.165,.223),Vector3(.127,.116,.211)],
		[.0001,.012,.007,.0001],Vector3(.45,.1,1.),root_ink,blue,.14,false)
	_lock(hair,[Vector3(-.161,.369,.238),Vector3(-.160,.273,.239),Vector3(-.159,.176,.225)],
		[.0001,.005,.0001],n,root_ink,blue,.18,false)
	_lock(hair,[Vector3(.237,.304,.094),Vector3(.232,.253,.084),Vector3(.227,.206,.077),Vector3(.217,.178,.073)],
		[.002,.018,.010,.001],Vector3(1,.16,.26),root_ink,blue,.23,false)
	_lock(hair,[Vector3(.164,.341,.244),Vector3(.188,.272,.231),Vector3(.164,.183,.229),Vector3(.140,.137,.219)],
		[.001,.012,.011,.001],Vector3(.54,.16,1.),root_ink,blue,.17,false)
	_lock(hair,[Vector3(.048,.447,.277),Vector3(.044,.376,.281),Vector3(.053,.350,.271)],
		[.001,.007,.0001],n,root_ink,blue,.13,false)
	_sweep_moon(hair)
	hair.finish()


# 內外層共用斜瀏海的轉向。保留額角開口，髮尖收往遠側顴骨。
func _sweep_moon(g:Geo) -> void:
	for i in g._v.size():
		var p:Vector3 = g._v[i]
		var forehead := smoothstep(.17,.258,p.z)*(1.-smoothstep(.208,.35,p.y))
		var split := (1.-smoothstep(.011,.083,p.x))*smoothstep(-.2,-.082,p.x)
		p.x -= (.035*split+.008*smoothstep(.10,.144,p.x))*forehead
		p.y += .021*forehead*split
		p.z -= .017*forehead*split
		# 別針一側的短鬢露出眼尾和上頰，末端延伸至下頰。
		var side := smoothstep(.063,.105,p.x)*(1.-smoothstep(.175,.225,p.x))*smoothstep(.143,.195,p.z)
		var cheek := smoothstep(.104,.145,p.y)*(1.-smoothstep(.15,.219,p.y))
		p.x += .031*side*cheek
		p.y -= .006*forehead*split
		p.x -= .015*split*forehead*smoothstep(.151,.195,p.y)*(1.-smoothstep(.195,.245,p.y))
		var temple := smoothstep(.073,.115,p.x)*smoothstep(.095,.186,p.y)*(1.-smoothstep(.222,.34,p.y))
		p.x -= .016*temple*smoothstep(.17,.226,p.z)
		p.z -= .421*maxf(0.,p.z-.112)*temple
		# 別針上方的髮旋束根貼合頭頂。
		p.y -= .007*smoothstep(.52,.61,p.y)*smoothstep(.025,.10,p.z)
		g._v[i] = p


func _solar_arc(g: Geo,jewel: Geo) -> void:
	# 金冠用弧形剖面構成，前窄後寬，邊緣另上一層深色。
	var crown := []
	var palette := []
	for layer:Vector4 in [Vector4(.276,.289,.073,0),Vector4(.293,.308,.093,1),Vector4(.319,.342,.057,2),Vector4(.322,.344,-.028,1),Vector4(.313,.331,-.114,2),Vector4(.287,.301,-.175,1),Vector4(.253,.265,-.141,0),Vector4(.276,.289,.073,0)]:
		var rim := []
		for i in 81:
			var a := lerpf(-1.83,1.69,i/80.)
			rim.append(Vector3(layer.x*sin(a),.325+layer.y*cos(a),layer.z-.040*absf(sin(a))))
		crown.append(rim)
		palette.append([BRASS,HONEY,IVORY][int(layer.w)])
	g.grid(crown,palette)
	for k in [0,1,2,4]:
		g.tube(crown[k],.004 if k!=1 else .006,BRASS if k!=1 else IVORY)
	for s:float in [-1.,1.]:
		var pts := []
		for i in 25:
			var a := lerpf(.63,1.8,i/24.)
			pts.append(Vector3(s*.306*sin(a),.325+.324*cos(a),.042))
		g.tube(pts,.006,BRASS)
		for l:float in [-1.,1.]:
			var brow := []
			var wide := []
			for k in 17:
				var t := k/16.
				var y := .378+l*(.046-.027*smoothstep(.06,.76,t)+.005*smoothstep(.79,1.,t))
				brow.append(Vector3(.068*t*s,y,.315-.013*t*t))
				wide.append(.009+.003*sin(PI*t*2.3))
			g.tube(brow,wide,IVORY)
			g.ellipsoid(brow[-1],Vector3(.009,.009,.009),HONEY,12,8)
	for a in [1.26,1.58]:
		var v := Vector3(-.314*sin(a),.325+.336*cos(a),.045)
		var u := Vector3(.002,.071,-.032)
		var w := Vector3(.017,.002,.050)
		g.tube([v+u,v+w,v-u,v-w,v+u],.009,BRASS)
		g.quad(v+u,v+w,v-u,v-w,IVORY)
	g.tube([Vector3(.305,.397,.042),Vector3(.312,.398,.08),Vector3(.312,.293,.08)],.0035,HONEY)
	for i in 4:
		var y := .399-.036*i
		g.ellipsoid(Vector3(.312,y,.080),Vector3(.009,.014,.008),HONEY)
	for s:float in [-1.,1.]:
		g.tube([Vector3(.318,.339,.079),Vector3(.318+.024*s,.301,.07),Vector3(.319,.284,.067)],[.004,.005,.001],HONEY)
	g.ellipsoid(Vector3(0,.378,.308),Vector3(.032,.032,.013),BRASS)
	g.ellipsoid(Vector3(0,.378,.316),Vector3(.026,.026,.011),IVORY)
	jewel.ellipsoid(Vector3(0,.378,.324),Vector3(.018,.018,.008),Color("a0653a"))
	g.ellipsoid(Vector3(0,.378,.330),Vector3(.010,.010,.005),IVORY)
	g.tube([Vector3(0,.335,.312),Vector3(0,.272,.285)],[.006,.009],IVORY)
	g.ellipsoid(Vector3(0,.271,.285),Vector3(.007,.009,.007),HONEY)
	for radius:float in [.015,.030]:
		var ring := []
		for i in 29:
			var t := TAU*i/28.
			ring.append(Vector3(radius*sin(t),.378+radius*cos(t),.332 if radius<.02 else .317))
		g.tube(ring,.00165,HONEY,8)
	jewel.ellipsoid(Vector3(-.005,.385,.336),Vector3(.0045,.004,.002),Color("fffde6"),12,8)
	# 外環的鍛金平面與環形細槽分開建模。
	for r:float in [.0,.22,.84]:
		var rim := []
		for i in 81:
			var a := lerpf(-1.83,1.69,i/80.)
			rim.append(Vector3(lerpf(.294,.319,r)*sin(a),.325+lerpf(.309,.343,r)*cos(a),lerpf(.095,.058,r)-.04*absf(sin(a))))
		g.tube(rim,.0014,Color("d09855") if r!=.22 else IVORY,6)
	for a:float in [-1.04,-.97,.96,1.03]:
		var pts := []
		for k in 6:
			var f := k/5.
			var t := a+.085*f
			pts.append(Vector3(lerpf(.294,.319,f)*sin(t),.325+lerpf(.309,.343,f)*cos(t),lerpf(.095,.058,f)-.04*absf(sin(t))))
		g.tube(pts,.002,Color("ab7040"),6)
	for a:float in [1.26,1.58]:
		var v := Vector3(-.314*sin(a)-.005,.325+.336*cos(a),.055)
		var u := Vector3(.002,.050,-.021)
		var w := Vector3(.012,.002,.030)
		_kite(g,v,u,w,Vector3(-.007,0,.006),HONEY)
		g.tube([v+u,v+w,v-u,v-w,v+u],.002,BRASS,6)
	for i in 4:
		var bead := Vector3(.312,.399-.036*i,.081)
		g.tube([bead+Vector3.DOWN*.010,bead+Vector3.DOWN*.007],.009,BRASS,10)
		g.ellipsoid(bead+Vector3(-.002,.004,.006),Vector3(.004,.005,.003),IVORY,10,6)


func _tresses(j: Dictionary) -> void:
	var strands := Locks.new(j.chest,true,true)
	var bands := Geo.new(j.chest,"metal")
	for s:float in [-1.,1.]:
		var a: Vector3 = j.head.transform*Vector3(s*.176,.115,.007)
		var b := Vector3(.081*s,.389,.019)
		var c := Vector3(.128*s,.281,.127)
		var path := [a,b,c,Vector3(-.149,.165,.178),Vector3(-.190,.018,.149),Vector3(-.173,-.130,.145),Vector3(-.153,-.175,.135)] if s<0. else [a,b,c,Vector3(.147,.194,.165),Vector3(.116,.101,.207),Vector3(.042,.033,.207),Vector3(-.036,.011,.196)]
		_lock(strands,path,[.017,.012,.019,.032,.026,.013,.0001],Vector3(.16*s,0,1.),tone.lerp(shade,.34),edge,.49,false)
		var second := []
		for i in 7:
			second.append(path[i]+(Vector3.ZERO if i<2 else Vector3(.010*s,.005,.014-.003*abs(i-3))))
		_lock(strands,second,[.007,.003,.013,.014,.013,.007,.0001],Vector3.BACK,tone,edge,.31,false)
		var sweep_path := []
		for i in 7:
			var offset := Vector3.ZERO
			if i>1 and i<6: offset = Vector3(s*.012,.004,.016)
			sweep_path.append(path[i]+offset)
		_lock(strands,sweep_path,[.001,.002,.003,.007,.004,.002,.0001],Vector3.BACK,Color("7869ab"),Color("614c86"),.15,false)
		var clasp := [a,a.lerp(b,.56),b]
		bands.tube(clasp,[.018,.016,.014],HONEY,16)
		for t:float in [.0,.24,.88]:
			bands.tube([a.lerp(b,t),a.lerp(b,t+.1)],.019-.005*t,BRASS if t>.0 else IVORY,16)
	strands.finish()
	bands.finish()

func _fringe_moon(g: Geo) -> void:
	# 齊頷短髮向一側收尖，髮尾伸到耳下，另一側把耳朵露出來。
	for s:float in [-1.,1.]:
		var n := Vector3(.77*s,.06,1.)
		var tail := -.106 if s<0 else .038
		_strand(g,[Vector4(.041*s,.566,.094,.023),Vector4(.166*s,.453,.189,.068),
			Vector4(.195*s,.325,.183,.053),Vector4(.202*s,.210,.157,.043),
			Vector4(.174*s,.120,.162,.038),Vector4(.117*s,tail,.183,.0002)],n,-.10,.29)
		_strand(g,[Vector4(.102*s,.517,.164,.014),Vector4(.163*s,.401,.224,.053),
			Vector4(.173*s,.289,.214,.035),Vector4(.166*s,.16,.203,.027),
			Vector4(.142,.12,.211,.025) if s>0 else Vector4(-.144,.131,.204,.021),
			Vector4(.093,.078,.201,.0001) if s>0 else Vector4(-.083,.093,.199,.0001)],n,.15,.24)
		_strand(g,[Vector4(.167*s,.393,.219,.015),Vector4(.187*s,.267,.204,.015),
			Vector4(.172*s,.193,.205,.010),Vector4(.131*s,.124,.202,.0002)],n,.58)
		_strand(g,[Vector4(.016*s,.572,.068,.015),Vector4(.146*s,.502,.123,.044),Vector4(.210*s,.366,.104,.041),
			Vector4(.228*s,.295,.051,.035),Vector4(.214*s,.246,.007,.0003)],Vector3(s,0,.43),-.3)
		_strand(g,[Vector4(.165*s,.488,.108,.006),Vector4(.236*s,.374,.091,.012),Vector4(.236*s,.294,.051,.009),Vector4(.216*s,.225,.025,.0001)],n,.08)
		_strand(g,[Vector4(.151*s,.476,-.130,.003),Vector4(.218*s,.374,-.107,.031),Vector4(.230*s,.274,-.083,.041),Vector4(.243*s,.151,-.078,.037),Vector4(.246*s,.084,-.094,.0001)],Vector3(s,0,.08),-.48)
	# 四層曲面從側分線掃過右眉，尖端順著左顴骨向外。
	var nf := Vector3(-.20,.14,1.)
	_strand(g,[Vector4(.036,.551,.118,.015),Vector4(-.059,.467,.220,.076),Vector4(-.151,.367,.220,.062),Vector4(-.173,.266,.213,.050),Vector4(-.192,.170,.211,.0002)],nf,-.19)
	_strand(g,[Vector4(.055,.565,.114,.023),Vector4(-.014,.505,.201,.065),Vector4(-.050,.411,.265,.075),Vector4(-.094,.310,.262,.073),
		Vector4(-.131,.212,.249,.053),Vector4(-.178,.156,.194,.0001)],nf,.12,.28)
	_strand(g,[Vector4(.067,.555,.135,.013),Vector4(.039,.508,.198,.046),Vector4(.019,.432,.263,.065),Vector4(-.014,.325,.278,.059),Vector4(-.059,.222,.273,.050),Vector4(-.107,.164,.257,.029),Vector4(-.159,.139,.217,.0002)],nf,.18,.30)
	_strand(g,[Vector4(.031,.503,.214,.023),Vector4(-.032,.411,.275,.051),Vector4(-.058,.307,.282,.041),
		Vector4(-.097,.199,.267,.026),Vector4(-.143,.144,.231,.0001)],nf,.26,.21)
	_strand(g,[Vector4(.042,.435,.263,.008),Vector4(.006,.319,.278,.025),Vector4(-.020,.242,.272,.020),Vector4(-.061,.180,.267,.0002)],nf,.44)
	_strand(g,[Vector4(-.043,.390,.286,.013),Vector4(-.060,.292,.290,.015),Vector4(-.089,.223,.276,.013),Vector4(-.115,.150,.252,.0001)],nf,.50)
	_strand(g,[Vector4(-.116,.359,.260,.011),Vector4(-.153,.285,.248,.022),Vector4(-.159,.188,.230,.016),Vector4(-.193,.129,.185,.0001)],nf,.02)
	_strand(g,[Vector4(.060,.554,.137,.019),Vector4(.079,.478,.221,.042),Vector4(.100,.396,.260,.046),Vector4(.139,.316,.246,.035),Vector4(.144,.244,.230,.015),Vector4(.126,.166,.220,.0001)],Vector3(.32,.13,1.),.04)
	_strand(g,[Vector4(.082,.499,.209,.011),Vector4(.123,.405,.246,.025),Vector4(.158,.340,.237,.020),Vector4(.146,.217,.216,.0001)],Vector3(.41,.15,1.),-.12)
	_strand(g,[Vector4(.041,.527,.173,.008),Vector4(.063,.421,.271,.010),Vector4(.086,.367,.272,.008),Vector4(.142,.313,.233,.0001)],Vector3(.21,.16,1.),-.12)
	_lock(g,[Vector3(-.084,.248,.260),Vector3(-.114,.206,.251),Vector3(-.126,.156,.245)],
		[.0001,.008,.0001],nf,Color("272458"),Color("4b87ba"),.12,false)


func _kite(g: Geo, origin: Vector3, axis: Vector3, tangent: Vector3, peak:Vector3, color: Color) -> void:
	var ring := [origin+axis,origin+tangent,origin-axis,origin-tangent]
	var tint := [color.lightened(.36),color,color.darkened(.34),color.darkened(.11)]
	for i in 4:
		g.tri(ring[i],ring[(i+1)%4],origin+peak,tint[i])
		g.tri(ring[i],ring[(i+1)%4],origin-peak,color.darkened(.19))


func _pin(g: Geo, stone: Geo) -> void:
	# 傾斜雙羽分開建脊與冷銀背面。
	var root := Vector3(.198,.355,.199)
	for i in 2:
		var tip := Vector3(.052,.556,.177) if i==0 else Vector3(.083,.461,.264)
		var curve := [root,Vector3(.164,.440,.219),Vector3(.112,.513,.210),tip] if i==0 else [root,Vector3(.151,.396,.255),Vector3(.127,.422,.265),tip]
		var rows := []
		var inks := []
		for k in 25:
			var t := k/24.
			var p := _curve(curve,t)
			var w := .018*sin(pow(t,.75)*PI)
			var tangent := Vector3(.82,.50,-.14)
			rows.append([p-tangent*w,p+Vector3(0,0,.007),p+tangent*w*.65])
			inks.append([Color("5f6e91"),PEARL,Color("94abc4")])
		g.grid(rows,inks)
		var spine := []
		for k in 25:
			spine.append(rows[k][1]+Vector3(0,0,.002))
		g.tube(spine,.0012,Color("8d99b6"),6)
		for k in [4,8,12]:
			g.tube([rows[k][0]+Vector3.BACK*.002,rows[k-2][1]+Vector3.BACK*.003],[.0014,.0004],Color("4c5873"),6)
	var n := Vector3(.58,0,.81)
	var d := Vector3(.81,0,-.58)
	var c := root+n*.012
	for s:float in [-1.,1.]:
		var dir := (Vector3.UP*.63+d*s*.77).normalized()
		_kite(g,c+dir*.035,dir*.034,dir.cross(n)*.013,n*.006,PEARL)
		_kite(g,c-dir*.035,dir*.033,dir.cross(n)*.014,n*.007,PEARL)
		g.tube([c+dir*.072,c,c-dir*.074],[.001,.005,.0001],Color("445178"))
	_kite(g,c+n*.007,Vector3.UP*.053,d*.035,n*.011,Color("8eacda"))
	_kite(stone,c+n*.018,Vector3.UP*.037,d*.022,n*.013,AZURE)
	_kite(g,c-Vector3.UP*.069+d*.011,Vector3.UP*.035,d*.010,n*.005,Color("90bbdb"))
	_kite(stone,c-Vector3.UP*.064+n*.006,Vector3.UP*.021,d*.009,n*.007,Color("30749f"))
	var stone_center := c+n*.026
	var bezel := [stone_center+Vector3.UP*.038,stone_center+d*.023,stone_center-Vector3.UP*.038,stone_center-d*.023]
	for i in 4:
		g.tube([bezel[i],bezel[(i+1)%4]],.002,PEARL if i>1 else Color("6f91a6"),6)
		var mid: Vector3 = bezel[i].lerp(bezel[(i+1)%4],.5)
		var outer := mid+mid.direction_to(stone_center)*-.021
		g.tube([mid,outer],[.0015,.0003],Color("637b9c"),6)
	_kite(stone,c+n*.032,Vector3.UP*.021,d*.013,n*.004,Color("30dfff"))
	_kite(g,c+n*.035+Vector3.UP*.012-d*.007,Vector3.UP*.007,d*.004,n*.001,PEARL)
	for i in 3:
		var pos := c+n*.018+Vector3.UP*(.047+.018*i)-d*(.008+.012*i)
		_kite(g,pos,Vector3.UP*.014-d*.008,Vector3.UP*.003+d*.006,n*.004,PEARL)
		g.tube([pos+n*.005-d*.008+Vector3.UP*.013,pos+n*.005+d*.008-Vector3.UP*.013],[.0003,.0012],Color("687d9e"),6)
	for side:float in [-1.,1.]:
		var hook := Vector3(.226*side,.155,.034)
		var drop := hook+Vector3(.011*side,-.117,.006)
		g.tube([hook,hook+Vector3(.012*side,-.023,.006),drop+Vector3.UP*.048],[.005,.002,.002],Color("7c8bae"))
		g.ellipsoid(hook,Vector3(.009,.012,.010),PEARL)
		g.ellipsoid(drop+Vector3.UP*.054,Vector3(.008,.013,.008),PEARL)
		var loop := [drop+Vector3.UP*.05,drop+Vector3(.012,.018,0),drop-Vector3.UP*.043,drop+Vector3(-.012,.018,0),drop+Vector3.UP*.05]
		g.tube(loop,.0016,Color("40699f"),6)
		stone.tube([drop+Vector3.UP*.048,drop-Vector3.UP*.011,drop-Vector3.UP*.040],
			[.002,.014,.0005],[Color("255192"),AZURE,Color("98f7ff")],6)
