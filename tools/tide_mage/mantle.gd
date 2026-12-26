extends RefCounted
## 雲汐禮裙。胸口、短襬、披片和袖子共用菱形切面和海潮紋。
## 掛點由 hero.gd 依骨長調整；每條後披片獨立受起步、翻滾與施法帶動。
const Geo := preload("res://tools/tide_mage/mesh.gd")
const INK := Color("222440")
const NIGHT := Color("313760")
const BLUE := Color("357592")
const SEA := Color("53b7bc")
const MINT := Color("76dace")
const ICE := Color("b8ebec")
const PEARL := Color("fffaea")
const MIST := Color("e4e2f6")
const LILAC := Color("b5b5d7")
const DUSK := Color("827fb4")
const GOLD := Color("dea353")
const SUN := Color("ffecad")
const BRONZE := Color("935039")
const SKIN := Color("f8d6c2")

var streamers: Array[Node3D] = []
var fins: Array[Node3D] = []
var cuffs: Array[Node3D] = []
var pleats := Node3D.new()


func build(j: Dictionary) -> void:
	_bodice(j.chest)
	j.skirt.add_child(pleats)
	_skirt(pleats)
	_waist(j.body)
	for side: int in [-1,1]:
		var suffix := "_r" if side < 0 else "_l"
		_sleeve(j["arm"+suffix],j["fore"+suffix],side)
		_glove(j["hand"+suffix],side)
		_coattail(j.skirt,side)
		_cravat(j.body,side)


func sway(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	var gather := smoothstep(.025,.20,roll)*(1.-smoothstep(.80,.968,roll))
	# 收膝時，短襬隨大腿抬起。長披片保留在原本的腰線上。
	pleats.rotation.x = -.61*gather
	pleats.scale = Vector3(1.,1.-.15*gather,1.-.07*gather)
	var cast_wave := sin(PI*cast)
	var release := smoothstep(.39,.58,cast)*(1.-smoothstep(.65,1.,cast))
	for i in streamers.size():
		var side := 2.*i-1.
		var sweep := side*sin(stride-.74)*motion
		var breeze := sin(t*2.65+i*2.4)
		var lift := .38*motion+.27*cast_wave+.19*release+.13*sweep
		var fold := 1.-.63*gather
		var tail := streamers[i]
		tail.scale = Vector3(1.-.28*gather,fold,fold)
		tail.rotation = Vector3(.05+.058*breeze+lift-.39*gather,.09*sweep+.04*breeze,
			side*(.046*breeze+.12*motion+.15*release-.10*gather))
		fins[i].scale = Vector3(1.,fold,fold)
		fins[i].rotation = Vector3(.086+.082*breeze+lift*1.25-.41*gather,
			.07*sweep,side*(.063*cos(t*2.5+i)+.14*motion+.17*cast_wave))
		# 起跑時手腕翻向後方，開衩轉向杖身。收袖時維持袖管寬度。
		var draw := maxf(.16*cast_wave,.25*motion) if i==0 else 0.
		cuffs[i].scale = Vector3(1.,1.-.17*gather-draw,1.)
		cuffs[i].rotation.x = .024*breeze+.036*sweep+.032*cast_wave
		cuffs[i].rotation.y = -2.49*motion if i==0 else 0.


# 轉接徑向截面。y、x 半徑、z 半徑、z 偏移。
func _rings(g: Geo, rings: Array, colors: Variant, n := 28) -> void:
	var data := []
	for r: Array in rings:
		data.append(Vector4(r[0],r[1],r[2],r[3] if r.size()>3 else 0.))
	g.loft(data,colors,n)


func _patch(g: Geo, p: Callable, levels: Array, color: Variant, segments := 18) -> void:
	var rows := []
	for v: float in levels:
		var points := []
		for i in segments+1:
			points.append(p.call(float(i)/segments,v))
		rows.append(points)
	g.grid(rows,color)


func _seam(g: Geo, panel: Callable, start: Vector2, end: Vector2, w: float, col: Color, n := 16) -> void:
	var pts := []
	for i in n+1:
		var p := start.lerp(end,float(i)/n)
		pts.append(panel.call(p.x,p.y))
	g.tube(pts,w,col,6)


func _hem(g: Geo, panel: Callable, v: float, width: float, col: Color, steps := 24) -> void:
	_seam(g,panel,Vector2(0,v),Vector2(1,v),width,col,steps)


func _star(g: Geo, pos: Vector3, right: Vector3, up: Vector3, col: Color) -> void:
	var tips := [up,right,-up,-right]
	for i in 4:
		var a: Vector3 = tips[i]
		var b: Vector3 = tips[(i+1)%4]
		g.quad(pos,pos+a,pos+.235*(a+b),pos+b,col)


func _jewel(gold: Geo, gems: Geo, pos: Vector3, w: float, h: float, n: Vector3) -> void:
	# 凸起的金框和兩圈向內漸亮的琺瑯。任意面向可共用。
	var x := Vector3.UP.cross(n).normalized()*w
	var y := n.cross(x).normalized()*h
	var tips := [y,x,-y,-x]
	var cut := [Color("10777e"),Color("355583"),MINT,Color("c6fff3")]
	var pole := pos+n*w*.62
	for i in 4:
		var a: Vector3 = tips[i]
		var b: Vector3 = tips[(i+1)%4]
		var c := a*.74+n*w*.23
		var d := b*.74+n*w*.23
		gold.quad(pos+a,pos+b,pos+d,pos+c,GOLD if i<2 else SUN)
		gems.tri(pos+c,pos+d,pole,cut[i])
	_star(gold,pole+.001*n,x*.23,y*.25,SUN)


func _bodice(root: Node3D) -> void:
	var cloth := Geo.new(root)
	var gold := Geo.new(root,"metal")
	var gems := Geo.new(root,"jewel")
	# 全高領深色襯衣。腰封、後襬的接點藏在衣身下。
	_rings(cloth,[[-.130,.001,.001],[-.098,.124,.095],[-.026,.127,.104],
		[.051,.14,.11,.004],[.129,.164,.128,.011],[.179,.171,.132,.012],
		[.229,.178,.123,.003],[.27,.19,.103],[.302,.16,.091],[.328,.073,.071]],
		[INK,NIGHT,INK,NIGHT,NIGHT,INK,NIGHT,INK,NIGHT,INK],44)
	_rings(cloth,[[.299,.118,.091],[.321,.083,.081],[.354,.075,.069],[.359,.077,.070],[.359,.054,.051]],
		[BLUE,INK,NIGHT,INK,INK])
	_rings(gold,[[.348,.078,.071],[.355,.080,.072]],[GOLD,SUN])
	# 心形前襟由中央菱石向兩邊肩線上提，整片連至背面。
	var bust := func(u: float,v: float) -> Vector3:
		var a := (u-.5)*TAU
		var f := cos(a)
		var peak := .053*exp(-pow((absf(a)-.54)/.47,2))
		var edge := .177+.014*f+peak+.016*sin(a*4.)*sin(a)
		var y := lerpf(-.095,edge,v)
		var k := smoothstep(-.035,.143,y)
		var waist := 1.-smoothstep(-.095,-.042,y)
		var r := .133-.011*waist+.048*k+.008*smoothstep(.197,.238,y)
		var d := .11-.016*waist+.033*k-.011*smoothstep(.185,.24,y)
		var fold := .003*sin(6.*a+v*1.8)*sin(PI*v)
		return Vector3(sin(a)*(r+fold),y,f*(d+fold)+.012*k)
	_patch(cloth,bust,[0,.2,.34,.45,.63,.75,.91,.97,1],
		[DUSK,LILAC,MIST,PEARL,PEARL,PEARL,MIST,PEARL,MIST],64)
	_hem(gold,bust,.99,.0055,GOLD,64)
	for s: int in [-1,1]:
		# 兩側的弧形嵌片讓腰身保持清楚；短金線收進肩部珠扣。
		var lapel := func(u: float,v: float) -> Vector3:
			var d := .049+.042*v+.016*sin(v*PI)
			var a := s*(d+u*(.173+.145*(1.-v)))
			var p: Vector3 = bust.call(.5+a,v)
			return p*Vector3(1.043,1.,1.047)
		_patch(cloth,lapel,[0,.18,.58,.84,.94,1],[INK,NIGHT,BLUE,NIGHT,INK,BLUE],24)
		_seam(gold,lapel,Vector2(0,0),Vector2(0,1),.0045,GOLD)
		_seam(gold,lapel,Vector2(.068,.18),Vector2(.10,.88),.0028,SUN)
		var twig := [Vector3(.008*s,.187,.163),Vector3(.071*s,.202,.15),Vector3(.115*s,.249,.107),
			Vector3(.139*s,.292,.08),Vector3(.15*s,.307,.047)]
		gold.tube(twig,[.005,.007,.006,.004,.001],GOLD,7)
		gold.tube([twig[1],Vector3(.096*s,.177,.145),Vector3(.145*s,.117,.095)],
			[.002,.0045,.001],GOLD,6)
		var petal := func(u: float,v: float) -> Vector3:
			var x := .024+.105*v
			var width := .037*sin(v*PI)
			return Vector3(s*(x+width*(u-.5)),.246+.069*v+width*(.5-u),.139-.067*v+.01*sin(u*PI))
		_patch(cloth,petal,[0,.24,.62,.84,1],[SEA,ICE,PEARL,ICE,LILAC],5)
	gold.tube([Vector3(0,.33,.088),Vector3(0,.279,.132),Vector3(0,.184,.16)],[.003,.006,.002],GOLD)
	_star(gold,Vector3(0,.208,.163),Vector3(.071,0,0),Vector3.UP*.11,GOLD)
	_jewel(gold,gems,Vector3(0,.211,.171),.041,.065,Vector3.BACK)
	_jewel(gold,gems,Vector3(0,.095,.15),.012,.029,Vector3.BACK)
	_jewel(gold,gems,Vector3(0,.241,-.127),.031,.043,Vector3.FORWARD)
	cloth.finish()
	gold.finish()
	gems.finish()


func _waist(root: Node3D) -> void:
	var cloth := Geo.new(root)
	var gold := Geo.new(root,"metal")
	var gems := Geo.new(root,"jewel")
	var sash := func(u: float,v: float) -> Vector3:
		var a := TAU*u
		var r := .181-.026*v
		return Vector3(r*sin(a),.11+.083*v-.017*cos(2.*a)+.009*sin(a),r*.842*cos(a))
	_patch(cloth,sash,[0,.11,.22,.64,.83,1],[INK,BLUE,SEA,BLUE,NIGHT,INK],48)
	_hem(gold,sash,.015,.005,GOLD,48)
	_hem(gold,sash,.933,.0035,SUN,48)
	for s: int in [-1,1]:
		var ribbon := func(u: float,v: float) -> Vector3:
			var a := s*(.095+v*1.53)
			var r := .184-.015*v
			return Vector3(r*sin(a),.121+.038*v+.038*u-.034*sin(v*PI),r*.861*cos(a))
		_patch(cloth,ribbon,[0,.07,.23,.49,.72,1],[GOLD,BLUE,INK,NIGHT,BLUE,GOLD],4)
		_seam(gold,ribbon,Vector2(0,0),Vector2(0,1),.004,GOLD)
		_seam(gold,ribbon,Vector2(1,0),Vector2(1,1),.0028,SUN)
	_star(gold,Vector3(0,.131,.163),Vector3(.071,0,0),Vector3.UP*.072,GOLD)
	_jewel(gold,gems,Vector3(0,.129,.171),.036,.057,Vector3.BACK)
	_jewel(gold,gems,Vector3(0,.134,-.175),.036,.062,Vector3.FORWARD)
	cloth.finish()
	gold.finish()
	gems.finish()


func _skirt(root: Node3D) -> void:
	var cloth := Geo.new(root)
	var gold := Geo.new(root,"metal")
	var underskirt := func(u: float, v: float) -> Vector3:
		var a := TAU*u
		var drape := pow(1.-v,1.54)
		var r := .135+drape*(.157+.015*cos(a*14.))
		var hem := -.211+.030*cos(a)+.011*cos(a*14.)
		return Vector3(r*sin(a),lerpf(hem,.151,v),.874*r*cos(a))
	_patch(cloth,underskirt,[0,.033,.067,.081,.19,.31,.59,.82,1],
		[INK,NIGHT,SEA,BLUE,NIGHT,INK,NIGHT,INK,INK],112)
	_hem(gold,underskirt,.055,.0028,GOLD,112)
	# 七瓣覆片以中線為基準彎曲，兩側長短不一。
	for i in range(-3,4):
		var angle := i*TAU/7.
		var petal := func(u: float,v: float) -> Vector3:
			var p := u*2.-1.
			var a := angle + p*(.426+.020*v) + .075*(1.-v)
			var hem := -.134-.068*pow(absf(cos(angle*.88)),2)+.062*absf(p)+.032*sin(angle)
			var r := .16+(.187-.013*p*p+.007*cos(PI*p))*pow(1.-v,1.28)
			return Vector3(r*sin(a),lerpf(hem,.117,v),r*.865*cos(a))
		var side := absi(i) == 2
		var paint := [INK,BLUE,BLUE,SEA,ICE,MIST,PEARL,MIST,LILAC] if not side else [
			INK,BLUE,SEA,BLUE,NIGHT,NIGHT,INK,BLUE,INK]
		_patch(cloth,petal,[0,.02,.058,.082,.14,.26,.48,.77,1],paint,22)
		_hem(gold,petal,.024,.0038,GOLD,18)
		var p: Vector3 = petal.call(.5,.28)
		var axis := Vector3(cos(angle),0,-sin(angle))
		var out := Vector3(sin(angle),0,cos(angle))
		var up := Vector3.UP-out*.57
		_star(gold,p+out*.007,axis*.021,up*.036,SUN if side else GOLD)
		for s in [-1,1]:
			_seam(gold,petal,Vector2(.5+s*.05,.196),Vector2(.5+s*.38,.11),.0027,GOLD,8)
	cloth.finish()
	gold.finish()

func _coattail(parent: Node3D, s: int) -> void:
	var root := Node3D.new()
	parent.add_child(root)
	streamers.append(root)
	root.position = Vector3(s*.069,.117,-.106)
	var cloth := Geo.new(root)
	var trim := Geo.new(root,"metal")
	var gems := Geo.new(root,"jewel")
	var panel := func(u: float,v: float) -> Vector3:
		var t := 1.-v
		var across := 2.*u-1.
		var tip := .70+.063*s+.081*sin(u*PI)-.072*across
		var outward := sin(t*1.98)*.276+.018*t+.042*sin(t*5.)
		var width := .068+.121*sin(t*2.18)-.031*cos(t*4.0)
		var x := outward+across*width
		var wave := .023*cos(u*PI*3.+t*1.65)*t
		var z := -.030-.245*sin(t*1.78)-.065*t+.104*t*across+wave
		return Vector3(s*x,-tip*t,z)
	_patch(cloth,panel,[0,.027,.043,.068,.12,.172,.26,.33,.40,.49,.62,.77,1],
		[INK,BLUE,MINT,ICE,SEA,BLUE,NIGHT,NIGHT,BLUE,SEA,ICE,MIST,LILAC],28)
	_hem(trim,panel,.023,.005,GOLD)
	_hem(trim,panel,.07,.0025,SUN)
	for u: float in [0,1]:
		_seam(trim,panel,Vector2(u,.004),Vector2(u,.98),.0045,GOLD,23)
	# 正反面都看得到星盤，讓鑲邊沿著布片的弧度走。
	for side: float in [-1,1]:
		var arc := []
		var width := []
		for i in 21:
			var u := float(i)/20.
			var p: Vector3 = panel.call(.48+side*.268*sin(u*PI),.109+.375*u)
			arc.append(p)
			width.append(.002+sin(u*PI)*.0041)
		trim.tube(arc,width,GOLD,6)
		_seam(trim,panel,Vector2(.48,.22),Vector2(.48+side*.38,.41),.004,SUN,13)
	for face: float in [-1.,1.]:
		var star := func(u: float,v: float) -> Vector3:
			var p: Vector3 = panel.call(.48+(u-.5)*.246*pow(1.-absf(v*2.-1.),2.25),.172+v*.225)
			return p+Vector3.BACK*.005*face
		_patch(trim,star,[0.,.20,.34,.42,.50,.58,.66,.80,1.],SUN,6)
	var bottom: Vector3 = panel.call(.49,0.)
	_jewel(trim,gems,bottom+Vector3.DOWN*.019,.012,.029,Vector3.FORWARD)
	cloth.finish()
	trim.finish()
	gems.finish()


func _cravat(parent: Node3D,s: int) -> void:
	# 斜腰垂下的兩條冰綃。與深色披片稍微錯開。
	var root := Node3D.new()
	parent.add_child(root)
	fins.append(root)
	root.position = Vector3(.098*s,.143,-.139)
	var cloth := Geo.new(root)
	var gold := Geo.new(root,"metal")
	var ribbon := func(u: float,v: float) -> Vector3:
		var t := 1.-v
		var width := .034+.044*t
		var reach := .691-.091*s-.104*absf(u-.35)*2.
		var x := -.068+.042*t+sin(t*1.78)*.045+(2.*u-1.)*width
		return Vector3(x*s,-reach*t,-.016-.295*sin(t*2.04)-t*.218+.029*sin(PI*u)*t)
	_patch(cloth,ribbon,[0,.034,.108,.166,.23,.43,.76,1],[BLUE,SEA,MINT,ICE,PEARL,MIST,ICE,SEA],14)
	_hem(gold,ribbon,.077,.003,GOLD,16)
	for u: float in [0,1]: _seam(gold,ribbon,Vector2(u,0),Vector2(u,1),.0036,GOLD,24)
	_star(gold,ribbon.call(.46,.23)+Vector3.FORWARD*.012,Vector3.RIGHT*.021,Vector3.UP*.047,GOLD)
	cloth.finish()
	gold.finish()


func _sleeve(upper: Node3D, lower: Node3D, s: int) -> void:
	var arm := Geo.new(upper)
	var metal := Geo.new(upper,"metal")
	_rings(arm,[[-.344,.022,.029],[-.329,.044,.045],[-.301,.054,.056],
		[-.235,.056,.059],[-.171,.066,.065],[-.10,.071,.075],[-.038,.077,.082],
		[.018,.073,.074],[.047,.056,.052],[.064,.020,.021],[.065,.002,.002]],
		[INK,NIGHT,INK,BLUE,NIGHT,INK,MIST,PEARL,MIST,LILAC,DUSK])
	var shoulder := func(u: float,v: float) -> Vector3:
		var a := u*TAU
		var tip := maxf(0.,s*sin(a))
		var y := lerpf(-.057-.094*tip*tip-.018*cos(a),.068,v)
		var r := .086+.006*sin(v*PI)-.067*pow(v,4.)-.019*smoothstep(.95,1.,v)
		return Vector3(r*sin(a)+.009*s*(1.-v),y,r*cos(a))
	_patch(arm,shoulder,[0,.029,.093,.131,.28,.52,.80,.95,1],
		[INK,BLUE,SEA,ICE,MIST,PEARL,PEARL,MIST,LILAC],32)
	_hem(metal,shoulder,.09,.0038,GOLD,36)
	var pos: Vector3 = shoulder.call(.25*s,.35)
	_star(metal,pos+Vector3.RIGHT*.005*s,Vector3.BACK*.029,Vector3.UP*.046,GOLD)
	for y: float in [-.235,-.211]:
		_rings(metal,[[y,.063,.065],[y+.009,.064,.066]],[GOLD,SUN],20)
	arm.finish()
	metal.finish()
	var armlet := Geo.new(lower)
	var binding := Geo.new(lower,"metal")
	_rings(armlet,[[-.318,.026,.029],[-.288,.041,.042],[-.256,.043,.045],
		[-.211,.048,.050],[-.110,.060,.062],[-.048,.062,.063],[.009,.054,.052],[.029,.037,.036]],
		[INK,NIGHT,INK,NIGHT,BLUE,NIGHT,INK,NIGHT],20)
	_rings(binding,[[-.262,.046,.048],[-.25,.048,.05]],[BRONZE,SUN],20)
	armlet.finish()
	binding.finish()
	# 袖口在掌心側開衩，手背一面留長，讓抬杖時保有袖下負空間。
	var root := Node3D.new()
	lower.add_child(root)
	cuffs.append(root)
	var silk := Geo.new(root)
	var braid := Geo.new(root,"metal")
	var bell := func(u: float,v: float) -> Vector3:
		var t := 1.-v
		var open := .01+t*(.48 if s<0 else .30)
		var a := lerpf(open,TAU-open,u)
		var f := -.5*cos(a)+.5
		var fold := .008*sin(a*7.-.8*t)
		var r := .068+.064*t*t+fold*t
		var reach := .151+.13*pow(f,1.6)+.033*pow(f,5.)
		return Vector3(r*sin(a),-.048-t*reach+.013*t*sin(a*4.),r*cos(a)-.068*t*t)
	_patch(silk,bell,[0,.034,.071,.103,.16,.23,.31,.56,.69,.88,.952,1],
		[INK,NIGHT,BLUE,SEA,MINT,ICE,MIST,PEARL,PEARL,MIST,BLUE,INK],48)
	_hem(braid,bell,.024,.0043,GOLD,48)
	_hem(braid,bell,.938,.0038,GOLD,48)
	for u: float in [0,1]:
		_seam(braid,bell,Vector2(u,0),Vector2(u,1),.0044,GOLD)
	for u: float in [.22,.5,.78]:
		var dir: Vector3 = (bell.call(u+.02,.29)-bell.call(u-.02,.29)).normalized()
		var up: Vector3 = (bell.call(u,.34)-bell.call(u,.25)).normalized()
		var at: Vector3 = bell.call(u,.29)
		_star(braid,at+dir.cross(up).normalized()*.006,dir*.017,up*.032,GOLD)
		for sign_u: int in [-1,1]:
			_seam(braid,bell,Vector2(u,.188),Vector2(u+sign_u*.073,.337),.0026,GOLD)
	silk.finish()
	braid.finish()


func _glove(hand: Node3D, s: int) -> void:
	var base := Geo.new(hand)
	var leather := Geo.new(hand)
	var gold := Geo.new(hand,"metal")
	var grip := s<0
	var x := -.028 if grip else 0.
	base.ellipsoid(Vector3(x,.012,0), Vector3(.032,.059,.052) if grip else Vector3(.026,.056,.045), NIGHT,18,12)
	# 指根、近節與指尖以三段改變半徑，四指收杖或逐指舒展。
	for finger in 4:
		var z := (finger-1.5)*(.023 if grip else .020)
		var scale := 1.-.05*absf(finger-2.)
		var knuckle := Vector3(x,-.019,z)
		var end: float = [.074,.086,.096,.091][finger]
		var bend := .007*(3.-finger)
		var points := [knuckle,Vector3(-.027,-.031,z),Vector3(-.008,-.039,z),Vector3(.015,-.039,z),Vector3(.032,-.022,z),Vector3(.033,-.008,z)] if grip else [
			knuckle,Vector3(.005,-.039,z),Vector3(.004,-end*.66,z*1.14),
			Vector3(-.001-bend*.31,-end*.87,z*1.24),Vector3(-.009-bend,-end,z*1.36)]
		var radii := [.016,.014,.013,.0125,.012,.010] if grip else [
			.014,.013,.011*scale,.010*scale,.0085*scale]
		var shade := [INK,NIGHT,NIGHT,BLUE,NIGHT,INK] if grip else [NIGHT,NIGHT,BLUE,NIGHT,INK]
		leather.tube(points,radii,shade,9)
		leather.ellipsoid(points[-1],Vector3.ONE*radii[-1],INK,8,6)
		if finger==2:
			gold.tube([points[1],points[1].lerp(points[2],.31)],.0148,GOLD,9)
	var thumb := [Vector3(x,.015,.029),Vector3(x*.5,.02,.044),Vector3(.018,.011,.045),Vector3(.032,.002,.026)] if grip else [
		Vector3(0,.018,.025),Vector3(-.016,.002,.045),Vector3(-.030,-.021,.052),Vector3(-.036,-.039,.054)]
	base.tube(thumb,[.022,.019,.015,.011],[NIGHT,BLUE,NIGHT,INK],10)
	base.ellipsoid(thumb[-1],Vector3.ONE*.011,INK,8,6)
	_star(gold,Vector3(x+s*(.032 if grip else .027),.010,0),Vector3.BACK*.024,Vector3.UP*.034,SUN)
	base.finish()
	leather.finish()
	gold.finish()
