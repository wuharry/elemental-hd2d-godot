extends RefCounted
## 夜蘭轉台。胸襟和腰封共用同一組截面，鑲線沿曲面鋪設，雙手各以自己的腕座標擺姿。
const Geo := preload("res://tools/tide_mage/mesh.gd")
const SILK := Color("fcf9ff")
const SHADE := Color("c1ceec")
const VELVET := Color("0b0e28")
const INK := Color("070923")
const BOOT := Color("25263e")
const BLUE := Color("175ab6")
const DEEP := Color("15317b")
const WAVE := Color("30d5ff")
const COLD := Color("8ffbff")
const SILVER := Color("bbd4ee")
const BRASS := Color("857294")
const METAL := Color("acbdd1")
const SKIN := Color("ffe1d2")
const ROSY := Color("f3c4b4")
const HIP := [
	Vector4(-.084,.118,.075,-.012),Vector4(-.053,.162,.103,-.015),Vector4(0,.177,.12,-.016),
	Vector4(.05,.166,.113,-.014),Vector4(.107,.144,.104,-.006),Vector4(.18,.117,.091,0.),
	Vector4(.224,.119,.093,0.),Vector4(.285,.137,.098,.002),Vector4(.316,.148,.110,.012),
	Vector4(.350,.156,.126,.024),Vector4(.384,.16,.132,.024),Vector4(.425,.164,.117,.019),
	Vector4(.465,.185,.095,.007),Vector4(.492,.19,.086,0.),Vector4(.516,.158,.076,-.004),
	Vector4(.533,.10,.063,-.004),Vector4(.56,.054,.051,-.003),Vector4(.605,.045,.044,-.002),
	Vector4(.617,.041,.041,-.002),Vector4(.632,.039,.040,-.002),Vector4(.640,.0378,.040,-.001),
	Vector4(.644,.037,.0405,-.0005),Vector4(.646,.0366,.041,.000),Vector4(.648,.0362,.042,.001),
	Vector4(.649,.036,.043,.002),Vector4(.652,.0355,.044,.003),Vector4(.659,.0355,.0445,.0035),
	Vector4(.669,.039,.046,.004),Vector4(.706,.045,.054,.010)
]
var meshes := {}


func _part(socket: Node3D, kind: String = "cloth") -> Geo:
	if not meshes.has(socket):
		meshes[socket] = {}
	if not meshes[socket].has(kind):
		meshes[socket][kind] = Geo.new(socket,kind)
	return meshes[socket][kind]


func _cross(v: Vector3, x: Vector3, y: Vector3) -> Array:
	return [v+y,v+x,v-y,v-x,v+y]


func _stone(g: Geo, at: Vector3, x: Vector3, y: Vector3, n: Vector3, tint: Color) -> void:
	var p := _cross(at,x,y)
	for i in 4:
		g.tri(p[i+1],p[i],at+n,tint.lerp(Color.WHITE,[.04,.18,.64,.09][i]))


func _surface(a: float, h: float, lift := .0) -> Vector3:
	var k := 0
	while k<HIP.size()-2 and HIP[k+1].x<h: k += 1
	var r: Vector4 = HIP[k].lerp(HIP[k+1],inverse_lerp(HIP[k].x,HIP[k+1].x,h))
	var shaping := exp(-pow((h-.375)/.077,2.))*maxf(0.,cos(a))
	var drape := .024*exp(-pow((absf(a)-.56)/.45,2.))-.008*exp(-pow(a/.15,2.))
	return Vector3((r.y+lift)*sin(a),h,r.w+(r.z+lift)*cos(a)+shaping*drape)


# 頸帶繞過側面，領結與菱形扣一起斜向耳下。
func _neck_ribbon(g: Geo, metal: Geo, gem: Geo) -> void:
	var pivot := Vector3(.043,.604,.045)
	var side := Vector3(.73,0,-.68)
	var forward := Vector3(.68,0,.73)
	var height := Vector3.UP
	for s: float in [-1.,1.]:
		var rows := []
		var tints := []
		for i in 28:
			var t := i/27.
			var row := []
			var colors := []
			for j in 19:
				var u := j/9.-1.
				var bulge := .009*sin(PI*t)-.017*t*t
				var crease := .006*exp(-pow((u+.24*s)*3.,2.))*sin(PI*t)
				var w := (.008+.017*t)*u+.003*s*t
				row.append(pivot+side*s*t*(.046+.008*(1.-u*u))+height*w+forward*(bulge-crease))
				var tone := Color("191339").lerp(Color("354292"),.2+.74*sin(PI*t))
				tone = tone.lerp(Color("3966ad"),smoothstep(.01,.31,s*u)*(1.-smoothstep(.7,.96,s*u)))
				colors.append(tone.lerp(DEEP,.65*absf(u)+.22*crease/.006))
			rows.append(row)
			tints.append(colors)
		g.grid(rows,tints)
		for edge in [0,18]:
			var line := []
			for row in rows: line.append(row[edge])
			g.tube(line,.00125,INK,6)
	var center := pivot+forward*.009
	var w := side*.014
	var h := height*.021
	metal.tube(_cross(center,w*1.24,h*1.24),.0023,INK,8)
	metal.tube(_cross(center,w,h),.0025,SILVER,8)
	_stone(gem,center,w*.86,h*.86,forward*.008,Color("366889"))
	metal.tube(_cross(center+forward*.006,w*.66,h*.66),.00115,SILVER,6)
	_stone(gem,center+forward*.006,w*.57,h*.57,forward*.005,Color("1d3768"))


func _bodice(body: Node3D) -> void:
	var g := _part(body)
	var m := _part(body,"metal")
	var gem := _part(body,"jewel")
	var rows := []
	var colors := []
	for k in 162:
		var h := lerpf(-.084,.705,k/161.)
		if h>.60: break
		var row := []
		var paint := []
		for i in 181:
			var a := TAU*(i/180.-.5)
			var x := absf(a)
			var tint := SKIN
			if h < .113:
				tint = BOOT if h<.097 else INK
			elif h < .29:
				tint = VELVET if x<.57 else (SILVER if a>0 and h>.21 else DEEP)
				if h < .128+.049*sin(a): tint = Color("685673")
				if h < .122: tint = VELVET
			elif h < .537:
				if x<1.45-maxf(0.,h-.39)*6.32 or h<.369:
					tint = VELVET
					if h<.345-.034*x:
						tint = DEEP if x>.54 else INK
					elif x<.64 and h>.440+.112*x:
						tint = SKIN
					elif x>.25 and h<.489-.039*absf(x-.59):
						# 緞面亮帶在左右裁片沿對角漸變，腋側及下圍轉深。
						var lit := smoothstep(.297,.43,h)*(1.-smoothstep(.71,1.39,x))
						var band := exp(-pow((x-.50-.84*(h-.39))/.259,2.))
						var gleam := exp(-pow((h-.408-.060*(x-.5))/.021,2.))
						tint = Color("132759").lerp(Color("009ac8"),.86*lit+.23*band)
						tint = tint.lerp(Color("6cdefc"),.34*gleam*band)
						tint *= .969+.031*cos(x*121.+h*360.)
			row.append(_surface(a,h))
			paint.append(tint)
		rows.append(row)
		colors.append(paint)
	g.grid(rows,colors)
	# 在頸環裡接回身體。喉部沿實際截面建模，使用和臉部相近的細描邊。
	var neck := Geo.new(body,"skin")
	var neck_rows := []
	var neck_colors := []
	for section: Vector4 in HIP:
		if section.x<.56: continue
		var row := []
		var tints := []
		for k in 65:
			var a := TAU*k/64.
			var shadow := smoothstep(.618,.650,section.x+.009*cos(a+.64))
			row.append(_surface(a,section.x))
			tints.append(SKIN.lerp(Color("e09c98"),shadow))
		neck_rows.append(row)
		neck_colors.append(tints)
	neck.grid(neck_rows,neck_colors)
	neck.finish_with_outline(.35,Color("a95b60"))
	# 絲帶在胸前交疊，中央留出水滴墜飾。
	for side: float in [-1.,1.]:
		for line in [
			[[.0,.155],[.299,.242],[.358,.31],[.33,.381],[.249,.46],[.49,.535]],
			[[.01,.331],[.4,.351],[.69,.389],[.93,.432],[.92,.44],[.72,.445],[.65,.426],[.75,.425]],
			[[.0,.372],[.33,.448],[.58,.474],[.97,.433],[1.13,.394],[1.19,.37]],
			[[.135,.337],[.59,.321],[1.23,.286],[1.5,.29]],
		]:
			var path := []
			for i in line.size()-1:
				for step in 7:
					var a := lerpf(line[i][0],line[i+1][0],step/7.)
					var h := lerpf(line[i][1],line[i+1][1],step/7.)
					path.append(_surface(side*a,h,.002))
			m.tube(path,.0019,SILVER)
		# 衣領縫線循前片邊緣，避免浮在鎖骨前。
		var strap := []
		var binding := []
		for k in 36:
			var t := k/35.
			var h := lerpf(.44,.537,t)
			var edge := minf((h-.44)/.112,.615)
			var u := lerpf(edge,.85+.14*sin(PI*t),smoothstep(.72,1.,t))
			var layer := []
			for i in 7:
				var a := side*u + lerpf(-.113,.113,i/6.)
				layer.append(_surface(a,h,.003))
			binding.append(layer)
			strap.append(_surface(side*u,h,.005))
		g.grid(binding,VELVET)
		m.tube(strap,.0018,SILVER)
		var piping := []
		for k in 26:
			var h := .352+.005*k
			piping.append(_surface(side*(1.45-maxf(0.,h-.39)*6.32),h,.002))
		g.tube(piping,.0044,INK)
	# 頸環及鏤空胸飾
	g.loft([Vector4(.522,.092,.067,-.001),Vector4(.541,.073,.063,0),Vector4(.555,.064,.060,0),Vector4(.628,.05,.047,-.001)],[INK,DEEP,Color("2a4480"),Color("21224e")],40)
	for p: Vector3 in [Vector3(.536,.078,.064),Vector3(.627,.051,.047)]:
		var path := []
		for k in 49:
			var a := TAU*k/48.
			path.append(Vector3(p.y*sin(a),p.x,p.z*cos(a)))
		m.tube(path,.0032,SILVER)
	_neck_ribbon(g,m,gem)
	for p: Vector3 in [Vector3(.437,.023,.144),Vector3(.319,.013,.125),Vector3(.165,.019,.106)]:
		var center := Vector3(0,p.x,p.z)
		var x := Vector3.RIGHT*p.y
		var y := (Vector3.UP-Vector3.BACK*(.61 if p.x==.437 else .0))*p.y*1.55
		m.tube(_cross(center,x*1.24,y*1.24),.0021,VELVET)
		m.tube(_cross(center,x,y),.0033,SILVER)
		_stone(gem,center,x*.87,y*.87,Vector3.BACK*.011,Color("2d5d89") if p.x>.45 else BLUE)
		m.tube(_cross(center+Vector3.BACK*.007,x*.57,y*.57),.0012,SILVER)
		_stone(gem,center+Vector3.BACK*.009,x*.45,y*.45,Vector3.BACK*.006,WAVE if p.x>.40 else DEEP)
	for s: float in [-1.,1.]:
		var band := []
		for i in 18:
			var t := i/17.
			band.append(_surface(s*(.114+.113*sin(PI*t)),.54-.074*t,.009))
		m.tube(band,.0031,VELVET)
		# 珠光窄邊
		var line := []
		for i in 23:
			var h := .526-i*.004
			var a := (.487+.19*sin(PI*i/22.))*s
			line.append(_surface(a,h,.005))
		m.tube(line,.002,SILVER)
	# 不對稱前襬與後襬
	for back in [false,true]:
		var panel := []
		var paint := []
		for k in 31:
			var t := k/30.
			var line := []
			var hues := []
			for i in 33:
				var u := (i-16.)/16.
				var h := lerpf(.188+.043*absf(u),(-.219+.146*absf(u) if back else -.135-.058*u),t)
				var w := .084+.026*t+(.121*t if back else 0.)
				var z := .105+.054*t-.033*u*u+.009*sin(u*6.+.5)*t
				if back: z+=.098*t
				line.append(Vector3(u*w,h,-z if back else z))
				var stripe := .5+.5*cos(u*8.4+t*2.7)
				var c := Color("11153d").lerp(Color("185398"),.18+.69*stripe)
				c = c.lerp(Color("18b6d9"),(.84-.24*u)*exp(-pow((t-.296+.14*u)/.28,2.)))
				if i in [0,32] or k==30: c = SILVER
				elif k>25: c = INK if k==26 else VELVET
				elif absf(u)<.18*(1.-t): c = VELVET
				hues.append(c)
			panel.push_front(line)
			paint.push_front(hues)
		if back:
			panel.reverse()
			paint.reverse()
		g.grid(panel,paint)
		if back: continue
		# 每粒珠光落在襬面原有的頂點上，襬形變化時依舊貼合。
		var speck := _part(body,"iris")
		for index in 78:
			var u := 2+posmod(index*17+int(21.*sin(index*14.8)),29)
			var v := 15+posmod(index+int(8.*cos(index*4.9)),13)
			if abs(u-16)<4: continue
			var at: Vector3 = panel[v][u]+Vector3.BACK*.0015
			var size := .00048+.00040*absf(sin(index*.31))
			var tint := Color("36bddd").lerp(COLD,.4+.31*cos(index*3.))
			_stone(speck,at,Vector3.RIGHT*size,Vector3.UP*size*1.53,Vector3.BACK*.0006,tint)
	for s: float in [-1.,1.]:
		m.tube([Vector3(.039*s,.201,.117),Vector3(0,.166,.123),Vector3(.014*s,.135,.132),Vector3(0,.035,.152)],[.002,.004,.004,.0004],SILVER)
		# 腰鏈逐節接到側腰寶石。
		for k in range(2,23):
			var u := k/22.
			var v := _surface(s*(.489+1.40*u),.068-.038*sin(PI*u)+.028*u,.013)
			m.ellipsoid(v,Vector3.ONE*.0033,SILVER,8,5)
		var belt := []
		for i in 33: belt.append(_surface(s*(.54+i*.064),.067+.037*sin(i*.082),.004))
		m.tube(belt,.005,METAL)
		var v := Vector3(.165*s,.096,.036)
		gem.ellipsoid(v,Vector3(.019,.038,.034),BLUE)
		m.tube(_cross(v,Vector3.BACK*.04,Vector3.UP*.046),.005,METAL)
		for k in 8:
			var a := TAU*k/8.
			var v1 := Vector3(0.,sin(a),cos(a))
			_stone(m,v+v1*.035+Vector3.RIGHT*.008*s,v1*.009,Vector3.RIGHT.cross(v1)*.009,Vector3.RIGHT*.007*s,METAL)
		var outer := v+Vector3(.018*s,0,.0)
		m.tube(_cross(outer,Vector3.BACK*.023,Vector3.UP*.027),.002,SILVER)
		_stone(gem,outer,Vector3.BACK*.015,Vector3.UP*.021,Vector3.RIGHT*.006*s,WAVE)
		for k in 2:
			var hinge := v+Vector3(.004*s,-.025,-k*.022)
			var end := hinge+Vector3((.03+.014*k)*s,-.111+.034*k,-.058)
			g.tube([hinge,end],[.009,.014],VELVET)
			m.tube([hinge,end],[.001,.0015],METAL)
			m.tube(_cross(end,Vector3.BACK*.009,Vector3.UP*.015),.003,METAL)


func _boots(j: Dictionary, s: float, d: String) -> void:
	var thigh: Node3D = j["thigh"+d]
	var shin: Node3D = j["shin"+d]
	var ankle: Node3D = j["foot"+d]
	thigh.rotation = Vector3(-.114 if s<0 else .032,0,.041*s)
	shin.rotation = Vector3(.113 if s<0 else 0.,0,-.050*s)
	ankle.rotation = Vector3(.001 if s<0 else -.032,.183*s,.009*s)
	# 各腿段採用縱向色帶，讓絲襪有狹長的霧狀反光。
	var g := _part(thigh)
	var m := _part(thigh,"metal")
	var points := [
		Vector4(-.493,.012,.012,.0),Vector4(-.486,.044,.044,0.),
		Vector4(-.46,.058,.059,0.),Vector4(-.416,.057,.063,-.003),
		Vector4(-.366,.063,.071,-.006),Vector4(-.277,.08,.084,-.01),
		Vector4(-.178,.089,.096,-.012),Vector4(-.081,.093,.105,-.013),
		Vector4(-.018,.089,.111,-.017),Vector4(.022,.078,.091,-.018),
		Vector4(.046,.061,.071,-.014)
	]
	var ink := []
	for r: Vector4 in points:
		var line := []
		for i in 41:
			var a := TAU*i/40.
			var gloss := exp(-pow((sin(a)-.08*s)/.19,2.))
			var tint := BOOT.lerp(Color("656885"),.33*gloss)
			if r.x>-.163: tint = Color("665067").lerp(Color("a48390"),.35*gloss)
			line.append(tint)
		ink.append(line)
	g.loft(points,ink,40)
	# 襪面菱網與交疊斜帶
	var lace := _part(thigh,"ink")
	for k in 15:
		for turn: float in [-1.,1.]:
			var thread := []
			for i in 14:
				var h := -.046-i*.007
				var a := TAU*k/15.+i*.078*turn
				var x := lerpf(.0938,.09,smoothstep(.085,.148,-h))
				var r := .1065+.004*(1.-smoothstep(.03,.081,-h))-.006*smoothstep(.08,.14,-h)
				var p := Vector3(x*sin(a),h,-.013+r*cos(a))
				if h<-.09-.045*sin(a): break
				thread.append(p)
			if thread.size()>1: lace.tube(thread,.00082,Color("312844"),5)
	for band in 2:
		var trim := []
		for offset in [-.024,-.017,.017,.024]:
			var line := []
			for k in 49:
				var a := TAU*k/48.
				var x := sin(a)
				var y: float = -.127-.066*band-.045*x+offset
				var radius := .093-.086*maxf(0.,-.165-y)
				line.append(Vector3((radius+.002)*x,y,-.013+(radius+.014)*cos(a)))
			trim.append(line)
		g.grid(trim,[BRASS,INK,BOOT,INK])
	var up := Vector3.UP
	var f := Vector3.BACK
	var out := Vector3.RIGHT*s
	var seal := Vector3(.096*s,-.133,-.012)
	m.tube(_cross(seal,f*.062,up*.071),.007,SILVER)
	_stone(m,seal+out*.005,f*.047,up*.055,out*.009,BLUE)
	_stone(m,seal+out*.016,f*.027,up*.031,out*.008,METAL)
	var leg := [Vector3(.10*s,-.20,-.019),Vector3(.086*s,-.28,-.01),Vector3(.067*s,-.40,-.008)]
	if s>0:
		g.tri(leg[0]+f*.054, leg[0]-f*.054,leg[2],SILK)
		for sign_z: float in [-1.,1.]:
			m.tube([leg[0]+f*sign_z*.055,leg[1]+f*sign_z*.036,leg[2]],.004,BRASS)
		m.tube([leg[0],leg[2]],[.005,.001],METAL)
		var crest: Vector3 = leg[0]+out*.001+Vector3.DOWN*.032
		m.tube(_cross(crest,f*.025,up*.021),.0031,BRASS)
		_stone(m,crest,f*.013,up*.011,out*.002,BLUE)
	else:
		m.tube(leg,[.008,.004,.002],METAL)
		for k in 9:
			var p: Vector3 = leg[0].lerp(leg[2],.125*k)
			m.ellipsoid(p+out*.004+f*.022,Vector3.ONE*.003,SILVER,7,5)
	m.tube(_cross(leg[2],f*.014,up*.019),.003,SILVER)
	g = _part(shin)
	m = _part(shin,"metal")
	ink = []
	points = [
		Vector4(-.49,.028,.032,-.003),Vector4(-.454,.034,.036,0.),Vector4(-.4,.032,.035,-.002),
		Vector4(-.33,.036,.041,-.006),Vector4(-.24,.047,.054,-.011),Vector4(-.166,.055,.065,-.018),
		Vector4(-.115,.056,.067,-.017),Vector4(-.075,.052,.059,-.009),Vector4(-.025,.053,.053,0.),
		Vector4(.005,.056,.054,.001),Vector4(.026,.038,.044,0.)]
	var seam := []
	for r: Vector4 in points:
		var line := []
		seam.append(Vector3(s*r.y,r.x,r.w))
		for i in 41:
			var a := TAU*i/40.
			var gloss := exp(-pow((sin(a)+.049*s)/.24,2.))
			line.append(BOOT.lerp(Color("686e95"),.461*gloss))
		ink.append(line)
	g.loft(points,ink,40)
	m.tube(seam,.0022,BRASS)
	for i in [2,4,6]:
		_stone(m,seam[i],f*.011,up*.018,out*.005,SILVER)
	_stone(m,Vector3(0,-.397,.034),Vector3.RIGHT*.009,up*.019,f*.006,WAVE)
	# 以鞋跟到鞋尖的多個截面塑形，分開鞋底與鞋面。
	g = _part(ankle)
	m = _part(ankle,"metal")
	var heel := Vector3(0,-.026,-.032)
	var layers := []
	var paint := []
	var edge := []
	for p: Vector4 in [
		Vector4(-.052,-.024,.016,.015),Vector4(-.045,-.016,.032,.030),
		Vector4(-.021,-.021,.04,.034),Vector4(.006,-.028,.039,.038),
		Vector4(.029,-.041,.035,.034),Vector4(.058,-.065,.037,.034),
		Vector4(.084,-.09,.044,.027),Vector4(.114,-.095,.046,.022),
		Vector4(.142,-.099,.034,.018),Vector4(.158,-.101,.012,.012),Vector4(.16,-.101,.001,.001)]:
		var row := []
		var hue := []
		for i in 33:
			var a := TAU*i/32.
			row.append(Vector3(p.z*sin(a),p.y+p.w*cos(a),p.x))
			var tint := DEEP if p.x<0. else VELVET
			if cos(a)<-.66: tint = INK
			elif p.x>.12: tint = SILVER
			hue.append(tint)
		edge.append(row[12])
		layers.append(row)
		paint.append(hue)
	g.grid(layers,paint)
	g.tube([Vector3(0,-.117,-.034),heel],[.006,.019],INK,14)
	for sign_x: float in [-1.,1.]:
		var path := []
		for p: Vector3 in edge: path.append(Vector3(p.x*1.17*sign_x,p.y,p.z))
		m.tube(path,.003,METAL)
		m.tube([Vector3(0,-.056,.079),Vector3(.041*sign_x,-.034,.018),Vector3(.033*sign_x,.009,-.019),heel],.004,METAL)
	m.tube(_cross(Vector3(0,-.052,.080),Vector3.RIGHT*.020,Vector3(0,.022,-.023)),.004,METAL)


func _pose(arm: Node3D, fore: Node3D, hand: Node3D, target: Vector3, pole: Vector3, wrist: Basis) -> void:
	var delta := target-arm.position
	var axis := delta.normalized()
	var distance := delta.length()
	var lateral := (.301*.301-.28*.28+distance*distance)/(2.*distance)
	var elbow := axis*lateral+pole.slide(axis).normalized()*sqrt(maxf(0.,.301*.301-lateral*lateral))
	arm.basis = Basis(Quaternion(Vector3.DOWN,elbow.normalized()))
	fore.basis = arm.basis.inverse()*Basis(Quaternion(Vector3.DOWN,(delta-elbow).normalized()))
	hand.basis = (arm.basis*fore.basis).inverse()*wrist


func _hands(hand: Node3D, lifted: bool) -> void:
	var g := _part(hand,"skin" if not lifted else "cloth")
	var tint := VELVET if lifted else SKIN
	var tip := INK if lifted else ROSY
	g.loft([Vector4(-.092,.017,.011,-.002),Vector4(-.081,.033,.014,0),Vector4(-.065,.037,.018,0),Vector4(-.036,.034,.023,0),Vector4(0,.024,.02,0),Vector4(.01,.019,.014,0)],tint)
	for i in 4:
		var x := (i-1.5)*.0168
		var length: float = [.074,.081,.069,.053][i]
		var curl: float = [.48,.83,1.17,1.38][i] if lifted else [.85,.95,1.12,1.19][i]
		var ext := Vector3(x,-.078,.001)
		var mid := ext+Vector3(x*(.27 if lifted else .14),-length*.46,.006)
		var distal := mid+Vector3(x*.03,-length*.33*cos(curl),length*.33*sin(curl))
		var end := distal+Vector3(0.,-length*.21*cos(1.29*curl),length*.21*sin(1.29*curl))
		var scale := .78 if i==3 else .91
		var path := []
		var hue := []
		var widths := []
		for k in 16:
			var t := k/15.
			path.append(ext.bezier_interpolate(mid,distal,end,t))
			var ridge := exp(-pow((t-.42)/.092,2.))+.64*exp(-pow((t-.73)/.061,2.))
			widths.append(scale*(.0094-.0033*t+.0006*ridge)*(1.-smoothstep(.879,1.008,t))+.0002)
			var base := tint.lerp(tip,t)
			hue.append(base.lerp(Color("335492") if lifted else SILK,.25*ridge))
		g.tube(path,widths,hue,12)
	var sign_x := -1.
	var root := Vector3(.019*sign_x,-.031,.005)
	if lifted:
		g.tube([root,Vector3(-.041,-.047,.009),Vector3(-.057,-.058,.014),Vector3(-.065,-.073,.017),Vector3(-.067,-.091,.018),Vector3(-.066,-.096,.019)],[.016,.014,.011,.010,.007,.0004],tint,12)
	else:
		g.tube([root,Vector3(-.043,-.054,.011),Vector3(-.053,-.073,.022),Vector3(-.051,-.101,.042)],[.016,.014,.011,.004],tint,12)
	if not lifted:
		var m := _part(hand,"metal")
		var glove := _part(hand)
		glove.loft([Vector4(-.087,.03,.016,0),Vector4(-.074,.038,.023,0),Vector4(-.042,.04,.026,0),Vector4(-.01,.034,.028,0),Vector4(.01,.036,.031,0)],VELVET)
		var p := Vector3(0,-.044,.028)
		m.tube(_cross(p,Vector3.RIGHT*.028,Vector3.UP*.031),.003,SILVER)
		_stone(m,p,Vector3.RIGHT*.019,Vector3.UP*.023,Vector3.BACK*.009,DEEP)
		_stone(m,p+Vector3.BACK*.008,Vector3.RIGHT*.008,Vector3.UP*.01,Vector3.BACK*.004,COLD)
		glove.tube([root,Vector3(.044*sign_x,-.056,.013)],[.019,.017],VELVET)


func _arms(j: Dictionary, s: float, d: String) -> void:
	var arm: Node3D = j["arm"+d]
	var fore: Node3D = j["fore"+d]
	var hand: Node3D = j["hand"+d]
	var lifted := s<0.
	if lifted:
		_pose(arm,fore,hand,Vector3(-.152,.278,.341),Vector3(-.21,-1.,-.23),Basis.from_euler(Vector3(-.11,-.356,3.119)))
	else:
		_pose(arm,fore,hand,Vector3(-.066,.034,.344),Vector3(.57,-1.,-.25),Basis.from_euler(Vector3(.38,-.75,-1.53)))
	var g := _part(arm,"skin")
	var m := _part(arm,"metal")
	g.loft([Vector4(-.324,.023,.02,0),Vector4(-.310,.038,.037,0),Vector4(-.278,.038,.039,0),Vector4(-.18,.044,.045,-.004),Vector4(-.092,.053,.053,-.003),Vector4(-.041,.056,.061,-.002),Vector4(.0,.06,.064,0.),Vector4(.029,.051,.055,0.),Vector4(.044,.031,.033,0.),Vector4(.049,.001,.001,0.)],SKIN,36)
	if not lifted:
		m.loft([Vector4(-.126,.048,.048,-.004),Vector4(-.123,.052,.052,-.004),Vector4(-.107,.054,.055,-.004),Vector4(-.105,.05,.05,-.004)],[BRASS,SHADE,SILVER,BRASS],40)
		for k in 10:
			var a := TAU*k/10.
			var axis := Vector3(sin(a),.0,cos(a))
			var p := Vector3(0,-.134,-.004)+axis*.050
			m.tube([p+Vector3.UP*.012,p],.0011,SHADE)
			_stone(m,p,axis.cross(Vector3.UP)*.006,Vector3.UP*.008,axis*.002,SILVER)
	else:
		g = _part(arm)
		g.loft([Vector4(-.328,.028,.027,.0),Vector4(-.301,.042,.043,0),Vector4(-.233,.045,.046,-.004),Vector4(-.17,.049,.051,-.004),Vector4(-.133,.052,.053,-.004),Vector4(-.119,.055,.056,-.003)],[INK,VELVET,Color("46455b"),Color("67586b"),INK,VELVET])
		for k in 10:
			var a := TAU*k/10.
			var d1 := Vector3(sin(a),0.,cos(a))
			var v := Vector3(0,-.128,-.003)+d1*.056
			_stone(m,v,d1.cross(Vector3.UP)*.01,Vector3.UP*.013,d1*.003,METAL)
	g = _part(fore,"cloth" if lifted else "skin")
	m = _part(fore,"metal")
	var tint := Color("1a2247") if lifted else SKIN
	g.loft([Vector4(-.293,.016,.016,0.),Vector4(-.279,.024,.022,0.),Vector4(-.23,.026,.026,0.),Vector4(-.164,.032,.033,0.),Vector4(-.095,.04,.042,0.),Vector4(-.049,.043,.045,0.),Vector4(-.016,.041,.042,0.),Vector4(.008,.037,.037,0.),Vector4(.027,.027,.026,0.),Vector4(.035,.002,.002,0.)],[VELVET if lifted else SKIN,tint,tint,tint,tint,tint,tint,tint,tint,tint])
	if lifted:
		g.loft([Vector4(-.296,.024,.024,.0),Vector4(-.264,.029,.027,0.),Vector4(-.229,.030,.031,.0),Vector4(-.21,.028,.029,0.)],VELVET)
		var ring := _part(fore,"glow")
		ring.loft([Vector4(-.245,.035,.035,0),Vector4(-.241,.051,.051,0),Vector4(-.237,.053,.053,0),Vector4(-.221,.053,.053,0),Vector4(-.217,.050,.050,0),Vector4(-.215,.034,.034,0)],[WAVE,Color("81faff"),Color("eaffff"),COLD,Color("edffff"),WAVE],48)
		for i in 7:
			var angle := TAU*i/7.
			var pt := Vector3(.072*cos(angle),-.228+.027*sin(angle*3.),.072*sin(angle))
			_stone(ring,pt,Vector3.RIGHT*.004,Vector3.UP*.008,Vector3.BACK*.005,COLD)
		var aura := OmniLight3D.new()
		fore.add_child(aura)
		aura.position = Vector3(0.,-.217,.035)
		aura.light_color = Color("0dbaff")
		aura.light_energy = 2.15
		aura.omni_range = .21
		aura.shadow_enabled = false
		_halo(fore)
	else:
		var guard := _part(fore)
		guard.ellipsoid(Vector3(0,-.28,0),Vector3(.032,.030,.031),VELVET)
		guard.loft([Vector4(-.289,.031,.029,0),Vector4(-.277,.034,.03,0),Vector4(-.198,.041,.042,0)],VELVET)
		for k in 3:
			var y := -.267+k*.027
			var r := .038+k*.0019
			m.loft([Vector4(y-.014,.022,.022,0),Vector4(y-.006,r,r,0),Vector4(y+.006,r,r,0),Vector4(y+.012,.024,.024,0)],[BRASS,VELVET,INK,BOOT],18)
			for i in 6:
				var a := TAU*i/6.
				var axis := Vector3(sin(a),.0,cos(a))
				var point := axis*(r+.001)+Vector3.UP*y
				m.tube(_cross(point,axis.cross(Vector3.UP)*.009,Vector3.UP*.011),.0017,SILVER)
				_stone(m,point,axis.cross(Vector3.UP)*.005,Vector3.UP*.006,axis*.003,DEEP)
	_hands(hand,lifted)


func _halo(fore: Node3D) -> void:
	# 讓靠近發光手環的手背與護臂吃到一層柔藍光。
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.,.28,.44,.72,1.])
	gradient.colors = PackedColorArray([Color(.12,.62,1.,.55),Color(.08,.77,1.,.48),Color(.04,.61,1.,.30),Color(.1,.44,1.,.052),Color(.04,.32,1.,0.)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(.5,.5)
	texture.fill_to = Vector2(1.,.5)
	texture.width = 128
	texture.height = 128
	var light := Sprite3D.new()
	fore.add_child(light)
	light.texture = texture
	light.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	light.position = Vector3(0,-.226,0)
	light.pixel_size = .00191
	light.no_depth_test = false
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# 肩上短披風，後幅與左右袖片分開放樣，毛領以稜形曲線收尖。
func _tuft(g: Geo, from: Vector3, bend: Vector3, to: Vector3, width: float, tint: Color) -> void:
	var strand := []
	var hue := []
	var radii := []
	for k in 11:
		var t := k*.1
		strand.append(from.bezier_interpolate(bend,bend.lerp(to,.28),to,t))
		hue.append(Color("91acd6").lerp(tint,smoothstep(.0,.47,t)))
		radii.append(width*(.54+.46*sin(t*PI))*(1.-smoothstep(.34,1.,t))+.00012)
	g.tube(strand,radii,hue,10)


func _cape(body: Node3D) -> void:
	var g := _part(body)
	var m := _part(body,"metal")
	var gem := _part(body,"jewel")
	var fur := _part(body,"ink")
	var sheet := []
	var paint := []
	for k in 25:
		var t := k/24.
		var row := []
		var colors := []
		for i in 49:
			var u := (i-24.)/24.
			var x := (.25-.062*t)*u
			var h := lerpf(.265-.088*absf(u)+.018*sin(u*PI*2.),.541-.048*u*u,t)
			var z := -.176+.108*t*t+.082*u*u+.007*sin(u*13.)
			row.append(Vector3(x,h,z))
			var tint := SILK.lerp(SHADE,.69*pow(u,2.)+.27*cos(u*13.))
			if k==0: tint = BRASS
			if k==1: tint = METAL
			colors.append(tint)
		sheet.append(row)
		paint.append(colors)
	sheet.reverse()
	paint.reverse()
	g.grid(sheet,paint)
	var lining := []
	for row in sheet:
		var inner := []
		for v: Vector3 in row: inner.append(v+Vector3(0,-.002,.007))
		lining.push_front(inner)
	g.grid(lining,VELVET)
	# 飾扣與中央羽穗
	for h: float in [.454,.351,.273]:
		var c := Vector3(0,h,-.186+.064*smoothstep(.264,.49,h))
		var a := Vector3.RIGHT*(.036 if h>.3 else .022)
		var b := Vector3.UP*(.03 if h>.3 else .042)+Vector3.BACK*.012
		m.tube(_cross(c,a,b),.005,BRASS)
		_stone(gem,c,a*.8,b*.8,Vector3.FORWARD*.009,SILVER if h>.3 else WAVE)
	for s: float in [-1.,1.]:
		for k in 3:
			var c := Vector3(s*(.03+.035*k),.358+.017*k,-.169+.009*k)
			var d := c+Vector3(.026*s,.024,.014)
			m.tube([c-Vector3(.027*s,.022,.0),c+Vector3(.017*s,.002,.0),d+Vector3(.016*s,.017,.0),c+Vector3(.0,.015,.0),c-Vector3(.027*s,.022,.0)],.004,BRASS)
		_tuft(fur,Vector3(0,.248,-.18),Vector3(.044*s,.119,-.217),Vector3(.022*s,-.007,-.247),.028,SILK)
	_tuft(fur,Vector3(0,.254,-.188),Vector3(0,.118,-.236),Vector3(0,-.077,-.248),.041,SILK)
	for side: float in [-1.,1.]:
		# 空袖懸在上臂之外，沿肩線往後向外翻。
		var path := [
			Vector3(.166*side,.493,-.009),Vector3(.214*side,.436,-.057),
			Vector3(.247*side,.367,-.086),Vector3(.271*side,.294,-.108),Vector3(.295*side,.226,-.13),
			Vector3(.304*side,.180,-.141),Vector3(.306*side,.167,-.14),Vector3(.312*side,.137,-.138),
			Vector3(.316*side,.098,-.130),Vector3(.317*side,.093,-.131)
		]
		var radius := [.049,.069,.067,.061,.057,.055,.059,.072,.081,.079]
		g.tube(path,radius,[SHADE,SHADE,SILK,SILK,Color("c2d5f0"),SILVER,BRASS,INK,VELVET,INK],28)
		g.ellipsoid(path[-1],Vector3(.079,.022,.078),INK,24,12,Vector3(.12,.0,.23*side))
		for i in 6:
			var a := TAU*i/6.
			var axis := Vector3(side*sin(a),.0,cos(a))
			var v: Vector3 = path[5]+axis*.056+Vector3.UP*.012
			_stone(m,v,Vector3.UP.cross(axis)*.009,Vector3.UP*.016,axis*.004,METAL)
		for k in 9:
			var a := TAU*k/9.
			var axis := Vector3(sin(a),0.,cos(a))
			var start: Vector3 = path[5]+axis*.045
			var finish := start+axis*.041+Vector3(.025*side,-.078-.028*sin(k*4.),.002)
			_tuft(fur,start,start+axis*.03+Vector3.DOWN*.031,finish,.027,SILK)
		var badge := Vector3(.299*side,.409,-.058)
		for k in 10:
			var a := TAU*k/10.
			var axis := Vector3(-.4*side*cos(a),cos(a),sin(a))
			var center := badge+axis*.039
			_stone(m,center,axis.cross(Vector3.RIGHT)*.012,axis*.019,Vector3.RIGHT*.007*side,SILVER)
		gem.ellipsoid(badge,Vector3(.011,.027,.027),DEEP)
		m.tube(_cross(badge+Vector3.RIGHT*.011*side,Vector3.UP*.022,Vector3.BACK*.022),.004,SILVER)
		for k in 6:
			var h := .332-.019*k
			var v := Vector3((.285+.010*k)*side,h,-.033-.01*k)
			_stone(m,v,Vector3(.005*side,.0,-.012),Vector3.UP*.011,Vector3.BACK*.003,BRASS)
			_stone(m,v+Vector3.BACK*.003,Vector3(.003*side,.0,-.008),Vector3.UP*.007,Vector3.BACK*.003,SILVER)
		# 白色衣領拱起，沿兩肩向後延伸。
		var collar := [Vector3(0,.515,-.088),Vector3(.094*side,.521,-.069),Vector3(.164*side,.514,-.028),Vector3(.225*side,.49,.002),Vector3(.253*side,.451,.012)]
		g.tube(collar,[.057,.063,.069,.061,.028],[SILK,SILK,SILK,SHADE,SHADE],22)
		for k in 11:
			var t := k/10.
			var anchor := Vector3((.01+.213*t)*side,.52-.036*t*t,-.089+.11*t*t)
			var reach := Vector3(.074*side,.086-.079*t+.039*sin(2.*k),-.021)
			var mid := anchor+Vector3(.025*side,.042,-.032)
			_tuft(fur,anchor,mid,anchor+reach,.036,SILK)
			var droop := Vector3((.025+.042*t)*side,-.083+.026*cos(k*3.64),-.027)
			_tuft(fur,anchor,anchor+Vector3(.025*side,-.012,-.052),anchor+droop,.038,SILK)
		# 領面分成內側高光、外翻尖角和肩前垂下的長毛。
		for shape in [
			[Vector3(.097,.548,.015),Vector3(.14,.59,.018),Vector3(.239,.598,.017),.027],
			[Vector3(.125,.542,.025),Vector3(.205,.591,.056),Vector3(.305,.529,.037),.042],
			[Vector3(.156,.52,.053),Vector3(.248,.554,.054),Vector3(.321,.460,.042),.046],
			[Vector3(.194,.526,.026),Vector3(.258,.489,.068),Vector3(.323,.444,.055),.042],
			[Vector3(.206,.525,.067),Vector3(.227,.466,.071),Vector3(.264,.413,.083),.028],
			[Vector3(.156,.519,.041),Vector3(.18,.474,.074),Vector3(.232,.463,.077),.032],
			[Vector3(.19,.549,.044),Vector3(.119,.526,.089),Vector3(.135,.46,.122),.032],
			[Vector3(.207,.556,.048),Vector3(.142,.553,.096),Vector3(.108,.495,.103),.028],
			[Vector3(.19,.54,.063),Vector3(.154,.493,.081),Vector3(.171,.43,.109),.025],
			[Vector3(.207,.523,.057),Vector3(.156,.467,.072),Vector3(.183,.399,.099),.020],
			[Vector3(.209,.548,.037),Vector3(.248,.53,.074),Vector3(.273,.494,.092),.021]
		]:
			var mirror := Vector3(side,1,1)
			_plume(fur,shape[0]*mirror,shape[1]*mirror,shape[2]*mirror,shape[3],side)
		_plume(fur,Vector3(.14*side,.512,-.084),Vector3(.173*side,.556,-.14),Vector3(.203*side,.598,-.148),.044,-side,true)
		_plume(fur,Vector3(.11*side,.513,-.131),Vector3(.178*side,.564,-.168),Vector3(.225*side,.526,-.155),.031,-side,true)


# 扁平稜線保留毛尖輪廓，沿弧長和寬度兩方向分色。
func _plume(g: Geo, start: Vector3, bend: Vector3, tip: Vector3, width: float, side: float, reverse := false) -> void:
	var rows := []
	var hues := []
	var shade := Color("78a5cf")
	for k in 17:
		var t := k/16.
		var a := start.lerp(bend,t)
		var b := bend.lerp(tip,t)
		var at := a.lerp(b,t)
		var tangent := (b-a).normalized()
		var axis := tangent.cross(Vector3.FORWARD if reverse else Vector3.BACK).normalized()
		var normal := axis.cross(tangent)
		var span := width*(.54+.48*sin(PI*t))*(1.-smoothstep(.27,1.04,t))
		var row := []
		var hue := []
		for i in 17:
			var angle := TAU*i/16.
			var u := sin(angle)
			var v := cos(angle)
			var ridge := v*(.68+.32*absf(v))*(1.-.13*side*u)
			row.append(at+span*(axis*u+normal*ridge*.58))
			var hi := .13+.86*smoothstep(.31,.51,ridge+.22*u*side)
			hi *= 1.-.6*smoothstep(.77,1.,t)
			var lock := 1.-smoothstep(.023,.085,absf(u*side-.64+.35*t))
			hue.append(shade.lerp(SILK,hi).lerp(Color("fcfdff"),lock*.62))
		rows.append(row)
		hues.append(hue)
	g.grid(rows,hues)


func build(j: Dictionary) -> void:
	_bodice(j.body)
	_cape(j.body)
	for s: float in [-1.,1.]:
		var suffix := "_r" if s<0 else "_l"
		_boots(j,s,suffix)
		_arms(j,s,suffix)
	for node in meshes:
		for material in meshes[node]:
			meshes[node][material].finish()
	meshes.clear()
