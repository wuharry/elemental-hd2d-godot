extends Node3D
## 帽簷、帽帶和軟帽冠共用同一條斜線，左右不對稱。頭部座標 +Z 朝前。
const Geo := preload("res://tools/tide_mage/mesh.gd")
const INK := Color("271731")
const LINING := Color("382042")
const VIOLET := Color("502961")
const VELVET := Color("693b79")
const EDGE := Color("92569e")
const WINE := Color("520f2e")
const RED := Color("892141")
const LIGHT := Color("b53552")
const GOLD := Color("ffc264")
const RINGS := 80
const PIVOT := Vector3(0,.504,-.012)
var _crown: Node3D
var _ties: Array[Node3D] = []


# 替換布料時仍共用同一頂帽子的剪裁與接縫。
func _dye(tint: Color) -> Color:
	return tint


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
	# 肩膀貼地時帽簷向內收，起身時回彈，保留原來的頭部比例。
	var fold := smoothstep(.26,.35,roll)*(1.-smoothstep(.43,.56,roll))
	scale = Vector3(1.-.14*fold,1.,1.-.23*fold)
	_crown.rotation.x = .009*sin(t*2.68-.64)+.042*motion*sin(2.*stride-.9)-.075*lift-.14*tuck
	_crown.rotation.z = .019*sin(t*2.13)+.063*motion*sin(stride-1.1)+.075*lift+.065*tuck
	for i in _ties.size():
		var swing := .042*sin(t*3.3+i*.93)+motion*.081*sin(stride-1.05-.6*i)
		_ties[i].rotation = Vector3(-.071*lift-swing*.37,.069*motion,swing+.065*lift)


# 前緣只在眼睛上方打開，近側壓低。右側末端先上翹再向下回捲。
func _rim(a: float, rx: float, rz: float, y: float) -> Vector3:
	var s := sin(a)
	var c := cos(a)
	var rim := smoothstep(.277,.682,rx)
	var x := rx*s+rim*(.036*s*s-.017*c)
	var z := rz*c*(1.-.13*rim*maxf(0.,c))
	var wave := .035*sin(2.*a+.34)+.012*sin(3.*a-.67)
	wave += .062*pow(maxf(0.,c),3.)+.059*pow(maxf(0.,s),5.)+.038*pow(maxf(0.,-s),3.)
	return Vector3(x,y+.173*x+.10*z+rim*wave,z-.012)


func _brim(felt: Geo) -> void:
	var rows := []
	var colors := []
	for s: Array in [
		[.195,.206,.378,INK],[.268,.289,.369,INK],[.323,.346,.365,LINING],
		[.437,.405,.352,LINING],[.541,.496,.340,LINING],[.604,.538,.351,VIOLET],
		[.657,.574,.369,LINING],[.678,.587,.370,INK],[.688,.594,.383,VIOLET],
		[.688,.594,.392,EDGE],[.679,.589,.404,EDGE],[.668,.581,.407,VELVET],
		[.651,.569,.402,VIOLET],[.634,.559,.395,EDGE],[.628,.554,.393,VIOLET],
		[.567,.513,.384,VIOLET],[.501,.464,.389,VELVET],[.415,.399,.405,VIOLET],
		[.347,.362,.424,LINING],[.266,.293,.439,INK]]:
		var ring := []
		for i in RINGS+1:
			ring.append(_rim(TAU*i/RINGS,s[0],s[1],s[2]))
		rows.append(ring)
		colors.append(_dye(s[3]))
	felt.grid(rows,colors)


func _band(felt: Geo) -> void:
	var rows := []
	var colors := []
	for s: Array in [
		[.396,.283,INK],[.422,.340,INK],[.432,.346,WINE],[.442,.348,RED],
		[.450,.346,LIGHT],[.455,.344,WINE],[.475,.338,RED],[.506,.334,RED],
		[.532,.326,LIGHT],[.540,.323,RED],[.546,.322,WINE],[.547,.268,WINE]]:
		var ring := []
		for i in RINGS+1:
			var a := TAU*i/RINGS
			var x: float = s[1]*sin(a)
			var z: float = (s[1]+.018)*cos(a)
			ring.append(Vector3(x,s[0]+.219*x+.10*z+.036*smoothstep(.421,.535,s[0])+.009*sin(3.*a),z-.012))
		rows.append(ring)
		colors.append(_dye(s[2]))
	felt.grid(rows,colors)


# 右上斜面保持長直線，左邊留出明顯的負空間。摺線沿著帽冠繞到背面。
func _fold() -> void:
	var felt := Geo.new(_crown)
	var rows := []
	var colors := []
	for s: Array in [
		[.000,.454,.317,.333,.21,LINING],[.000,.512,.312,.328,.21,LINING],
		[.000,.547,.307,.316,.21,VIOLET],[-.010,.573,.303,.309,.24,VELVET],
		[-.017,.589,.294,.301,.26,VIOLET],[-.023,.601,.277,.279,.26,LINING],
		[-.032,.615,.277,.275,.31,VIOLET],[-.046,.646,.261,.252,.36,VIOLET],
		[-.071,.677,.236,.234,.43,VELVET],[-.084,.699,.212,.216,.53,VELVET],
		[-.089,.710,.197,.203,.61,VIOLET],[-.109,.728,.189,.197,.76,VIOLET],
		[-.147,.761,.178,.174,.91,VELVET],[-.203,.789,.151,.147,1.15,VELVET],
		[-.270,.803,.130,.122,1.51,VELVET],[-.313,.795,.106,.105,1.88,VIOLET],
		[-.374,.756,.076,.078,2.26,VIOLET],[-.424,.703,.047,.055,2.55,VIOLET],
		[-.464,.631,.019,.027,2.82,LINING],[-.478,.587,.000,.000,2.94,LINING]]:
		var ring := []
		var shades := []
		var side := Vector3(cos(s[4]),sin(s[4]),0)
		var bend := smoothstep(.54,.70,s[1])
		var center := Vector3(s[0],s[1],-.012-.027*bend)-PIVOT
		for i in RINGS+1:
			var a := TAU*i/RINGS
			var u := sin(a)
			var v := cos(a)
			var pleat := .029*sin(3.*a+7.*s[1])+.011*cos(7.*a-9.*s[1])
			var depth: float = s[3]*v
			var p: Vector3 = side*s[2]*u+Vector3(0,.10*(1.-bend)*depth,depth)
			ring.append(center+p*(1.+bend*pleat))
			var tint := _dye(s[5])
			tint = tint.lerp(_dye(LINING),bend*.67*smoothstep(.08,.87,-u))
			shades.append(tint.lerp(_dye(EDGE),bend*.36*smoothstep(.66,.96,u)))
		rows.append(ring)
		colors.append(shades)
	felt.grid(rows,colors)
	felt.finish_with_outline(.87,INK)


func _buckle() -> void:
	var clasp := Node3D.new()
	add_child(clasp)
	clasp.name = "Diamond"
	clasp.position = Vector3(-.025,.573,.336)
	clasp.rotation = Vector3(-.19,-.10,.204)
	var metal := Geo.new(clasp,"metal")
	var corners := [Vector3(0,.093,0),Vector3(.087,0,0),Vector3(0,-.093,0),Vector3(-.087,0,0)]
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i+1)%4]
		var ridge_a := a*.84+Vector3.BACK*.016
		var ridge_b := b*.84+Vector3.BACK*.016
		metal.quad(a,ridge_a,ridge_b,b,Color("ffdf86") if i in [0,3] else GOLD)
		metal.quad(ridge_a,a*.59,b*.59,ridge_b,GOLD if i in [1,2] else Color("c47339"))
		metal.quad(a,b,b+Vector3.FORWARD*.021,a+Vector3.FORWARD*.021,Color("a35230"))
		metal.tri(a*.59,Vector3.BACK*.019,b*.59,LIGHT if i==3 else WINE)
	metal.finish()


func _bow() -> void:
	var knot := Node3D.new()
	add_child(knot)
	knot.name = "Ribbon"
	knot.position = Vector3(-.243,.476,.250)
	knot.rotation = Vector3(-.24,-.74,.235)
	var ribbon := Geo.new(knot)
	for side in [-1.,1.]:
		# 蝶翼在結心收緊，往兩端展開，邊緣回捲。
		var folds := []
		var colors := []
		for s: Array in [[.004,.016,.016,WINE],[.055,.046,.024,RED],[.116,.063,.037,RED],
				[.146,.066,.039,LIGHT],[.158,.053,.031,RED],[.162,.033,.019,WINE],[.159,0.,0.,WINE]]:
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
		var tie := Node3D.new()
		knot.add_child(tie)
		_ties.append(tie)
		var silk := Geo.new(tie)
		var tail := []
		for k in 13:
			var t := k/12.
			var row := []
			for i in 9:
				var w := i/4.-1.
				var u := t-.13*pow(t,5.)*(1.-absf(w))
				var x: float = side*(.016+.063*u)+w*(.032+.032*u)
				row.append(Vector3(x,-.218*u-.034*side*u-.010*sin(PI*u),.039+.264*u+.036*sin(PI*u)+.011*cos(PI*w)))
			tail.append(row)
		silk.grid(tail,[WINE,RED,LIGHT,RED,RED,RED,RED,RED,RED,RED,RED,RED,WINE])
		silk.finish_with_outline(.65,WINE)
	ribbon.ellipsoid(Vector3(0,.002,.044),Vector3(.048,.047,.039),RED)
	ribbon.finish_with_outline(.68,Color("490e2f"))
