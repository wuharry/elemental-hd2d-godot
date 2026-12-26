extends "res://tools/tide_mage/wizard_hat.gd"
## 與法師共用頭部掛點，帽口沿兩鬢繞到頸後。赤翎只戴簪子。
var variant := 0
const INDIGO := Color("2c2346")
const LOW := Color("181626")
const PLUM := Color("514267")
const STITCH := Color("b18a58")
const SILVER := Color("d6eefb")


func build() -> void:
	_crown = Node3D.new()
	_crown.name = "Plume" if variant else "Cowl"
	add_child(_crown)
	if variant:
		_plume()
	else:
		_cowl()


func pose(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	# 兜帽的內襯貼合黑髮，僅讓獨立的羽簪輕晃。
	if variant:
		_crown.rotation.z = -.48+.032*sin(t*2.3)+.11*motion*sin(stride-.92)-.15*sin(PI*roll)
		_crown.rotation.x = -.17-.08*sin(PI*cast)


func _cowl() -> void:
	var cloth := Geo.new(_crown)
	var gold := Geo.new(_crown,"metal")
	var rows := []
	var paints := []
	# 帽口反摺、金線與帽頂用同一片連續曲面。帽頂向左後垂下。
	for step: Array in [[-.028,-.056,LOW],[-.026,-.021,LOW],[-.019,-.005,INDIGO],
			[-.012,.000,STITCH],[.001,.004,GOLD],[.011,.005,STITCH],[.016,.004,LOW],
			[.027,.004,PLUM],[.045,.001,INDIGO],[.07,0.,INDIGO],[.11,0.,INDIGO],
			[.17,0.,PLUM],[.23,0.,INDIGO],[.30,0.,INDIGO],[.38,0.,INDIGO],[.46,0.,PLUM],
			[.54,0.,INDIGO],[.61,0.,INDIGO],[.68,0.,INDIGO],[.75,0.,PLUM],[.82,0.,PLUM],
			[.87,0.,INDIGO],[.91,0.,INDIGO],[.95,0.,INDIGO],[.975,0.,PLUM],[1.,0.,INDIGO]]:
		var row := []
		var colors := []
		for i in 97:
			var a := TAU*(i-48)/96.
			var u := sin(a)
			var v := cos(a)
			# 帽口從眉側向耳後退，側面能看見眼尾、鼻尖和嘴線。
			var front := 1.-smoothstep(.95,1.64,absf(a))
			var rim := lerpf(-.068+.014*v-.061*pow(maxf(0.,-v),14),.455-.085*absf(u)+.046*pow(maxf(0.,v),22),front)
			var t: float = step[0]
			var y := lerpf(rim,.755,t)
			var dome := smoothstep(.36,.755,y)
			var width := sqrt(maxf(0.,1.-pow(maxf(0.,y-.394)/.361,1.65)))
			var fold := .014*sin(3.*a+13.*y)+.006*cos(7.*a-8.*y)
			var radius := (.353+fold)*width+float(step[1])-.056*(1.-smoothstep(-.07,.16,y))
			var peak := smoothstep(.627,.755,y)
			var x := radius*u-.113*peak
			var z := (radius+.072*width*front+.044*width*(1.-front))*v-.025-.108*peak
			z += .048*front*pow(maxf(0.,v),6)*(1.-dome)
			row.append(Vector3(x,y,z))
			var tint: Color = step[2]
			colors.append(tint.lerp(LOW,.38*smoothstep(.12,.54,-v)*(1.-dome)) if t>.02 else tint)
		rows.append(row)
		paints.append(colors)
	cloth.grid(rows,paints)
	# 帽沿雙道滾邊。金線後的明暗間隔留下布邊厚度。
	gold.tube(rows[4],.0052,GOLD)
	gold.tube(rows[7].slice(34,63),.0036,STITCH)
	# 帽背的菱形金繡直接沿弧面取樣，跟著兜帽轉動。
	for k in [0,1]:
		var path := []
		var corners := [Vector2(0,.365),Vector2(.096,.234),Vector2(0,.103),
				Vector2(-.096,.234),Vector2(0,.365)]
		for index in 4:
			for n in 11:
				var xy: Vector2 = corners[index].lerp(corners[index+1],n/10.)
				xy = xy.lerp(Vector2(0,.234),.37*k)
				var a := PI-asin(xy.x/.353)
				var fold := .014*sin(3.*a+13.*xy.y)+.006*cos(7.*a-8.*xy.y)
				var z := (.397+fold)*cos(a)-.031
				path.append(Vector3(xy.x,xy.y,z))
		gold.tube(path,.006 if not k else .0035,GOLD if not k else STITCH)
	gold.ellipsoid(Vector3(0,.232,-.424),Vector3(.015,.034,.014),SILVER,6,4)
	cloth.finish_with_outline(.87,LOW)
	gold.finish_with_outline(.42,LOW)
	# 月牙配小菱墜，向外斜掛在帽口一側。
	var pin := Node3D.new()
	_crown.add_child(pin)
	pin.position = Vector3(.245,.480,.326)
	pin.rotation = Vector3(-.43,.66,.42)
	var moon := Geo.new(pin,"metal")
	moon.ellipsoid(Vector3(0,0,-.026),Vector3(.059,.062,.042),LOW,16,8)
	var pts := []
	for i in 33:
		var a := lerpf(.98,TAU-.98,i/32.)
		var r := .093
		var thick := .046*pow(maxf(0.,sin(i*PI/32.)),.76)
		var center := Vector3(cos(a),sin(a),0.)
		var p := center*r
		pts.append([p,p-center*thick*.42+Vector3.BACK*.018,p-center*thick])
	moon.grid(pts,SILVER)
	moon.ellipsoid(Vector3(.009,-.004,.006),Vector3(.022,.031,.017),GOLD,8,4)
	moon.finish_with_outline(.73,LOW)


func _plume() -> void:
	_crown.position = Vector3(.212,.365,.169)
	var feather := Geo.new(_crown)
	var metal := Geo.new(_crown,"metal")
	for i in 3:
		var rows := []
		var colors := []
		var mid := []
		var axis := Vector3(.18+.5*i,.94-.31*i,-.3).normalized()
		var cross_section := Vector3(-axis.y,axis.x,0.).normalized()
		for j in 17:
			var t := j/16.
			var center := axis*(.27-.038*i)*t+Vector3(-.048,.012,-.082)*t*t
			var width := (.044-.004*i)*pow(maxf(0.,sin(PI*t)),.63)
			var notch := .42 if j in [8,11] else 1.
			var ridge := center+Vector3.BACK*.011
			ridge.z += .008*i
			mid.append(ridge)
			rows.append([center-cross_section*width*notch,ridge,center+cross_section*width])
			colors.append([WINE,RED,LIGHT] if i!=1 else [INDIGO,PLUM,EDGE])
		feather.grid(rows,colors)
		metal.tube(mid,.0026,GOLD)
	metal.ellipsoid(Vector3(0,0,.021),Vector3(.057,.062,.024),GOLD,8,5)
	feather.ellipsoid(Vector3(0,0,.034),Vector3(.045,.049,.024),WINE,8,5)
	metal.ellipsoid(Vector3(0,0,.058),Vector3(.020,.039,.01),Color("ffe391"),4,4)
	feather.finish_with_outline(.68,LOW)
	metal.finish_with_outline(.58,LOW)
