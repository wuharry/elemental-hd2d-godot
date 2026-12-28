extends RefCounted
## 動漫比例的頭。先定頦尖、下顎角、顴骨這些骨點，輪廓由骨點拉出圓滑的曲線，五官再放上去。
## 三種臉型共用五官和頭骨，只差腮的寬窄和頦尖的高低。改完用 tools/tide_mage/proportions.gd 量。
const Geo := preload("res://tools/tide_mage/mesh.gd")
const Paint := preload("res://tools/anime_mage/anime_face.gdshader")
const Outline := preload("res://tools/anime_mage/anime_outline.gdshader")
const MOUTH := .0845
const CHIN := .021 # 標準臉型的頦尖
# 曲線和五官都用「設計高度」描述，tall() 換算成實際高度：眉毛以下拉長，額頭壓低，頭頂保留圓弧。
# 頭髮和髮飾用同一個換算，改這幾個數字整顆頭會一起變。ORIGIN 是縮放的起點，材質裡有同一個數字。
const ORIGIN := .028
const STRETCH := 1.07
const FOREHEAD := [Vector2(.25,STRETCH),Vector2(.31,.48),Vector2(.37,.48),Vector2(.45,.84),Vector2(.80,.84)] # 高度、縮放率
const COLUMNS := 200
enum { ROUND, SHARP, STANDARD }
const NAMES := ["圓潤","俐落","標準"]
# eye 是單眼中心的左右距離、高度、半寬、半高。jaw 是腮的寬窄，chin 是頦尖往上收的量。
const FORMS := [
	{"jaw":.050,"chin":.0055,"eye":Vector4(.0785,.1930,.0462,.0336)},
	{"jaw":-.040,"chin":-.0020,"eye":Vector4(.0785,.1930,.0454,.0286)},
	{"jaw":0.,"chin":.0020,"eye":Vector4(.0785,.1930,.0458,.0312)}
]

# 頭皮：高度、半寬、最寬處的深度、前緣、後緣。頭髮以它為準往外疊，改臉型不會動到髮型。
const SCALP := [
	[.215,.1585,-.0079,.1824,-.1822],[.250,.1632,-.0084,.1938,-.2038],[.290,.1690,-.0090,.2019,-.2176],
	[.340,.1725,-.0096,.1982,-.2205],[.390,.1690,-.0101,.1869,-.2154],[.440,.1575,-.0106,.1651,-.1975],
	[.490,.1315,-.0112,.1278,-.1638],[.530,.0950,-.0116,.0799,-.1144],[.555,.0500,-.0119,.0233,-.0517],[.565,.0030,-.0120,-.0120,-.0120]
]
const TEMPLE := .240 # 這個高度以上，頭骨和頭皮用同一組數字

# 以下都是 (高度, 數值)。
# 正面半寬。頦尖小而圓，腮在鼻子高度轉直，臉頰最寬處在眼線。
const WIDTH := [
	Vector2(.0210,.0000),Vector2(.0235,.0175),Vector2(.0280,.0270),Vector2(.0400,.0460),Vector2(.0580,.0735),Vector2(.0845,.1070),
	Vector2(.1000,.1210),Vector2(.1200,.1345),Vector2(.1400,.1435),Vector2(.1600,.1490),Vector2(.1800,.1512),
	Vector2(.2000,.1515),Vector2(.2200,.1540)
]
# 下顎線，也就是截面最寬處的深度。由頦尖往後斜升約 40 度，到下顎角轉直。
const JAW := [
	Vector2(.0210,.1420),Vector2(.0300,.1270),Vector2(.0550,.0940),Vector2(.0845,.0610),
	Vector2(.1000,.0500),Vector2(.1200,.0425),Vector2(.1900,.0420)
]
# 臉面最前方，不含鼻唇。鼻子兩側要比鼻尖低得夠多，轉到斜側時最前面才會是鼻子，不是臉頰。
const FRONT := [
	Vector2(.0210,.1430),Vector2(.0240,.1560),Vector2(.0300,.1622),Vector2(.0400,.1662),
	Vector2(.0550,.1700),Vector2(.0700,.1735),Vector2(.0845,.1750),Vector2(.1000,.1745),Vector2(.1200,.1735),
	Vector2(.1500,.1750),Vector2(.1850,.1775),Vector2(.2200,.1836)
]
# 正中線：頦前、唇、鼻尖、鼻根、額頭。鼻尖小而微翹，嘴唇和下巴依序往後收。
const MIDLINE := [
	Vector2(.0210,.1430),Vector2(.0240,.1565),Vector2(.0290,.1626),Vector2(.0360,.1666),
	Vector2(.0440,.1686),Vector2(.0520,.1693),Vector2(.0590,.1692),Vector2(.0650,.1704),
	Vector2(.0710,.1748),Vector2(.0765,.1790),Vector2(.0805,.1794),Vector2(.0830,.1790),
	Vector2(.0860,.1822),Vector2(.0900,.1845),Vector2(.0945,.1845),Vector2(.1000,.1851),
	Vector2(.1055,.1883),Vector2(.1095,.1945),Vector2(.1135,.2015),Vector2(.1170,.2055),
	Vector2(.1205,.2068),Vector2(.1240,.2052),Vector2(.1300,.2010),Vector2(.1400,.1962),
	Vector2(.1530,.1922),Vector2(.1680,.1896),Vector2(.1850,.1884),Vector2(.2020,.1896),
	Vector2(.2200,.1930),Vector2(.2400,.1975),Vector2(.2650,.2010),Vector2(.2950,.2020)
]
# 中線起伏往兩側淡出的半寬。鼻子只佔一窄條。
const SPREAD := [
	Vector2(.0210,.0260),Vector2(.0450,.0360),Vector2(.0655,.0340),Vector2(.0800,.0260),
	Vector2(.0950,.0220),Vector2(.1050,.0145),Vector2(.1150,.0120),Vector2(.1240,.0112),
	Vector2(.1400,.0130),Vector2(.1700,.0175),Vector2(.2200,.0300),Vector2(.2650,.0600),Vector2(.2950,.0700)
]
# 截面最後面：先是下顎底面，過了下顎角貼著後頸往上，到髮際線才往後鼓成後腦。
const REAR := [
	Vector2(.0210,.1410),Vector2(.0240,.1270),Vector2(.0300,.1100),Vector2(.0550,.0700),Vector2(.0845,.0260),
	Vector2(.1000,.0000),Vector2(.1200,-.0300),Vector2(.1400,-.0530),Vector2(.1600,-.0780),Vector2(.1800,-.1130),Vector2(.2000,-.1520),Vector2(.2200,-.1850)
]
# 截面由正面轉到側面的方式。2 是橢圓；臉頰一帶較方，正面才夠平，轉到斜側時遠側的眼睛和臉頰都還看得到。
const POWER := [
	Vector2(.0210,2.),Vector2(.0500,1.95),Vector2(.0800,2.35),Vector2(.1120,2.6),Vector2(.1500,2.6),
	Vector2(.2000,2.9),Vector2(.3000,2.5),Vector2(.4200,2.15),Vector2(.5650,2.15)
]


# 逐點單調的三次曲線，控制點之間不會多出波浪。
# rounded 的橫軸改用離頦尖距離的平方根，曲線收到底是圓的，不是尖角或平底。
class Line:
	var x := PackedFloat32Array()
	var y := PackedFloat32Array()
	var slope := PackedFloat32Array()
	var rounded := false

	func _init(points: Array, from_chin := false) -> void:
		rounded = from_chin
		for v: Vector2 in points:
			x.append(_along(v.x))
			y.append(v.y)
		var last := x.size()-1
		var chord := PackedFloat32Array()
		for i in last: chord.append((y[i+1]-y[i])/(x[i+1]-x[i]))
		for i in x.size():
			if i==0 or i==last: slope.append(chord[mini(i,last-1)])
			elif chord[i-1]*chord[i]<=0.: slope.append(0.)
			else:
				var before := x[i]-x[i-1]
				var after := x[i+1]-x[i]
				slope.append((after*chord[i-1]+before*chord[i])/(before+after))

	func _along(v: float) -> float:
		return sqrt(maxf(0.,v-CHIN)) if rounded else v

	func at(spot: float) -> float:
		var v := _along(spot)
		var last := x.size()-1
		if v<=x[0]: return y[0]
		if v>=x[last]: return y[last]
		var i := clampi(x.bsearch(v)-1,0,last-1)
		var span := x[i+1]-x[i]
		var t := (v-x[i])/span
		var t2 := t*t
		var t3 := t2*t
		return (2.*t3-3.*t2+1.)*y[i]+(t3-2.*t2+t)*span*slope[i]+(3.*t2-2.*t3)*y[i+1]+(t3-t2)*span*slope[i+1]


static var _lines := {}
static var _scalp: Array[Line] = []
static var _form: Dictionary = FORMS[STANDARD]
static var _eye: Vector4 = FORMS[STANDARD].eye


static func line(key: String) -> Line:
	if _lines.is_empty():
		var face := {"width":WIDTH,"jaw":JAW,"front":FRONT,"rear":REAR}
		for i in 4:
			var above := SCALP.filter(func(row: Array) -> bool: return row[0]>TEMPLE).map(func(row: Array) -> Vector2: return Vector2(row[0],row[i+1]))
			_lines[face.keys()[i]] = Line.new(face.values()[i]+above,true)
		_lines.merge({"mid":Line.new(MIDLINE,true),"spread":Line.new(SPREAD,true),"power":Line.new(POWER,true)})
	return _lines[key]


# 頭皮在某個高度的半寬、最寬處的深度、前緣、後緣。耳朵以下沿用同一圈，頭髮才會垂直落下。
static func scalp(y: float) -> Vector4:
	if _scalp.is_empty():
		for i in 4: _scalp.append(Line.new(SCALP.map(func(row: Array) -> Vector2: return Vector2(row[0],row[i+1]))))
	return Vector4(_scalp[0].at(y),_scalp[1].at(y),_scalp[2].at(y),_scalp[3].at(y))


static func tall(y: float) -> float:
	if y<=ORIGIN: return y
	var top: Vector2 = FOREHEAD[0]
	var out := ORIGIN+(minf(y,top.x)-ORIGIN)*STRETCH
	for i in FOREHEAD.size()-1:
		var a: Vector2 = FOREHEAD[i]
		var b: Vector2 = FOREHEAD[i+1]
		if y<=a.x: break
		var d := minf(y,b.x)-a.x
		out += d*(a.y+.5*(b.y-a.y)*d/(b.x-a.x))
	return out


static func _bump(a: float, b: float) -> float:
	return exp(-a*a-b*b)


# 與 anime_eye.gdshaderinc 相同的眼瞼曲線。
static func _bow(x: float, peak: float, crest: float, a: Vector2, b: Vector2) -> float:
	var side := (peak-x)/(1.+peak) if x<peak else (x-peak)/(1.-peak)
	var edge := -.42 if x<peak else .24
	var c := a if x<peak else b
	return edge+(crest-edge)*pow(maxf(0.,1.-pow(clampf(side,0.,1.),c.x)),c.y)


static func upper(x: float) -> float:
	return _bow(x,.0,.92,Vector2(2.2,.66),Vector2(2.2,.80))


static func lower(x: float) -> float:
	return _bow(x,.15,-.88,Vector2(2.2,.90),Vector2(2.6,.85))


# 臉型只改眼線以下的半寬，頭髮貼著的上半部不變。
static func _half(y: float) -> float:
	return line("width").at(y)*(1.+_form.jaw*exp(-pow((y-.090)/.055,2)))


# 正面每一點的深度。先是平緩的蛋形，再加鼻唇中線、眼窩、顴頰。
static func surface(x: float, y: float) -> float:
	var half := _half(y)
	var axis := line("jaw").at(y)
	var front := line("front").at(y)
	var side := absf(x)
	var power := line("power").at(y)
	var round := pow(maxf(0.,1.-pow(minf(1.,side/half),power)),1./power)
	var z := axis+(front-axis)*round
	var fade := smoothstep(0.,.45,round)
	if y<.2950:
		z += (line("mid").at(y)-front)*_bump(side/line("spread").at(y),0.)*fade
	# 眼尾到太陽穴略收、臉頰鼓起，轉到斜側時外輪廓有起伏。
	z -= .0065*_bump((side-.128)/.030,(y-.214)/.030)*fade
	z += .0060*_bump((side-.100)/.040,(y-.138)/.028)*fade
	# 眼球比眼皮深，眼皮和睫毛才有厚度。
	var e := Vector2((side-_eye.x)/_eye.z,(y-_eye.y)/_eye.w)
	if absf(e.x)<1.2 and absf(e.y)<1.2:
		var ex := clampf(e.x,-1.,1.)
		var out := maxf(maxf(e.y-upper(ex),lower(ex)-e.y),(absf(e.x)-1.)*1.3)
		z -= .0058*(1.-smoothstep(-.30,.08,out))
	return z


# 前臉的頂點較密，五官附近的起伏才夠細。
static func _around(k: int) -> float:
	var a := TAU*k/COLUMNS
	return a-.38*sin(a)


static func _ring(y: float) -> Array:
	var half := _half(y)
	var axis := line("jaw").at(y)
	var rear := line("rear").at(y)
	var power := line("power").at(y)
	# 頦尖的高低只牽動嘴以下。
	var level: float = y+_form.chin*(1.-smoothstep(CHIN,.110,y))
	var ring := []
	for k in COLUMNS+1:
		var a := _around(k)
		var s := sin(a)
		var c := cos(a)
		if c>=0.:
			var r := pow(pow(absf(s),power)+pow(c,power),-1./power)
			var x := half*r*s
			ring.append(Vector3(x,level,surface(x,y) if c>.0001 else axis))
		else:
			ring.append(Vector3(half*s,level,axis+(axis-rear)*c))
	return ring


static func sculpt(shape := STANDARD) -> ArrayMesh:
	_form = FORMS[shape]
	_eye = _form.eye
	var g := Geo.new(null,"skin")
	var rows := []
	var tones := []
	var y := CHIN+.0002
	while y<.565:
		rows.append(_ring(y))
		y += minf(.0004+.10*(y-CHIN),.0021) if y<.262 else (.006 if y<.36 else .013)
	rows.append(_ring(.565))
	for row: Array in rows:
		var shades := []
		for k in COLUMNS+1:
			var v: Vector3 = row[k]
			# G 是下顎底面，從下顎線往內翻的那一片。A 是描邊粗細，眼窩和嘴唇裡面不描線，鼻子留細線。
			var under := smoothstep(.02,.22,-cos(_around(k)))*(1.-smoothstep(.105,.135,v.y))
			var inner := 0.
			if v.z>.10:
				inner = maxf(_bump((absf(v.x)-.0785)/.062,(v.y-.196)/.048),_bump(v.x/.040,(v.y-.082)/.020))
			shades.append(Color(0.,under,0.,1.-smoothstep(.12,.45,inner)))
		tones.append(shades)
		for i in row.size(): row[i].y = tall(row[i].y)
	g.grid(rows,tones)
	g._uv.resize(g._v.size())
	for s: float in [-1.,1.]: _lashes(g,s)
	_form = FORMS[STANDARD]
	_eye = _form.eye
	return g.bake()


# 上睫毛是一條順著眼瞼的弧形窄帶，越往眼尾越厚，尾端拉長成一道翹尾，上緣再分出兩束短尖。
static func _lashes(g: Geo, s: float) -> void:
	var rows := [[],[],[],[]]
	var shades := [[],[],[],[]]
	var uv := [[],[],[],[]]
	const COUNT := 40
	const REACH := 1.34
	for i in COUNT+1:
		var x := lerpf(-1.,REACH,float(i)/COUNT)
		var tail := smoothstep(.82,REACH,x)
		var cx := minf(x,1.)
		var thick := lerpf(.0030,.0112,smoothstep(-1.,.40,x))*(1.-smoothstep(.74,REACH,x))+.0002
		var sweep := .0115*pow(maxf(0.,(x-1.)/(REACH-1.)),1.25)
		var px := _eye.x+x*_eye.z
		for r in 4:
			var v: float = [0.,.34,.72,1.][r]
			var lift := lerpf(-.0014*(1.-tail),thick,v)+sweep
			var py := _eye.y+upper(cx)*_eye.w+lift
			var push: float = [.0004,.0044,.0038,.0006][r]*(1.-.6*tail)*smoothstep(-1.05,-.55,x)+.0006
			rows[r].append(Vector3(px*s,tall(py),_skin_depth(px,py)+push))
			shades[r].append(Color(1.,.60*smoothstep(.70,REACH,x),0.,0.))
			uv[r].append(Vector2(x,lift))
	_strip(g,rows,shades,uv)
	for spike: Array in [[.50,.0135,.95,.13],[.82,.0150,.62,.13]]:
		var root: float = spike[0]
		var length: float = spike[1]
		var angle: float = spike[2]
		var width: float = spike[3]
		var leaf := [[],[],[]]
		var leaf_shade := [[],[],[]]
		var leaf_uv := [[],[],[]]
		for i in 6:
			var t := i/5.
			for r in 3:
				var w: float = [-1.,0.,1.][r]
				var x := root+w*width*(1.-t)
				var foot := Vector2(_eye.x+x*_eye.z,_eye.y+upper(minf(x,1.))*_eye.w+.0060)
				var tip := Vector2(cos(angle),sin(angle))*length*t
				tip.y += .0016*t*t
				var at := foot+tip
				leaf[r].append(Vector3(at.x*s,tall(at.y),_skin_depth(at.x,at.y)+.0012+(.0036 if r==1 else .0010)*(1.-.4*t)))
				leaf_shade[r].append(Color(1.,.55*t,0.,0.))
				leaf_uv[r].append(Vector2(minf(x,1.),.0060+tip.y))
		_strip(g,leaf,leaf_shade,leaf_uv)


# 睫毛掛在皮膚表面，不跟著眼窩凹進去。
static func _skin_depth(x: float, y: float) -> float:
	var e := Vector2((x-_eye.x)/_eye.z,(y-_eye.y)/_eye.w)
	var z := surface(x,y)
	if absf(e.x)<1.2 and absf(e.y)<1.2:
		var ex := clampf(e.x,-1.,1.)
		var d := maxf(maxf(e.y-upper(ex),lower(ex)-e.y),(absf(e.x)-1.)*1.3)
		z += .0058*(1.-smoothstep(-.30,.08,d))
	return z


static func _strip(g: Geo, rows: Array, shades: Array, uv: Array) -> void:
	g.grid(rows,shades)
	for row: Array in uv: g._uv.append_array(PackedVector2Array(row))


# 嘴線的高度。下巴伸縮時嘴只跟著移動一點，表情才不會變。
static func mouth(shape: int) -> float:
	return MOUTH+FORMS[shape].chin*(1.-smoothstep(CHIN,.110,MOUTH))


# 五官畫在材質上，換臉型時和網格一起換。
static func fit(face: ShaderMaterial, shape: int) -> void:
	face.set_shader_parameter("eye_region",FORMS[shape].eye)
	face.set_shader_parameter("mouth_y",mouth(shape))


# 掛上頭部，回傳臉的材質。眨眼、表情、視線的參數名稱和試衣間相同，動作程式不用改。
static func attach(head: Node3D) -> ShaderMaterial:
	var face := ShaderMaterial.new()
	face.shader = Paint
	face.set_shader_parameter("stretch",STRETCH)
	fit(face,STANDARD)
	var contour := ShaderMaterial.new()
	contour.shader = Outline
	contour.set_shader_parameter("ink",Vector3(.62,.33,.34))
	contour.set_shader_parameter("weight",.46)
	contour.set_shader_parameter("depth_bias",.9)
	contour.set_shader_parameter("masked",true)
	face.next_pass = contour
	var shape := MeshInstance3D.new()
	shape.name = "Portrait"
	shape.mesh = sculpt()
	shape.material_override = face
	head.add_child(shape)
	return face
