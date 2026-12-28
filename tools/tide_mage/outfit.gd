extends RefCounted
## 潮汐星官。雙排釦短軍裝、側腰法典、燕尾與風巾。
## 各部位使用關節局部座標，握杖點與衣襬均取節點原點。

const Geo := preload("res://tools/tide_mage/mesh.gd")
const INK := Color("#11182f")
const DEEP := Color("#182240")
const BLUE := Color("#263960")
const TIDE := Color("#244588")
const SURF := Color("#41d6ce")
const FOAM := Color("#99fae7")
const CREAM := Color("#fff1d4")
const PEARL := Color("#f4f5ff")
const SHADE := Color("#b9b3ad")
const WRAP := Color("#361f2a")
const LEATHER := Color("#673638")
const SHOE := Color("#241e2f")
const RUBY := Color("#681432")
const SILK := Color("#b4203a")
const CORAL := Color("#f64345")
const BRASS := Color("#c77834")
const GOLD := Color("#e7ac50")
const STITCH := Color("#c48063")
const GLINT := Color("#ffe9a8")

var _tails: Array[Node3D] = []
var _scarf: Node3D
var _coat_groups: Array[Node3D] = []
var _cape: Node3D


# 每個接點的外衣有獨立根節點，換裝只切換可見性，關節與法杖不跟著消失。
func _layer(parent: Node3D, title: String) -> Node3D:
	var layer := Node3D.new()
	layer.name = title
	parent.add_child(layer)
	return layer


func set_gear(coat: bool, cape: bool) -> void:
	for part in _coat_groups:
		part.visible = coat
	_cape.visible = cape


func build(joints: Dictionary) -> void:
	var j := {}
	for part in ["body", "skirt", "chest", "arm_l", "arm_r", "fore_l", "fore_r", "hand_l", "hand_r"]:
		j[part] = _layer(joints[part], "DressBlues")
		_coat_groups.append(j[part])
	_cape = _layer(joints.chest, "WindsweptScarf")
	_neckwear(_cape)
	_bodice(j.chest)
	_belt(j.body)
	_skirt(j.skirt)
	for side: int in [-1, 1]:
		var suffix := "_r" if side < 0 else "_l"
		_sleeve(j["arm" + suffix], j["fore" + suffix], side)
		_glove(j["hand" + suffix], side)


func sway(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	# 前滾時燕尾收攏至膝側。離地時先飄開，著地前隨弓背收回，站穩才鬆開。
	var tuck := smoothstep(0.025, 0.19, roll) * (1.0 - smoothstep(0.79, 0.965, roll))
	var lift := smoothstep(0.25, 0.42, roll) * (1.0 - smoothstep(0.45, 0.56, roll))
	var fold := tuck - 0.56 * lift
	var flare := sin(PI * cast)
	for i in _tails.size():
		var sign_x := -1.0 if i == 0 else 1.0
		var wake := sin(stride + i * PI - 0.65) * motion
		_tails[i].scale = Vector3.ONE.lerp(Vector3(0.85, 0.54, 0.54), fold)
		_tails[i].rotation = Vector3(
			0.045 + 0.045 * sin(t * 2.5 + i) + (0.25 + 0.105 * wake) * motion + 0.26 * flare - 0.45 * fold,
			0.048 * wake,
			sign_x * (0.08 * motion + 0.09 * flare) + 0.045 * sin(t * 2.0 + i))
	_scarf.rotation = Vector3(0.035 + 0.089 * cos(t * 3.4) + 0.405 * motion + 0.31 * flare,
			0.09 * sin(t * 2.44), 0.087 * sin(t * 3.24) - 0.16 * flare)
	_scarf.scale = Vector3.ONE.lerp(Vector3(0.36, 0.45, 0.10), tuck) # 貼著背壓平


# 截面由下而上，依序是高度、橫向半徑、深度半徑、前後中心。
func _profile(g: Geo, data: Array, color: Variant, n := 24) -> void:
	var rows := []
	for p: Array in data:
		rows.append(Vector4(p[0], p[1], p[2], p[3] if p.size() > 3 else 0.0))
	g.loft(rows, color, n)


# 裙襬、袖管和披肩。u 從左到右，v 從下到上。
func _panel(g: Geo, surface: Callable, levels: Array, colors: Variant, n: int) -> void:
	var rows := []
	for v: float in levels:
		var row := []
		for i in n + 1:
			row.append(surface.call(float(i) / n, v))
		rows.append(row)
	g.grid(rows, colors)


func _seam(g: Geo, surface: Callable, a: Vector2, b: Vector2, n: int, r: float, color: Color) -> void:
	var pts := []
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		pts.append(surface.call(p.x, p.y))
	g.tube(pts, r, color, 5)


func _jewel(m: Geo, jewel: Geo, at: Vector3, w: float, h: float, toward := 1.0) -> void:
	# 棱面藍綠寶石。上下緣露出一對金尖。
	var front := Vector3(0, 0, toward)
	var rim := [at + Vector3.UP * h, at + Vector3.RIGHT * w,
			at - Vector3.UP * h, at - Vector3.RIGHT * w]
	var center := at + front * w * 0.68
	var faces := [TIDE, SURF, FOAM, BLUE]
	for i in 4:
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[(i + 1) % 4]
		var c := at.lerp(a, 0.75) + front * w * 0.16
		var d := at.lerp(b, 0.75) + front * w * 0.16
		m.quad(a, b, d, c, GOLD if i % 2 else GLINT)
		jewel.tri(c, d, center, faces[i])


func _star(m: Geo, at: Vector3, rx: Vector3, ry: Vector3, color: Color) -> void:
	var tips := [ry, rx, -ry, -rx]
	for i in 4:
		var a: Vector3 = tips[i]
		var b: Vector3 = tips[(i + 1) % 4]
		m.quad(at, at + a, at + (a + b) * 0.28, at + b, color)


func _bodice(root: Node3D) -> void:
	var coat := Geo.new(root)
	var m := Geo.new(root, "metal")
	_profile(coat, [[-.12,.148,.104],[-.06,.133,.103],[.017,.137,.108],[.083,.156,.123,.005],
		[.145,.178,.137,.008],[.211,.19,.134,.007],[.270,.198,.118],[.302,.148,.105],[.326,.072,.069]],
		[SHADE,CREAM,PEARL,CREAM,CREAM,CREAM,PEARL,CREAM,SHADE])
	# 縫製的深藍交襟，外側反折成槍駁領。
	var seam := [Vector3(.04,-.065,.102),Vector3(.043,.017,.106),Vector3(.053,.083,.124),Vector3(.073,.159,.137),Vector3(.10,.201,.126)]
	coat.tube(seam,.0028,SHADE)
	for s: float in [-1,1]:
		var lapel := [
			Vector3(.001*s,.030,.132),Vector3(.131*s,.187,.125),Vector3(.112*s,.205,.132),
			Vector3(.176*s,.246,.090),Vector3(.119*s,.309,.110),Vector3(.0,.253,.154),
			Vector3(.0,.123,.157)]
		var center := Vector3(.075*s,.189,.161)
		for i in lapel.size():
			coat.tri(lapel[i], lapel[(i+1)%lapel.size()], center, DEEP if i<3 else BLUE)
		m.tube(lapel.slice(0,5),.0046,GOLD)
		if s>0:
			m.tube([lapel[0],lapel[6],lapel[5]],.0038,BRASS)
		# 肩線的重疊蓋布包住活動肩甲的開口，手臂前舉時仍能銜接衣領。
		var tab := [
			Vector3(s*.099,.302,.114),Vector3(s*.198,.256,.064),Vector3(s*.223,.284,.017),
			Vector3(s*.192,.272,-.082),Vector3(s*.125,.286,-.112),Vector3(s*.085,.317,-.029)]
		for i in tab.size():
			coat.tri(tab[i],tab[(i+1)%tab.size()],Vector3(s*.15,.334,.009),DEEP)
		m.tube(tab.slice(0,4),.0048,GOLD)
		# 側裁片和靠背接縫。
		for z in [-1.,1.]:
			coat.tube([Vector3(.105*s,-.071,.07*z),Vector3(.095*s,.01,.08*z),
				Vector3(.124*s,.13,.1*z),Vector3(.162*s,.265,.072*z)],.0036,BLUE)
		# 立體邊緣的釦子。
		for i in 3:
			var p := Vector3(s*(.065+.014*i),-.008+.055*i,.100+.009*i)
			coat.ellipsoid(p,Vector3(.016,.016,.009),WRAP,12,6)
			m.ellipsoid(p+Vector3(0,.002,.005),Vector3(.013,.013,.008),GOLD,12,6)
			_star(m,p+Vector3(0,.002,.013),Vector3.RIGHT*.006,Vector3.UP*.008,GLINT)
	var collar := func(u: float, v: float) -> Vector3:
		var a := lerpf(.72,TAU-.72,u)
		var y := lerpf(.22+.045*cos(a), .413-.04*cos(a),v)
		var flare := .051*v*v+.037*(1.-v)
		return Vector3((.11+flare)*sin(a),y,(.10+flare)*cos(a))
	_panel(coat,collar,[0,.36,.8,.94,.98,1],[DEEP,INK,BLUE,BLUE,GOLD,INK],32)
	_seam(m,collar,Vector2(0,.94),Vector2(1,.94),32,.005,GOLD)
	coat.finish()
	m.finish()


func _neckwear(root: Node3D) -> void:
	var coat := Geo.new(root)
	var m := Geo.new(root,"metal")
	var gems := Geo.new(root,"jewel")
	# 紅色風巾纏兩圈，胸前用藍晶扣別住。
	var folds := func(u: float, v: float) -> Vector3:
		var a := TAU*u
		var radius := .091+.015*sin(v*PI)+.009*sin(4.*PI*v)
		var front := pow(maxf(0.,cos(a)),3.)
		var y := lerpf(.269-.096*front,.40-.011*front,v) + .036*sin(a)*sin(v*PI+.4)
		return Vector3(radius*1.14*sin(a),y,(radius+.096*front*(1.-v))*cos(a))
	var levels := [0,.11,.23,.34,.43,.5,.57,.66,.8,.9,1]
	_panel(coat,folds,levels,[RUBY,SILK,CORAL,SILK,RUBY,RUBY,SILK,CORAL,SILK,SILK,RUBY],36)
	# 把斜褶收進肩扣下方。拆掉大衣後，鏈扣與圍巾仍連成一件。
	var knot := func(u: float, v: float) -> Vector3:
		var x := .012+.169*u-.024*u*v
		var y := .224+.033*u+.070*v+.016*sin(u*PI)
		return Vector3(x,y,.17-.09*u*u-.04*v+.005*sin(TAU*v))
	_panel(coat,knot,[0,.22,.4,.64,.91,1],[RUBY,SILK,CORAL,SILK,RUBY,SILK],12)
	var pin := Vector3(.004,.241,.196)
	coat.ellipsoid(pin-Vector3.BACK*.026,Vector3(.032,.029,.031),RUBY,12,7)
	_star(m,pin,Vector3.RIGHT*.065,Vector3.UP*.077,GOLD)
	_jewel(m,gems,pin+Vector3.BACK*.008,.031,.042)
	var hook := Vector3(.173,.272,.094)
	m.ellipsoid(hook,Vector3(.017,.017,.018),GOLD,12,7)
	var braid := []
	for i in 25:
		var u := i/24.
		var p := Vector3(lerpf(.023,hook.x,u),lerpf(.242,hook.y,u)-.064*sin(u*PI),.196-.094*pow(u,3.))
		braid.append(p)
		if i%2==0:
			m.ellipsoid(p,Vector3.ONE*.0055,GLINT,6,5)
	m.tube(braid,.0033,GOLD)
	_scarf = Node3D.new()
	_scarf.name = "Tail"
	root.add_child(_scarf)
	_scarf.position = Vector3(-.055,.346,-.091)
	var scarf := Geo.new(_scarf)
	var edge := Geo.new(_scarf,"metal")
	var streamer := func(u: float,v: float) -> Vector3:
		var a := 1.-v
		var w := (.044+.051*sin(a*2.35))*(2.*u-1.)
		var fold := a-.26*a*absf(u-.5)
		return Vector3(-fold*.624-w*.46+.057*sin(a*TAU),
			-.288*fold-.123*a*a+.066*sin(a*TAU*1.28)+w,
			-.53*fold-.072*sin(a*TAU)+.01*sin(TAU*u)-w*.31)
	_panel(scarf,streamer,[0,.1,.22,.29,.43,.58,.65,.73,.82,.94,1],
			[RUBY,CORAL,SILK,SILK,RUBY,SILK,CORAL,SILK,RUBY,SILK,RUBY],10)
	for v in [.085,.132]:
		_seam(edge,streamer,Vector2(0,v),Vector2(1,v),10,.004,GOLD)
	scarf.finish()
	edge.finish()
	coat.finish()
	m.finish()
	gems.finish()


func _skirt(root: Node3D) -> void:
	var cloth := Geo.new(root)
	var metal := Geo.new(root,"metal")
	var pleats := func(u: float, v: float) -> Vector3:
		var a := TAU*u
		var fold := .013*cos(14.*a)*(1.-v)
		var radius := lerpf(.257,.149,v)+fold
		return Vector3(radius*sin(a),lerpf(-.172+.032*cos(a)-fold*.4,.146,v),.844*radius*cos(a))
	_panel(cloth,pleats,[0,.04,.085,.116,.16,.37,.48,.86,1.],
		[INK,BLUE,TIDE,BLUE,DEEP,BLUE,DEEP,INK,INK],84)
	_seam(metal,pleats,Vector2(0,.087),Vector2(1,.087),84,.0035,GOLD)
	# 前片讓出腿部，向後延伸接側面的開岔。
	for s: int in [-1,1]:
		var peplum := func(u: float, v: float) -> Vector3:
			var a := lerpf(.51-.36*v,2.69,u)
			var r := lerpf(.292,.161,v)
			var hem := -.114+.065*cos(a)+.036*absf(u-.38)-.029*sin(PI*u)
			return Vector3(s*r*sin(a),lerpf(hem,.161,v),.864*r*cos(a))
		_panel(cloth,peplum,[0,.08,.105,.12,.25,.5,.83,1.],
				[INK,DEEP,BLUE,CREAM,CREAM,PEARL,CREAM,SHADE],26)
		_seam(metal,peplum,Vector2(0,.075),Vector2(1,.075),26,.0045,GOLD)
		_seam(metal,peplum,Vector2(0,0),Vector2(0,1),10,.0045,GOLD)
		_tail(root,s)
	cloth.finish()
	metal.finish()


func _tail(parent: Node3D, s: int) -> void:
	var tail := Node3D.new()
	parent.add_child(tail)
	tail.position = Vector3(0.068 * s, 0.163, -0.123)
	_tails.append(tail)
	var cloth := Geo.new(tail, "cloth")
	var metal := Geo.new(tail, "metal")
	var silk := func(u: float, v: float) -> Vector3:
		var t := 1.0 - v
		var across := 2.0 * u - 1.0
		var reach := 0.73 if s > 0 else 0.80
		var width := (0.084 + 0.070 * sin(t * 2.5)) * smoothstep(-0.04, 0.32, v)
		var x := 0.188 * t + sin(2.4 * t) * 0.052 + across * width
		var z := -0.031 - t * 0.41 + 0.148 * t * t + t * across * 0.087 - sin(u * PI) * t * 0.035
		return Vector3(s * x, -reach * t - sin(PI * u) * 0.023 * t, z)
	_panel(cloth, silk, [0, 0.09, 0.18, 0.23, 0.32, 0.47, 0.68, 0.86, 1],
			[RUBY, SILK, CORAL, RUBY, TIDE, BLUE, INK, BLUE, DEEP], 12)
	for u: float in [0.01, 0.99]:
		_seam(metal, silk, Vector2(u, 0), Vector2(u, 1), 17, 0.0068, GOLD)
	for u: float in [0, 1]:
		_seam(metal, silk, Vector2(u, 0.36), Vector2(0.5, 0.126), 9, 0.0036, GLINT)
	_star(metal, silk.call(0.5, 0.34) + Vector3(0, 0, -0.008),
			Vector3(s, 0, 0.61).normalized() * 0.032, Vector3(0, 1, 0.29) * 0.075, GLINT)
	var point: Vector3 = silk.call(0.5, 0.0)
	metal.ellipsoid(point, Vector3(0.014, 0.022, 0.014), GOLD, 8, 6)
	cloth.finish()
	metal.finish()


func _belt(root: Node3D) -> void:
	var belt := Geo.new(root)
	var brass := Geo.new(root,"metal")
	var gems := Geo.new(root,"jewel")
	_profile(belt,[[.065,.226,.196],[.077,.223,.191],[.116,.199,.171],
			[.172,.161,.136],[.187,.157,.127],[.192,.12,.091]],[INK,WRAP,LEATHER,WRAP,INK,INK])
	for data: Vector3 in [Vector3(.082,.225,.193),Vector3(.175,.164,.138)]:
		_profile(brass,[[data.x,data.y,data.z],[data.x+.007,data.y-.002,data.z-.002]],GOLD)
	var buckle := Vector3(0,.13,.171)
	var outer := []
	for i in 9:
		outer.append(buckle + Vector3(cos(i*PI/4)*.060,sin(i*PI/4)*.054,0))
	brass.tube(outer,.009,GOLD)
	belt.ellipsoid(buckle,Vector3(.06,.052,.016),DEEP,12,5)
	_star(brass,buckle+Vector3(0,0,.016),Vector3.RIGHT*.07,Vector3.UP*.063,GLINT)
	_jewel(brass,gems,buckle+Vector3(0,0,.021),.021,.029)
	for s: float in [-1.,1.]:
		for i in 3:
			var a := .51+.3*i
			brass.ellipsoid(Vector3(s*.188*sin(a),.129,.164*cos(a)),Vector3.ONE*.009,GOLD,8,5)
	# 左腰垂下的鏈結加上複層琺瑯小飾牌。
	var chain := []
	for i in 25:
		var t := i/24.
		var a := lerpf(.315,1.71,t)
		var r := .18+.09*sin(PI*t)
		var p := Vector3(r*sin(a),.144-.141*sin(PI*t),.882*r*cos(a))
		chain.append(p)
		if i%2==0:
			brass.ellipsoid(p,Vector3.ONE*.006,GLINT,8,5)
	brass.tube(chain,.0032,GOLD)
	var pendant: Vector3 = chain[10]+Vector3(.01,-.028,.025)
	brass.tube([chain[10],pendant+Vector3.UP*.026],.004,GOLD)
	_jewel(brass,gems,pendant,.019,.031)
	belt.finish()
	brass.finish()
	gems.finish()
	_grimoire(root)


# 書脊沿局部 Y，封面各層厚度保留在斜後視角。
func _grimoire(root: Node3D) -> void:
	var book := Node3D.new()
	root.add_child(book)
	book.position = Vector3(-.229,.01,.064)
	book.rotation = Vector3(.075,-1.00,-.28)
	var cover := Geo.new(book)
	var trim := Geo.new(book,"metal")
	var jewels := Geo.new(book,"jewel")
	var binding := func(x: float,y: float,z: float,w: float,h: float,d: float,c: Color,material: Geo) -> void:
		var rings := []
		for height in [-h,h]:
			var row := []
			for p in [Vector2(-w,d),Vector2(w,d),Vector2(w,-d),Vector2(-w,-d),Vector2(-w,d)]:
				row.append(Vector3(p.x+x,height+y,p.y+z))
			rings.append(row)
		for i in 4:
			material.quad(rings[0][i],rings[0][i+1],rings[1][i+1],rings[1][i],c)
		material.quad(rings[1][0],rings[1][1],rings[1][2],rings[1][3],c)
		material.quad(rings[0][0],rings[0][3],rings[0][2],rings[0][1],c)
	for s in [-1,1]:
		binding.call(.04*s,.096,-.033,.015,.048,.009,LEATHER,cover)
		binding.call(0.,0.,.031*s,.091,.117,.0065,WRAP,cover)
		binding.call(0.,.098*s,.039,.082,.004,.003,BRASS,trim)
		binding.call(.077*s,0.,.039,.003,.1,.003,BRASS,trim)
		for yy in [-1,1]:
			trim.tri(Vector3(.089*s,.116*yy,.043),Vector3(.049*s,.116*yy,.043),Vector3(.089*s,.08*yy,.043),GOLD)
	binding.call(0.,0.,0.,.085,.112,.026,CREAM,cover)
	binding.call(-.083,0.,0.,.011,.117,.032,LEATHER,cover)
	for i in [-2,-1,1,2]:
		binding.call(-.083,i*.039,0.,.013,.005,.034,GOLD,trim)
	_star(trim,Vector3(0,0,.042),Vector3.RIGHT*.058,Vector3.UP*.08,GOLD)
	_jewel(trim,jewels,Vector3(0,0,.044),.022,.032)
	cover.finish()
	trim.finish()
	jewels.finish()


func _sleeve(upper: Node3D, lower: Node3D, s: int) -> void:
	var arm := Geo.new(upper)
	var metal := Geo.new(upper,"metal")
	# 袖管向肘部收窄，襞褶繞著肘關節。
	_profile(arm,[[-.354,.012,.013],[-.329,.054,.054],[-.303,.063,.065],
		[-.277,.064,.064],[-.256,.073,.069],[-.248,.065,.067],[-.232,.072,.073],
		[-.169,.069,.069],[-.079,.081,.084],[-.007,.087,.08],[.047,.049,.048],[.058,.004,.004]],
		[INK,BLUE,DEEP,SHADE,CREAM,SHADE,PEARL,CREAM,CREAM,DEEP,DEEP,INK],18)
	# 左肩的軍階綬帶與右側立體肩甲各有獨立外形。
	var shell := func(u: float,v: float) -> Vector3:
		var a := TAU*u
		var outer := maxf(0.,s*sin(a))
		var r := (.097+.019*outer-.025*v+.011*cos(v*PI)) * (1.-smoothstep(.72,1.,v))
		var bottom := -.098-.063*outer
		return Vector3(r*sin(a),lerpf(bottom,.067+.035*outer*(1.-v),v),r*cos(a))
	_panel(arm,shell,[0,.043,.095,.18,.37,.45,.56,.68,.76,.82,.94,1],
			[INK,BLUE,DEEP,BLUE,DEEP,INK,BLUE,TIDE,BLUE,BLUE,DEEP,INK],32)
	for v in [.063,.45,.73]:
		_seam(metal,shell,Vector2(0,v),Vector2(1,v),32,.005 if v!=.45 else .0025,GOLD)
	# 星章順著肩甲的錐度彎折。
	var sigil: Vector3 = shell.call(.25*s,.42)+Vector3.RIGHT*.008*s
	for i in 8:
		var corners := []
		for j in [i,i+1]:
			var a: float = TAU*j/8.
			var length := 1. if j%2==0 else .38
			var point: Vector3 = shell.call(.25*s+.065*length*sin(a),.42+.29*length*cos(a))
			corners.append(point+Vector3.RIGHT*.003*s)
		metal.tri(sigil,corners[0],corners[1],GLINT if i%2 else GOLD)
	if s>0:
		var top := func(u: float,v: float) -> Vector3:
			var a := TAU*u
			var width := (.084+.02*sin(PI*v))*(1.-smoothstep(.82,1.,v))
			return Vector3(.035+width*sin(a),.014+.069*v+.023*sin(a),width*cos(a))
		_panel(metal,top,[0,.11,.19,.48,.59,.72,.87,1],[BRASS,GOLD,BRASS,GOLD,GLINT,BRASS,GOLD,BRASS],24)
		for i in 11:
			var a := .024+i*.046
			var p: Vector3 = top.call(a,.12)
			metal.tube([p,p+Vector3(.013,.0,.008),p+Vector3(.019,-.068-.03*sin(a*TAU),.013*cos(a*TAU))],
					[.009,.008,.006],[BRASS,GOLD,GLINT],7)
	else:
		_profile(arm,[[-.217,.072,.073],[-.21,.075,.074],[-.161,.073,.073],[-.151,.07,.07]],
				[RUBY,SILK,CORAL,RUBY])
		_profile(metal,[[-.207,.076,.075],[-.2,.076,.075]],GOLD)
	arm.finish()
	metal.finish()
	var cuff := Geo.new(lower)
	var band := Geo.new(lower,"metal")
	_profile(cuff,[[-.298,.044,.044],[-.255,.052,.048],[-.179,.059,.057],[-.142,.063,.061],
			[-.104,.074,.073],[-.064,.073,.071],[.004,.06,.059],[.045,.03,.034]],
			[SHOE,WRAP,INK,DEEP,BLUE,CREAM,SHADE,DEEP],16)
	cuff.ellipsoid(Vector3(0,-.287,0),Vector3(.045,.054,.045),WRAP,12,9)
	_profile(band,[[-.26,.053,.052],[-.248,.055,.053]],GOLD,16)
	var guard := func(u: float,v: float) -> Vector3:
		var a := TAU*u
		var crest := pow(maxf(0.,s*sin(a)),3.)
		var r := lerpf(.067,.088,v)
		return Vector3(r*sin(a),lerpf(-.231,-.099+.056*crest,v),r*cos(a))
	_panel(cuff,guard,[0,.072,.19,.31,.65,.82,.91,1],[INK,DEEP,TIDE,BLUE,DEEP,DEEP,BLUE,INK],22)
	for v in [.07,.22,.88]:
		_seam(band,guard,Vector2(0,v),Vector2(1,v),22,.0046,GOLD)
	for i in 3:
		var pos: Vector3 = guard.call(.09*s,.37+.174*i)
		band.ellipsoid(pos,Vector3.ONE*.009,GOLD,9,5)
	cuff.finish()
	band.finish()


func _glove(hand: Node3D, s: int) -> void:
	var cloth := Geo.new(hand, "cloth")
	var fingers := Geo.new(hand)
	var trim := Geo.new(hand, "metal")
	# 右手指沿杖桿收攏，左手保留向前的拇指和放鬆的指尖。
	var grip := s < 0
	var x := -0.03 if grip else 0.0
	cloth.ellipsoid(Vector3(x, 0.017, 0), Vector3(0.039, 0.059, 0.055), WRAP, 14, 9)
	for i in 4:
		var z := -0.036 + i * 0.023
		var tip := [0.049, 0.062, 0.067, 0.063][i] as float
		var knuckle := Vector3(x + s * 0.002, -0.012, z)
		var arc := [knuckle, Vector3(-0.027, -0.031, z), Vector3(0.0, -0.038, z),
				Vector3(0.025, -0.026, z), Vector3(0.03, -0.010, z)] if grip else [
				knuckle, Vector3(0, -0.035, z), Vector3(-0.008, -tip * 0.88, z), Vector3(-0.023, -tip, z)]
		cloth.tube([knuckle + Vector3.UP * 0.022, arc[0], arc[1]], [0.016, 0.015, 0.013], SHOE, 8)
		fingers.tube(arc, 0.012, LEATHER, 8)
		var top: Vector3 = arc[1] + (Vector3.DOWN if grip else Vector3.RIGHT)*.011
		fingers.tube([knuckle+Vector3.RIGHT*s*.017, top, arc[2]+Vector3.DOWN*.012],.0035,STITCH,6)
		fingers.ellipsoid(arc[-1], Vector3.ONE * 0.012, WRAP, 8, 5)
	var end := Vector3(0.028, 0.010, 0.021) if grip else Vector3(-0.033, -0.023, 0.049)
	fingers.tube([Vector3(x, 0.035, 0.026), Vector3(0, 0.023, 0.041), end], [0.021, 0.018, 0.015], WRAP, 10)
	fingers.ellipsoid(end, Vector3.ONE * 0.015, WRAP, 8, 5)
	_star(trim, Vector3(x + s * 0.041, 0.019, 0), Vector3(0, 0, 0.026), Vector3.UP * 0.027, GOLD)
	cloth.finish()
	fingers.finish()
	trim.finish()
