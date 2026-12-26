extends Node3D
## 黑短髮法師的折尖帽。以頭部為座標，+Z 為正面。帽簷、帽帶固定，軟帽冠可擺動。
const Geo := preload("res://tools/tide_mage/mesh.gd")
const INK := Color("291738")
const LINING := Color("3b2155")
const VIOLET := Color("542977")
const VELVET := Color("703b92")
const EDGE := Color("9956ae")
const WINE := Color("640e32")
const RED := Color("b01d42")
const LIGHT := Color("df3853")
const GOLD := Color("ffc264")
const RINGS := 64
const PIVOT := Vector3(0,.490,-.012)
var _crown: Node3D


func build() -> void:
	var felt := Geo.new(self)
	_brim(felt)
	_band(felt)
	felt.finish_with_outline(.83,INK)
	_bow()
	_buckle()
	_crown = Node3D.new()
	_crown.name = "Fold"
	add_child(_crown)
	_crown.position = PIVOT
	_fold()


func pose(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	var lift := sin(PI*cast)
	var tuck := smoothstep(.05,.30,roll)*(1.-smoothstep(.70,.95,roll))
	_crown.rotation.x = .009*sin(t*2.68-.64)+.042*motion*sin(2.*stride-.9)-.075*lift-.14*tuck
	_crown.rotation.z = .019*sin(t*2.13)+.063*motion*sin(stride-1.1)+.075*lift+.065*tuck


# 從內襯向外捲過包邊，再回到帽冠。前緣向上抬，保留 33° 俯視時眉眼上方的空間。
func _brim(felt: Geo) -> void:
	var rows := []
	var colors := []
	for s: Array in [
		[.205,.215,.383,INK],[.282,.300,.381,LINING],[.379,.373,.371,LINING],
		[.489,.452,.372,VIOLET],[.513,.469,.381,LINING],[.518,.472,.392,EDGE],
		[.513,.470,.404,EDGE],[.493,.455,.410,VELVET],[.486,.449,.406,VIOLET],
		[.422,.400,.398,VIOLET],[.346,.353,.404,VIOLET],[.303,.324,.423,LINING],
		[.246,.257,.430,INK]]:
		var ring := []
		for i in RINGS+1:
			var a := TAU*i/RINGS
			var rim := smoothstep(.27,.518,s[0])
			var x: float = s[0]*sin(a)
			var z: float = s[1]*cos(a)
			var flare := .048*maxf(0.,cos(a))+.028*sin(a*2.+.35)+.015*sin(a*3.-.41)
			ring.append(Vector3(x,s[2]+.165*x+.09*z+rim*flare,z-.012))
		rows.append(ring)
		colors.append(s[3])
	felt.grid(rows,colors)


func _band(felt: Geo) -> void:
	var rows := []
	var colors := []
	for s: Array in [
		[.406,.281,INK],[.419,.307,INK],[.432,.310,WINE],[.440,.310,RED],
		[.450,.306,WINE],[.464,.305,RED],[.500,.296,RED],[.515,.292,LIGHT],
		[.527,.288,RED],[.532,.285,WINE],[.533,.236,WINE]]:
		var ring := []
		for i in RINGS+1:
			var a := TAU*i/RINGS
			var x: float = s[1]*sin(a)
			var z: float = (s[1]+.018)*cos(a)
			ring.append(Vector3(x,s[0]+.165*x+.09*z+.006*sin(3.*a),z-.012))
		rows.append(ring)
		colors.append(s[2])
	felt.grid(rows,colors)


# 逐截面旋轉，讓帽尖越過折痕後自然下垂，保留內彎的缺口。
func _fold() -> void:
	var felt := Geo.new(_crown)
	var rows := []
	var colors := []
	# 中心 x、y，橫向與縱深半徑，截面仰角，色階。
	for s: Array in [
		[.000,.452,.275,.296,.16,LINING],[.000,.522,.269,.285,.16,LINING],
		[.000,.544,.269,.279,.17,VIOLET],[.003,.565,.270,.274,.18,VELVET],
		[.003,.590,.255,.267,.19,VIOLET],[-.007,.620,.240,.248,.21,VIOLET],
		[-.023,.657,.227,.231,.29,VIOLET],[-.041,.689,.203,.209,.38,VELVET],
		[-.057,.711,.186,.196,.51,VIOLET],[-.082,.738,.176,.182,.68,VIOLET],
		[-.127,.779,.150,.158,.96,VELVET],[-.192,.819,.123,.136,1.26,VELVET],
		[-.259,.832,.099,.105,1.60,VELVET],[-.320,.814,.069,.074,2.13,VIOLET],
		[-.365,.770,.043,.046,2.54,VIOLET],[-.396,.713,.019,.021,2.78,LINING],
		[-.408,.670,.000,.000,2.91,LINING]]:
		var ring := []
		var shades := []
		var side := Vector3(cos(s[4]),sin(s[4]),0)
		var bend := smoothstep(.53,.65,s[1])
		var center := Vector3(s[0],s[1],-.012-.027*bend)-PIVOT
		for i in RINGS+1:
			var a := TAU*i/RINGS
			var u := sin(a)
			var v := cos(a)
			var pleat := .018*sin(3.*a+7.*s[1])+.009*cos(7.*a-9.*s[1])
			var depth: float = s[3]*v
			var p: Vector3 = side*s[2]*u+Vector3(0,.09*(1.-bend)*depth,depth)
			ring.append(center+p*(1.+bend*pleat))
			var tint: Color = s[5]
			tint = tint.lerp(LINING,bend*.64*smoothstep(.08,.92,-u))
			shades.append(tint.lerp(EDGE,bend*.37*smoothstep(.76,.99,u)))
		rows.append(ring)
		colors.append(shades)
	felt.grid(rows,colors)
	felt.finish_with_outline(.87,INK)


func _buckle() -> void:
	var clasp := Node3D.new()
	add_child(clasp)
	clasp.name = "Diamond"
	clasp.position = Vector3(-.060,.488,.304)
	clasp.rotation = Vector3(-.19,-.20,.155)
	var metal := Geo.new(clasp,"metal")
	var corners := [Vector3(0,.073,0),Vector3(.062,0,0),Vector3(0,-.073,0),Vector3(-.062,0,0)]
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i+1)%4]
		var ridge_a := a*.84+Vector3.BACK*.016
		var ridge_b := b*.84+Vector3.BACK*.016
		metal.quad(a,ridge_a,ridge_b,b,Color("ffdf86") if i in [0,3] else GOLD)
		metal.quad(ridge_a,a*.64,b*.64,ridge_b,GOLD if i in [1,2] else Color("c47339"))
		metal.quad(a,b,b+Vector3.FORWARD*.021,a+Vector3.FORWARD*.021,Color("a35230"))
		metal.tri(a*.64,Vector3.BACK*.019,b*.64,LIGHT if i==3 else WINE)
	metal.finish()


func _bow() -> void:
	var knot := Node3D.new()
	add_child(knot)
	knot.name = "Ribbon"
	knot.position = Vector3(-.245,.464,.212)
	knot.rotation = Vector3(-.29,-.84,.19)
	var ribbon := Geo.new(knot)
	for side in [-1.,1.]:
		# 蝶翼在結心收緊，往兩端展開，邊緣回捲。
		var folds := []
		var colors := []
		for s: Array in [[.004,.016,.016,WINE],[.055,.046,.024,RED],[.116,.063,.037,RED],
				[.146,.062,.039,LIGHT],[.158,.053,.031,RED],[.162,.033,.019,WINE],[.159,0.,0.,WINE]]:
			var loop := []
			for i in 21:
				var a := TAU*i/20.
				var width: float = s[0]
				var y: float = s[1]*sin(a)*side
				var z: float = s[2]*cos(a)*(.80+.25*sin(a*3.))
				loop.append(Vector3(width*side,.36*width+y,.026+z-.73*width*width))
			folds.append(loop)
			colors.append(s[3])
		ribbon.grid(folds,colors)
		var tail := []
		for k in 13:
			var t := k/12.
			var row := []
			for i in 9:
				var w := i/4.-1.
				var u := t-.13*pow(t,5.)*(1.-absf(w))
				var x: float = side*(.016+.063*u)+w*(.022+.023*u)
				row.append(Vector3(x,-.158*u-.025*side*u,.024+.132*u+.023*sin(PI*u)+.009*cos(PI*w)))
			tail.append(row)
		ribbon.grid(tail,RED)
	ribbon.ellipsoid(Vector3(0,.002,.044),Vector3(.037,.042,.030),RED)
	ribbon.finish_with_outline(.68,Color("490e2f"))
