extends RefCounted
## 臉部控制截面依次為高度、半寬、臉面最前方深度、後腦深度。
## 使用墨藍短髮修正版的下巴與下顎轉折，往上接到目前的眼線與髮際。
const Geo := preload("res://tools/tide_mage/mesh.gd")
const Portrait := preload("res://tools/tide_mage/portrait.gdshader")
# 下列參數共用於曲面、五官與比例檢查。順序為試衣間、坎蒂絲、夜蘭。
# x 為單眼中心離中線的距離，y 為眼線高度，z/w 是眼睛繪製區的半寬和半高。
const EYES := [
	Vector4(.0865,.210,.045,.036),
	Vector4(.087,.210,.042,.033),
	Vector4(.087,.210,.037,.031)
]
const MOUTH := [.096,.0895,.0895]
const Profile := [
	# 下巴前緣循弧線向後收，底面從尖端往頸部斜上，避免轉側時出現平底。
	Vector4(.026,.002,.165,.161), Vector4(.0275,.010,.175,.154),
	Vector4(.0315,.019,.184,.139), Vector4(.039,.034,.193,.116),
	Vector4(.049,.051,.198,.089), Vector4(.062,.070,.203,.056),
	Vector4(.083,.097,.210,.001), Vector4(.106,.125,.217,-.052),
	Vector4(.126,.144,.221,-.093), Vector4(.148,.160,.224,-.129),
	Vector4(.180,.179,.228,-.174), Vector4(.212,.196,.231,-.202),
	Vector4(.248,.212,.234,-.218), Vector4(.288,.220,.238,-.234),
	Vector4(.336,.226,.241,-.246), Vector4(.388,.225,.237,-.250),
	Vector4(.448,.212,.209,-.246), Vector4(.500,.176,.160,-.206),
	Vector4(.546,.110,.090,-.134), Vector4(.564,.044,.030,-.065),
	Vector4(.568,.001,-.018,-.020)
]


# 轉台側面中線的控制點 (高度, 深度)，由頦底往上。嘴線兩側各保留一個唇峰。
# 縱向用獨立的短弧，水平方向漸接既有臉頰。調整唇珠時不必挪動整圈下顎。
const SUN_ARC := [
	Vector2(.026,.159), Vector2(.0275,.166), Vector2(.0315,.171),
	Vector2(.039,.175), Vector2(.049,.1785), Vector2(.056,.181),
	Vector2(.065,.185), Vector2(.070,.189), Vector2(.076,.1945),
	Vector2(.082,.197), Vector2(.085,.197), Vector2(.0895,.1955),
	Vector2(.098,.203), Vector2(.103,.205), Vector2(.116,.209),
	Vector2(.122,.215), Vector2(.131,.233), Vector2(.138,.244),
	Vector2(.144,.246), Vector2(.164,.234), Vector2(.194,.227),
	Vector2(.213,.227), Vector2(.245,.234)
]
const MOON_ARC := [
	Vector2(.026,.187), Vector2(.0275,.197), Vector2(.0315,.203),
	Vector2(.039,.206), Vector2(.049,.2075), Vector2(.056,.2075),
	Vector2(.066,.206), Vector2(.071,.2065), Vector2(.077,.2105),
	Vector2(.083,.2145), Vector2(.0895,.214), Vector2(.097,.2208),
	Vector2(.103,.2212), Vector2(.114,.2198), Vector2(.122,.222),
	Vector2(.132,.234), Vector2(.140,.2425), Vector2(.144,.242),
	Vector2(.166,.231), Vector2(.194,.227), Vector2(.213,.227), Vector2(.245,.234)
]


# 黑短髮巫師。以鼻尖到頦底的高度為一單位，參考提供的頭部正中切面。
# 嘴縫高約 .55、頦前點高約 .25，頦前比鼻尖退 .45。保留原本的眼線及額頭。
const ROUND := 3
const ROUND_MOUTH := .0905
const ROUND_ARC := [
	Vector2(.026,.181),Vector2(.0268,.1847),Vector2(.029,.1876),
	Vector2(.033,.1901),Vector2(.039,.1925),Vector2(.046,.1946),
	Vector2(.054,.1955),Vector2(.061,.1953),Vector2(.067,.197),
	Vector2(.073,.2016),Vector2(.078,.2090),Vector2(.083,.2125),
	Vector2(.086,.2124),Vector2(.088,.2117),Vector2(ROUND_MOUTH,.2098),
	Vector2(.092,.2115),Vector2(.095,.2165),Vector2(.100,.2221),
	Vector2(.106,.22545),Vector2(.114,.2244),Vector2(.120,.2256),
	Vector2(.125,.2278),Vector2(.130,.2316),Vector2(.135,.2370),
	Vector2(.140,.2449),Vector2(.144,.248),Vector2(.148,.2468),
	Vector2(.155,.2416),Vector2(.169,.2326),Vector2(.185,.227),Vector2(.202,.226),
	Vector2(.218,.228),Vector2(.245,.234)
]


static func _arc(points: Array) -> Curve:
	var arc := Curve.new()
	for i in points.size():
		var v: Vector2 = points[i]
		var before: Vector2 = points[maxi(i-1,0)]
		var after: Vector2 = points[mini(i+1,points.size()-1)]
		var slope := (after.y-before.y)/(after.x-before.x)
		if (v.y-before.y)*(after.y-v.y)<0.:
			slope = 0.
		arc.add_point(v,slope,slope)
	return arc


# 用各區的半寬和半高正規化，讓兩個軸的弧度能分開調整。
static func _relief(dx: float, dy: float) -> float:
	return exp(-dx*dx-dy*dy)


# r 是離頦底的高度。根號項讓下巴在最低點以水平切線轉向喉嚨。
static func _under_jaw(r: float, person: int) -> float:
	if person==ROUND:
		# 頦底前半近水平，接近喉嚨時逐漸立起來，避免形成方形切角。
		var h := minf(r,.018)
		var z: float = _chin_base(r)-.386*sqrt(h)-1.74*h
		if r<=.018: return z
		return bezier_interpolate(z,z-.041,.029,.001,clampf((r-.018)/.039,0.,1.))
	if person==1:
		return SUN_ARC[0].y-.141*sqrt(r)-1.56*r-7.5*r*r
	# 夜蘭的下顎較平。上段以相同斜率接回 y=.083 的原始截面。
	const JOIN := .024
	const END := .057
	var h := minf(r,JOIN)
	var depth: float = MOON_ARC[0].y-.21*sqrt(h)-4.4*h+50.*h*h
	if r<=JOIN: return depth
	var tangent := -.105/sqrt(JOIN)-4.4+100.*JOIN
	var t := clampf((r-JOIN)/(END-JOIN),0.,1.)
	return bezier_interpolate(depth,depth+tangent*(END-JOIN)/3.,.027,.001,t)


# 只將頦底往前帶，頦前點和接到頸部的位置保持不動。
static func _chin_base(rise: float) -> float:
	return lerpf(ROUND_ARC[0].y,.166,smoothstep(0.,.018,rise))


# 圓頦的橫截面。用半橢圓把頦前面轉入兩側，再往後貼住喉部。
# 唇峰和唇下凹面只在中線附近起伏，避免整道唇紋橫跨下頰。
static func _jaw_depth(x: float, y: float, a: float, axis: float, back: float) -> float:
	var h := maxf(0.,y-Profile[0].x)
	var edge: float = _chin_base(h)-h*(.97+.09*smoothstep(.056,.128,y))
	var cheek := .195+.014*smoothstep(.060,.118,y)
	var base := lerpf(axis,cheek,smoothstep(.051,.077,y))
	var z := edge+(base-edge)*a
	if a<0.:
		var rear := lerpf(_under_jaw(h,ROUND),back,smoothstep(.071,.083,y))
		return z+(rear-2.*edge+base)*a*a
	# 頰面從鼻翼外側慢慢收回，眼眶和下巴接回原來的曲面。
	var mid := smoothstep(.080,.139,y)*(1.-smoothstep(.152,.185,y))
	z += (.006*smoothstep(.026,.056,y)+.071*smoothstep(.082,.181,y))*a*(1.-a*a)
	z -= .0075*mid*smoothstep(.019,.059,x)*smoothstep(0.,.42,a)
	var relief := 0.
	if y<.082:
		# 在唇頦溝保留既有曲面，避免改到頦尖。
		relief = (axis-base)*_relief(x/.025,0.)+.003*_relief((x-.019)/.012,(y-.085)/.005)
		relief -= .003*_relief((x-.030)/.010,(y-.091)/.006)
	if y>.076 and y<.122:
		relief = lerpf(relief,_lips(x,y,axis,base),smoothstep(.076,.082,y))
	if y>.108:
		relief = lerpf(relief,_nose(x,y,axis,base),smoothstep(.108,.122,y))
	# 鼻翼到嘴角共用一道緩坡，避免在兩組截面交接處形成凸脊。
	relief -= .0030*_relief((x-.063)/.039,(y-.116)/.018)*smoothstep(.015,.041,x)
	# 鼻底外側和下唇兩端朝頰面展開，斜看時不讓臉頰越過唇緣。
	var side := .0031*_relief((x-.019)/.009,(y-.119)/.012)
	side += .0041*_relief((x-.020)/.009,(y-.085)/.012)
	relief += side*smoothstep(.009,.018,x)
	return z+relief*smoothstep(.10,.55,a)


# 中線兩側分別塑出唇峰。唇縫略向上彎，在嘴角前回到水平。
static func _lips(x: float, y: float, axis: float, base: float) -> float:
	var peak := _relief((x-.012)/.0075,0.)+_relief((x+.012)/.0075,0.)
	var seam: float = ROUND_MOUTH+.0022*peak
	var z := (axis-base)*_relief(x/.028,0.)
	z += .0026*peak*_relief(0.,(y-.103)/.006)
	# 人中兩側銜接唇峰，上唇與鼻底之間留一段微凹的轉面。
	z -= .0012*_relief(x/.006,(y-.102)/.0055)
	z += .0010*_relief((x-.008)/.0055,(y-.113)/.009)
	z -= .0023*_relief(x/.033,(y-seam)/.0026)*smoothstep(.001,.010,x)
	z -= .0054*_relief((x-.034)/.008,(y-ROUND_MOUTH)/.0035)
	# 唇峰外逐漸收回頰面，斜側仍看得到上唇的前緣和嘴角的小凹口。
	z += .0014*_relief((x-.054)/.028,(y-.084)/.017)*smoothstep(.024,.052,x)
	z -= .0060*_relief((x-.057)/.025,(y-.0905)/.0046)*smoothstep(.022,.043,x)
	z += .0014*_relief((x-.014)/.011,(y-.085)/.005)
	# 下唇下緣往唇頦溝緩收，嘴角不跟著往前推。
	z += .0009*_relief(x/.016,(y-.081)/.0055)
	z -= .0026*_relief((x-.032)/.011,(y-.084)/.005)
	return z


# 鼻尖下方收窄成鼻小柱，兩側先凹再抬升到鼻翼，逐步融入頰面。
static func _nose(x: float, y: float, axis: float, base: float) -> float:
	var tip := smoothstep(.129,.144,y)
	var radius := lerpf(.017,.0095,smoothstep(.117,.133,y))+.0077*tip
	var bridge := .010*_relief(x/.021,0.)
	var z := bridge+(axis-base-.010)*_relief(x/radius,0.)
	z += .0014*_relief((x-.008)/.006,(y-.141)/.007)*smoothstep(0.,.006,x)
	# 鼻翼向外略抬，外緣緩緩收回頰面。
	var wing := .135+.003*smoothstep(.011,.021,x)
	z += .0083*_relief((x-.015)/.0059,(y-wing)/.0065)
	z += .003*_relief((x-.005)/.004,(y-.134)/.006)*smoothstep(0.,.003,x)
	z -= .0053*_relief((x-.010)/.0044,(y-.132)/.0032)
	z -= .0088*_relief((x-.025)/.0115,(y-.143)/.010)
	return z


static func _point(row: Vector4, angle: float, person: int, offset := 0.) -> Vector3:
	var round_chin := person==ROUND
	if round_chin: person = 2
	var mouth: float = MOUTH[person]
	var x := row.y*sin(angle)
	var y := row.x
	var a := cos(angle)
	var z := lerpf(row.w,row.z,.5+.5*a)
	# 收斂頭帶下方的顱頂，避免窄版髮冠在側面穿透頭皮。
	if person==1:
		var under_band := smoothstep(.251,.421,y)
		x *= 1.-.074*under_band
		z *= 1.-.067*under_band
	elif person==2:
		# 頭頂、後腦和側鬢一起收，眼帶與鼻唇的前面保留原本的投影位置。
		var cap := smoothstep(.217,.380,y)
		var temple := .055*_relief((y-.293)/.049,(z-.089)/.11)
		x *= 1.-(.052+.095*cap+temple)*smoothstep(.110,.190,absf(x))
		z *= 1.-.15*maxf(cap,(1.-smoothstep(-.138,.122,z))*smoothstep(.044,.166,y))
		y -= .054*smoothstep(.293,.576,y)
	# 頦底的前後截面一起收，鼻翼和嘴角只在正面修形。
	var width := lerpf(.072 if person==1 else .052,.029,smoothstep(.116,.14,y))
	z += offset*lerpf(1.,_relief(x/width,0.)*smoothstep(.0,.53,a),smoothstep(.039,.084,y))
	if a > 0.:
		var cx := absf(x)
		# 眼帶在中央較平，外眼角向後轉。兩端平滑接回側臉。
		var mask := smoothstep(.058,.152,y)*(1.-smoothstep(.267,.365,y))
		var plane := sin(2.*angle)
		z += plane*plane*(.017*mask+.007*_relief(0.,(y-.115)/.037))
		var socket := -.010*_relief((cx-EYES[person].x)/.066,(y-.220)/.032)
		var brow := .005*_relief((cx-.093)/.072,(y-.262)/.030)
		var cheek := .011*_relief((cx-.112)/.065,(y-.168)/.039)
		var wing := .003*_relief((cx-.015)/.014,(y-.140)/.010)
		if person==0:
			# 試衣間小法師沿用原本的臉部起伏。
			var bridge := .013*_relief(x/.026,(y-.181)/.046)
			var nose := .015*_relief(x/.019,(y-.144)/(.024 if y>.144 else .0135))
			var upper := .0048*_relief(x/.032,(y-mouth-.006)/.0085)
			var lower := .0038*_relief(x/.027,(y-mouth+.007)/.0075)
			var chin := .0011*_relief(x/.032,(y-.053)/.014)-.0011*_relief(x/.025,(y-mouth+.019)/.011)
			upper -= .0045*_relief(x/.062,(y-.09)/.024)
			chin += .0018*_relief(x/.047,(y-.046)/.017)
			z += (socket+brow+cheek+bridge+nose+wing+upper+lower+chin)*smoothstep(.0,.53,a)
		else:
			# 中線曲線已經包含鼻唇起伏。眼尾順著眼窩繞向太陽穴。
			z += (socket+brow+cheek+wing*.52)*smoothstep(.0,.53,a)
			z -= .016*smoothstep(.050,.132,cx)*_relief(0.,(y-.212)/.064)*smoothstep(.0,.48,a)
	# 正面維持原有的下顎寬度。
	if person==1:
		# 嘴角下留一段較飽滿的下顎，再收向短圓的頦尖。
		var taper := .073*smoothstep(.026,.043,y)*(1.-smoothstep(.060,.169,y))
		var jaw := .054*_relief((y-.062)/.018,0.)
		var tip_taper := .046*_relief((y-.039)/.012,0.)
		# a 是截面角度的餘弦，兩側放寬，前後沿用原有的縱向輪廓。
		x *= 1.-taper-tip_taper+jaw*(1.-a*a)
	elif person==2:
		if round_chin:
			# 正面沿兩側收尖，保持頦尖與唇頦溝的側面厚度。眼眶以上沿用原造型。
			x *= 1.-.104*(1.-smoothstep(.052,.152,y))-.056*_relief((y-.033)/.012,0.)
			var cheek := smoothstep(.075,.137,y)*(1.-smoothstep(.137,.195,y))
			x *= 1.-.087*cheek*smoothstep(.036,.106,absf(x))
			if y<.185:
				var jaw := _jaw_depth(absf(x),y,a,row.z+offset,row.w)
				z = lerpf(jaw,z,smoothstep(.118,.185,y))
			# 斜側的輪廓取決於兩側深度。保留正面半寬及鼻唇中線，
			# 把原本在眼下凸出的顴面接回眼尾，讓下頰有一段圓弧再收至頦尖。
			if a>0. and y<.275:
				var lateral := smoothstep(.023,.085,absf(x))*smoothstep(.0,.55,a)
				var socket_edge := _relief((absf(x)-.123)/.035,(y-.212)/.034)
				var orbital := _relief((absf(x)-.090)/.077,(y-.173)/.028)
				z += lateral*(.008*socket_edge-.020*orbital)
				z += .005*_relief((absf(x)-.069)/.038,(y-.093)/.036)*lateral
			x *= 1.-.18*pow(maxf(-a,0.),2.)*smoothstep(.026,.049,y)*(1.-smoothstep(.065,.125,y))
			return Vector3(x,y,z)
		x *= 1.-.132*smoothstep(.026,.039,y)*(1.-smoothstep(.062,.138,y))
		# 下顎往喉部延長時，內側稍收窄，正面最寬處不動。
		var inside := maxf(0.,-a)
		x *= 1.-.40*inside*inside*smoothstep(.026,.049,y)*(1.-smoothstep(.065,.125,y))
	# 下顎底從圓弧轉成上斜的曲面。後方用同一條連續曲線，避免頦下出現階梯。
	if person!=0 and y<.10:
		var rise := maxf(y-Profile[0].x,0.)
		var rear := _under_jaw(rise,person)
		var source := row.w+offset*(1.-smoothstep(.039,.084,y))
		# 最下方的細環從前到後一起內插，避免後緣穿過側緣。
		var blend := lerpf(.5-.5*a,smoothstep(.0,.94,-a),smoothstep(.032,.053,y))
		if person==2:
			# 中線的延伸在下頜兩側淡出，斜看仍保有窄頦。
			blend = lerpf(blend,pow(maxf(0.,-a),2.),smoothstep(.027,.046,y))
		var weight := 1.-smoothstep(.066,.10,y) if person==1 else 1.-smoothstep(.071,.083,y)
		z += (rear-source)*blend*weight
	return Vector3(x,y,z)


# 先定鼻唇中線，再讓鼻根和眼窩一起後收。放在 _point 裡會被中線校正反向抵銷。
static func _orbit(point: Vector3, facing: float) -> float:
	if facing<=0. or point.y<=.14 or point.y>=.36: return 0.
	var x := absf(point.x)
	var band := smoothstep(.14,.208,point.y)*(1.-smoothstep(.213,.36,point.y))
	var inset := .017+.024*smoothstep(0.,.051,x)-.010*smoothstep(.060,.123,x)
	# 在眼球中央補回弧度，向鼻根與外眼角收平，不將整圈眼眶推到頦底前。
	inset -= .010*smoothstep(.013,.068,x)*(1.-smoothstep(.080,.128,x))
	return inset*band*(1.-smoothstep(.128,.19,x))*smoothstep(0.,.48,facing)


# 森林近拍的下顎半寬。用一條連續曲線銜接下巴與面頰，避免嘴角外側的折角。
const FIELD_JAW := [
	Vector2(.026,.0017),Vector2(.0275,.0102),Vector2(.029,.0148),
	Vector2(.033,.0228),Vector2(.039,.0319),Vector2(.049,.0461),
	Vector2(.061,.0623),Vector2(.083,.0872),Vector2(.106,.1108),
	Vector2(.136,.1344),Vector2(.16,.152),Vector2(.18,.167),Vector2(.20,.179)
]


# 轉台和試衣間取用同一份曲面，不包含膚色、眼型、表情或配件。
static func sculpt(person: int, forest := false) -> ArrayMesh:
	var skin := Geo.new(null,"skin")
	assert(person==ROUND or (person>=0 and person<EYES.size()))
	var arc := _arc(SUN_ARC if person==1 else MOON_ARC) if person!=0 else null
	if person==ROUND: arc = _arc(ROUND_ARC)
	var jaw_line := _arc(FIELD_JAW) if forest and person==ROUND else null
	var rows := []
	var last := Profile.size()-1
	for i in last:
		var a: Vector4 = Profile[maxi(0,i-1)]
		var b: Vector4 = Profile[i]
		var c: Vector4 = Profile[i+1]
		var d: Vector4 = Profile[mini(last,i+2)]
		var count := 10 if b.x>=.039 and b.x<=.248 else 5
		if arc and b.x<.148:
			count = 24
		for n in count:
			var row := []
			var section := b.cubic_interpolate(c,a,d,float(n)/count)
			var offset := 0.
			if arc and section.x<.245:
				var depth := arc.sample(section.x)
				offset = (depth-_point(section,0.,person).z)*(1.-smoothstep(.218,.245,section.x))
			# 在鼻翼與唇峰附近集中頂點，保持環的頂點總數和下巴拓撲。
			var detail := 0.
			if person==ROUND:
				detail = smoothstep(.075,.091,section.x)*(1.-smoothstep(.157,.192,section.x))
			var widen := 0.
			if jaw_line and section.x<.18:
				var width := _point(section,PI*.5,person,offset).x
				widen = (jaw_line.sample(section.x)-width)*(1.-smoothstep(.154,.18,section.x))
				var chin := smoothstep(.026,.036,section.x)*(1.-smoothstep(.036,.061,section.x))
				var cheek := smoothstep(.061,.102,section.x)*(1.-smoothstep(.102,.136,section.x))
				widen += .0024*chin+.0020*cheek
			for k in 161:
				var angle := TAU*k/160.
				if detail>0.:
					var arc_angle := angle if angle<=PI else angle-TAU
					angle -= .78*detail*arc_angle*_relief(arc_angle/.52,0.)
				var point := _point(section,angle,person,offset)
				if person==ROUND:
					point.z -= _orbit(point,cos(angle))
				if widen!=0.:
					# 嘴角外側略有頰肉，中央的鼻翼和唇峰不移動。
					var side := smoothstep(.012,.067,absf(point.x))
					point.x += sin(angle)*widen*lerpf(1.,side,smoothstep(.048,.08,point.y))
				row.append(point)
			rows.append(row)
	var lid := []
	for k in 161: lid.append(_point(Profile[last],TAU*k/160.,person))
	rows.append(lid)
	skin.grid(rows,Color.WHITE)
	# 正面法線與球面法線混合，消除側面輪廓線折痕與雙線。
	var center_sphere := Vector3(0.,.23,-.01)
	for idx in skin._v.size():
		var v: Vector3 = skin._v[idx]
		if person==ROUND and v.y<.195:
			# 下頰受光面沿下顎上揚，轉進頦底時恢復實際曲面。
			var rim: float = .028+.60*(_chin_base(v.y-.026)-v.z)
			var jaw := smoothstep(rim-.013,rim+.028,v.y)
			var cheek := Vector3(v.x,.29*(v.y-.130),v.z-.033).normalized()
			var weight := smoothstep(.024,.071,absf(v.x))*(1.-smoothstep(.143,.195,v.y))
			skin._n[idx] = skin._n[idx].lerp(cheek,.71*jaw*weight).normalized()
		if v.z > .03:
			var sphere := (v-center_sphere).normalized()
			var softness := lerpf(.23,.62,smoothstep(.125,.205,absf(v.x)))
			if person==ROUND:
				softness *= smoothstep(.068,.173,v.y)*smoothstep(.030,.067,v.z)
			skin._n[idx] = skin._n[idx].lerp(sphere,softness).normalized()
	return skin.bake()


static func apply_shape(face: ShaderMaterial, shape_id: int) -> void:
	face.set_shader_parameter("face_shape",shape_id)
	if face.next_pass is ShaderMaterial:
		face.next_pass.set_shader_parameter("soften_features",shape_id==ROUND)
	face.set_shader_parameter("mouth_y",ROUND_MOUTH if shape_id==ROUND else MOUTH[shape_id])


static func attach(head: Node3D, person := 0, shape_id := -1, forest := false) -> ShaderMaterial:
	if shape_id<0: shape_id = person
	var face := ShaderMaterial.new()
	face.shader = Portrait
	face.set_shader_parameter("person",person)
	face.set_shader_parameter("eye_region",EYES[person])
	var shape := MeshInstance3D.new()
	shape.name = "Portrait"
	shape.mesh = sculpt(shape_id,forest)
	head.add_child(shape)
	# 近拍輪廓比身體的描邊細，讓唇線與頦下的轉折在轉頭時保持連續。
	var silhouette := ShaderMaterial.new()
	silhouette.shader = Geo.Contour
	silhouette.set_shader_parameter("weight",.34)
	silhouette.set_shader_parameter("ink",Color("94524f") if person==1 else Color("a95b60"))
	silhouette.set_shader_parameter("depth_bias",.72)
	if forest:
		silhouette.set_shader_parameter("ink",Color("914f55"))
		silhouette.set_shader_parameter("weight",.29)
	face.next_pass = silhouette
	apply_shape(face,shape_id)
	shape.material_override = face
	var ears := Geo.new(head,"skin")
	var skin_tint := Color("d49670") if person==1 else Color("f8d6c2")
	var concha := Color("ab5e47") if person==1 else Color("df9e90")
	for side:float in [-1.,1.]:
		var center := Vector3((.193 if person==1 else (.186 if person==2 else .208))*side,.190,.013)
		var axis := Vector3(0,0,-.34*side)
		if person==2: center.z += .002
		ears.ellipsoid(center,Vector3(.032,.054,.029),skin_tint,22,13,axis)
		ears.ellipsoid(center+Vector3(.012*side,.001,.025),Vector3(.015,.034,.007),concha,18,9,axis)
		var curl := []
		for k in 13:
			var f := .29+3.17*k/12.
			curl.append(center+Vector3(side*(.015+.007*sin(f)),.003+.019*cos(f),.032))
		ears.tube(curl,.0034,skin_tint.lightened(.08),6)
	ears.finish()
	return face
