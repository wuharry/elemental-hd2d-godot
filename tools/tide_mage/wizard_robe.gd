extends RefCounted
## 黑短髮小法師的短袍。用原稿的肩披、緞帶、琥珀釦和菱形襬紋，
## 沿用試衣間的關節、鞋楦和握杖點。+Z 面向前方。

const Geo := preload("res://tools/tide_mage/mesh.gd")
const Tailor := preload("res://tools/tide_mage/outfit.gd")
const Boots := preload("res://tools/tide_mage/boots.gd")
const LINING := Color("21162f")
const DARK := Color("332042")
const VELVET := Color("502960")
const VIOLET := Color("693b79")
const MAUVE := Color("8c559f")
const IRIS := Color("ac79c1")
const INDIGO := Color("3c2556")
const SATIN := Color("ce6174")
const PLUM := Color("520f2e")
const WINE := Color("892141")
const ROSE := Color("b53552")
const BRASS := Color("b4662c")
const GOLD := Color("ffc264")
const LIGHT := Color("fff0aa")
const SKIN := Color("f8d6c2")
const INK := Color("211937")
const DAMSON := Color("392047")
const TWILIGHT := Color("42326b")
const HEATHER := Color("926bac")
const GILT := Color("e5ad62")
const THREAD := Color("ebca8a")
const SKIRT_PIVOT := .058
const STRIDE_LIFT := .42

var cut := Tailor.new()
var _hem := Node3D.new()
var _skirt_joint: Node3D
var _ribbons: Array[Node3D] = []
var _cuffs: Array[Node3D] = []
var _hips: Array[Node3D] = []
var _shoulders: Array[Node3D] = []
var _cape: Array[MeshInstance3D] = []
var _skirt_panels: Array[MeshInstance3D] = []
var _layered_mantle := false


func build(j: Dictionary) -> void:
	_bodice(j.chest)
	_bow(j.chest)
	_waist(j.body)
	j.skirt.add_child(_hem)
	_skirt_joint = j.skirt.get_parent()
	_skirt(_hem)
	var boots := Boots.new()
	for s: int in [-1,1]:
		var suffix := "_r" if s < 0 else "_l"
		_shoulders.append(j["arm"+suffix].get_parent())
		_sleeve(j["arm"+suffix],j["fore"+suffix],s)
		_hand(j["hand"+suffix],s<0)
		_hips.append(j["thigh"+suffix].get_parent())
		_stocking(j["thigh"+suffix],j["shin"+suffix],s)
		boots._foot(j["foot"+suffix],true)


func pose(t: float, stride: float, motion: float, cast: float, roll: float, gesture := 0.) -> void:
	var tuck := smoothstep(.015,.264,roll)*(1.-smoothstep(.724,.976,roll))
	var spell := sin(PI*cast)
	# 前襬由抬得較高的大腿撐起。翻滾時裙骨本身也在旋轉，扣掉已經抬起的角度。
	var rise := 0.
	for hip in _hips:
		var leg := -hip.basis.y
		rise = maxf(rise,atan2(leg.z,-leg.y))
	var sweep := sin(stride-.58)*motion
	var pitch := maxf(0.,rise-.48)
	_hem.rotation = Vector3(-pitch-_skirt_joint.rotation.x,
			.056*sweep+.011*sin(2.2*t),.035*sweep)
	_hem.scale = Vector3(1.+.045*spell,1.-.19*tuck,1.+.05*motion)
	if _layered_mantle:
		# 收膝時裙骨向前轉，裙頭退回髖部，讓兩側褶量包住大腿。
		_hem.position = Vector3.UP*SKIRT_PIVOT+Vector3(0,-.077,-.008)*tuck
		_hem.scale.x += .09*tuck
		var anchor := clampf(pitch/STRIDE_LIFT,0.,1.)*(1.-tuck)
		for part in _skirt_panels:
			part.set_blend_shape_value(0,anchor)
	for i in 2:
		var lift := smoothstep(-.955,-.47,-_shoulders[i].basis.y.y)
		if _layered_mantle:
			# 側舉托起肩頭，前後擺臂時也要留出袖山的厚度。
			var arm := -_shoulders[i].basis.y
			var swing := smoothstep(.20,.77,absf(arm.z))
			lift = minf(1.,smoothstep(-1.,.075,arm.y)+.28*swing)
		for part in _cape:
			part.set_blend_shape_value(i,lift)
		var side := 2.*i-1.
		var breeze := sin(3.*t+.6*i)
		_ribbons[i].rotation = Vector3(-.06-.045*breeze-.13*motion-.22*spell,
				.08*breeze,.063*sweep+side*(.019*breeze+.12*spell))
		_cuffs[i].scale.y = 1.-.14*tuck-(.15*motion+.12*spell if i==0 else .13*gesture)


# 紫菱的霧面織物保留共用材質，只有這件衣物開啟布料的柔光。
func _woven(g: Geo) -> MeshInstance3D:
	var part := g.finish()
	part.set_instance_shader_parameter("woven",true)
	return part


func _bodice(root: Node3D) -> void:
	_layered_mantle = true
	var cloth := Geo.new(root)
	var gold := Geo.new(root,"metal")
	cut._profile(cloth,[[-.149,.135,.098],[-.090,.137,.107],[-.04,.142,.114],
		[.04,.152,.117],[.125,.179,.133,.006],[.182,.186,.135,.009],
		[.239,.192,.121,.003],[.276,.191,.105],[.318,.082,.073]],
		[LINING,INK,DAMSON,VELVET,VIOLET,VELVET,DARK,VELVET,DARK],48)
	# 合身前襟由腰封延伸到領結下，深色側片和中央門襟分開收邊。
	var placket := func(u: float,v: float) -> Vector3:
		var w := 2.*u-1.
		var x := w*(.050+.026*v+.018*v*v)
		var z := .115+.026*v+.008*smoothstep(.45,.74,v)-.013*w*w
		return Vector3(x,lerpf(-.096,.174,v),z+.002*cos(PI*w*3.))
	cut._panel(cloth,placket,[0.,.15,.35,.57,.78,.94,1.],
		[INK,DARK,TWILIGHT,TWILIGHT,VELVET,DAMSON,INK],24)
	for s: float in [-1.,1.]:
		var edge := .5+.5*s
		cut._seam(cloth,placket,Vector2(edge,0),Vector2(edge,1),12,.005,INK)
		cut._seam(gold,placket,Vector2(.5+.435*s,.07),Vector2(.5+.435*s,.92),14,.0019,GILT)
		var cord := [Vector3(.074*s,-.065,-.108),Vector3(.077*s,.031,-.109),
			Vector3(.094*s,.104,-.116),Vector3(.127*s,.221,-.096)]
		cloth.tube(cord,.0045,INDIGO)
	for i in 3:
		var p: Vector3 = placket.call(.5,.285+.145*i)
		gold.ellipsoid(p,Vector3(.009,.009,.006),GILT,10,6)
	# 領緣貼頸，向兩肩放寬。前端在胸針兩側收起，背後的 V 尖較低。
	# 立領上沿向內翻，內襯的背面描邊收在紅邊下方，側視不會穿出皮膚。
	cut._profile(cloth,[[.299,.10,.087],[.327,.078,.076],[.351,.070,.070],
			[.357,.069,.068],[.360,.066,.065],[.356,.061,.062],
			[.342,.051,.048],[.331,.038,.035]],
			[DARK,VELVET,PLUM,WINE,ROSE,PLUM,LINING,LINING],48)
	_woven(cloth)
	gold.finish()
	cloth = Geo.new(root)
	gold = Geo.new(root,"metal")
	var collar := func(u: float,v: float) -> Vector3:
		var a := TAU*u
		var f := cos(a)
		var flare := 1.-v
		var shoulder := pow(absf(sin(a)),4.)
		var hem := .134+.122*pow(maxf(f,0.),8.)-.098*pow(maxf(-f,0.),8.)+.074*shoulder
		var fold := (.007*cos(8.*a)-.003*cos(16.*a))*flare*flare
		var y := lerpf(hem,.337,v)+(.037+.032*shoulder)*sin(PI*v)+fold
		var x := .074+.279*(1.-pow(v,1.82))+fold
		var z := .074+.101*flare+.025*sin(v*PI)+.157*shoulder*flare+fold
		return Vector3(x*sin(a),y,z*f)
	cut._panel(cloth,collar,[0,.024,.055,.07,.13,.19,.29,.43,.58,.72,.86,1.],
			[INK,BRASS,GILT,INDIGO,TWILIGHT,INDIGO,VIOLET,VIOLET,VELVET,INDIGO,DARK,INK],96)
	cut._seam(gold,collar,Vector2(0,.033),Vector2(1,.033),96,.0056,GILT)
	cut._seam(gold,collar,Vector2(0,.142),Vector2(1,.142),96,.0023,THREAD)
	# 內領向兩側展開。肩披前緣收在菱形胸針後，留出領結和寬袖之間的深色間隙。
	var yoke := func(u: float,v: float) -> Vector3:
		var f := cos(TAU*u)
		var corner := .49-.26*pow(maxf(f,0.),10.)-.34*pow(maxf(-f,0.),12.)
		var p: Vector3 = collar.call(u,lerpf(corner,1.,v))
		return p+Vector3(sin(TAU*u),1.,f)*.009
	cut._panel(cloth,yoke,[0.,.06,.12,.42,.80,1.],[INK,HEATHER,TWILIGHT,INDIGO,DARK,LINING],96)
	cut._seam(cloth,yoke,Vector2(0,0),Vector2(1,0),96,.004,DARK)
	cut._seam(gold,yoke,Vector2(0,.85),Vector2(1,.85),96,.0035,GOLD)
	_embroider(gold,yoke,Vector2(.5,.43),Vector2(.035,.30))
	_star_stitch(gold,yoke,Vector2(.5,.43),Vector2(.014,.14))
	for s: float in [-1.,1.]:
		_star_stitch(gold,collar,Vector2(.133*s,.31),Vector2(.011,.12))
		_star_stitch(gold,collar,Vector2(.5+.10*s,.31),Vector2(.009,.094))
	_lift_shoulders(_woven(cloth))
	_lift_shoulders(gold.finish())


# 菱形空心金繡貼著曲面，箔邊內折，中央保留外袍本色。
func _embroider(gold: Geo, panel: Callable, at: Vector2, span: Vector2) -> void:
	var corners := [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
	for i in 4:
		var stroke := func(u: float,v: float) -> Vector3:
			var d: Vector2 = corners[i].lerp(corners[(i+1)%4],u)
			var uv := at+d*span*lerpf(.60,1.,v)
			var p: Vector3 = panel.call(uv.x,uv.y)
			var du: Vector3 = panel.call(uv.x+.0005,uv.y)-p
			var dv: Vector3 = panel.call(uv.x,uv.y+.0005)-p
			return p+du.cross(dv).normalized()*(.003+.005*sin(PI*v))
		cut._panel(gold,stroke,[0.,.25,.81,1.],
				[BRASS,GOLD,LIGHT if i in [1,2] else GOLD,BRASS],8)


# 用布面自己的座標縫星，讓星尖沿著袖筒、褶襉和肩線貼合。
func _star_stitch(gold: Geo, panel: Callable, at: Vector2, span: Vector2) -> void:
	var rows := []
	for amount: float in [0.,.35,.70,1.]:
		var ring := []
		for i in 9:
			var a := PI*.25*i
			var uv := at+Vector2(sin(a),cos(a))*span*amount*(.38 if i%2 else 1.)
			var p: Vector3 = panel.call(uv.x,uv.y)
			var du: Vector3 = panel.call(uv.x+.0005,uv.y)-p
			var dv: Vector3 = panel.call(uv.x,uv.y+.0005)-p
			ring.append(p+du.cross(dv).normalized()*(.003+.003*(1.-amount)))
		rows.append(ring)
	gold.grid(rows,[LIGHT,LIGHT,GOLD,GOLD])


# 左右手抬起時各自撐開肩披。布面和金線用同一條變形曲線，領口及胸針不動。
func _lift_shoulders(part: MeshInstance3D) -> void:
	var base := part.mesh.surface_get_arrays(0)
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	var lifts: Array[Array] = []
	for s: float in [-1.,1.]:
		mesh.add_blend_shape("Right" if s<0. else "Left")
		var delta := PackedVector3Array()
		for p: Vector3 in base[Mesh.ARRAY_VERTEX]:
			if not _layered_mantle:
				var w := smoothstep(.085,.210,s*p.x)
				delta.append(Vector3(.07*p.x,.35+.08*(p.y-.24)-p.y,.22*p.z)*w)
				continue
			# 肩披外緣隨袖山抬起，最外側仍保留 53% 高度差，領扣不動。
			var shift := Vector3(.04*p.x,.166-.47*(p.y-.20),.11*p.z)
			delta.append(shift*smoothstep(.105,.268,s*p.x))
		lifts.append(_offsets(base,delta))
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,lifts)
	part.mesh = mesh
	_cape.append(part)


func _offsets(base: Array, delta: PackedVector3Array) -> Array:
	var shape := []
	shape.resize(Mesh.ARRAY_MAX)
	shape[Mesh.ARRAY_VERTEX] = delta
	var normals := PackedVector3Array()
	normals.resize(delta.size())
	shape[Mesh.ARRAY_NORMAL] = normals
	if base[Mesh.ARRAY_TANGENT] != null:
		var tangents := PackedFloat32Array()
		tangents.resize(delta.size()*4)
		shape[Mesh.ARRAY_TANGENT] = tangents
	return shape


# 抬膝時只抵消裙頭的旋轉，前襟不壓住腰釦，膝邊的褶襉仍隨腿展開。
func _anchor_waist(part: MeshInstance3D) -> void:
	var base := part.mesh.surface_get_arrays(0)
	var undo := Basis(Vector3.RIGHT,STRIDE_LIFT)
	var delta := PackedVector3Array()
	for p: Vector3 in base[Mesh.ARRAY_VERTEX]:
		var weight := smoothstep(-.246,.023,p.y)*smoothstep(0.,.108,p.z)
		delta.append((undo*p-p-Vector3.BACK*.009)*weight)
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	mesh.add_blend_shape("Waist")
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,[_offsets(base,delta)])
	part.mesh = mesh
	_skirt_panels.append(part)


func _bow(root: Node3D) -> void:
	var ribbon := Geo.new(root)
	var gold := Geo.new(root,"metal")
	var gem := Geo.new(root,"jewel")
	var pin := Vector3(0,.256,.178)
	for s: float in [-1.,1.]:
		# 從中央結繞至外緣再折回的緞帶，兩道折痕由釦下散開。
		var loop := func(u: float,v: float) -> Vector3:
			var a := TAU*u
			var fold := .5-.5*cos(a)
			var w := 2.*v-1.
			return pin+Vector3(s*(.007+(.128-.012*w*w-.008*w)*fold),
					(.017+.037*fold)*w-.034*fold+.008*sin(a),
					-.014*fold+.024*sin(a)+(.012-.008*fold)*cos(w*PI*1.5))
		cut._panel(ribbon,loop,[0,.06,.10,.25,.48,.70,.88,.94,1.],
				[PLUM,ROSE,WINE,ROSE,PLUM,WINE,ROSE,SATIN,PLUM],32)
		for edge: float in [0.,1.]:
			var seam := func(u: float,v: float) -> Vector3:
				var p: Vector3 = loop.call(.5*u,edge)
				return p.lerp(loop.call(1.-.5*u,edge),v)
			cut._panel(ribbon,seam,[0,1.],[WINE,PLUM],14)
		var tail := Node3D.new()
		root.add_child(tail)
		_ribbons.append(tail)
		tail.position = pin
		var silk := Geo.new(tail)
		var strip := func(u: float,v: float) -> Vector3:
			var w := 2.*u-1.
			var r := 1.-v
			return Vector3(s*(.077*r+w*(.012+.024*sin(r*2.2))),
					-r*(.149+.023*absf(w)+.009*s-.010*w),
					.014*sin(r*PI)-.036*r+.006*cos(w*PI)-.008*w*r)
		cut._panel(silk,strip,[0,.03,.10,.29,.55,.78,1.],[PLUM,ROSE,WINE,ROSE,WINE,PLUM,PLUM],16)
		for edge: float in [0.,1.]:
			cut._seam(silk,strip,Vector2(edge,0),Vector2(edge,1),10,.0023,PLUM)
		cut._seam(silk,strip,Vector2(0,.112),Vector2(1,.112),16,.0021,THREAD)
		_woven(silk)
	var center := pin+Vector3.BACK*.033
	var rim := [Vector3.UP*.053,Vector3.RIGHT*.048,Vector3.DOWN*.053,Vector3.LEFT*.048]
	for i in 4:
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[(i+1)%4]
		var c := center+a*.70+Vector3.BACK*.004
		var d := center+b*.70+Vector3.BACK*.004
		var e := center+a*.85+Vector3.BACK*.009
		var f := center+b*.85+Vector3.BACK*.009
		gold.quad(center+a,center+b,f,e,LIGHT if i in [0,3] else GILT)
		gold.quad(e,f,d,c,BRASS if i in [0,3] else THREAD)
		gold.quad(pin+a*.81,pin+b*.81,center+b,center+a,BRASS)
		gem.tri(c,d,center+Vector3.BACK*.021,
				[Color("ff7938"),Color("bc2c24"),Color("940f26"),Color("ffb744")][i])
	_woven(ribbon)
	gold.finish()
	gem.finish()


func _waist(root: Node3D) -> void:
	var sash := Geo.new(root)
	# 裡層藏進裙頭，避免扭腰時從腰帶下冒出色塊。
	cut._profile(sash,[[-.073,.108,.081],[-.039,.120,.09],[.008,.134,.096],
			[.093,.141,.106],[.168,.131,.107]], [LINING,LINING,DARK,VELVET,DARK])
	cut._profile(sash,[[.085,.162,.137],[.095,.171,.142],[.109,.166,.136],
			[.139,.161,.132],[.157,.157,.127],[.168,.145,.119]],
			[LINING,PLUM,DARK,DARK,PLUM,LINING],32)
	var gold := Geo.new(root,"metal")
	var belt := func(u: float,v: float) -> Vector3:
		var a := TAU*u
		var taper := .011*v
		return Vector3((.176-taper)*sin(a),.090+.068*v+.006*sin(a),(.148-taper)*cos(a))
	cut._panel(sash,belt,[0,.06,.22,.70,.88,1.],[INK,PLUM,PLUM,WINE,PLUM,INK],48)
	for h: float in [.075,.91]:
		for u: float in [0.,.5]:
			cut._seam(gold,belt,Vector2(u+.025,h),Vector2(u+.475,h),24,.0022,THREAD)
	for u: float in [.12,.38,.62,.88]:
		cut._seam(gold,belt,Vector2(u,0),Vector2(u,1),6,.0045,BRASS)
	for u: float in [0.,.5]:
		var corners := [Vector2(0,1.25),Vector2(.055,.5),Vector2(0,-.25),Vector2(-.055,.5)]
		for i in 4:
			cut._seam(gold,belt,Vector2(u,0)+corners[i],Vector2(u,0)+corners[(i+1)%4],6,.006,GOLD)
		# 皮帶釦以琥珀切面呼應胸針，背面留較小的單星。
		if u==0.:
			var p: Vector3 = belt.call(0,.5)
			for i in 4:
				var a: Vector2 = corners[i]-Vector2(0,.5)
				var b: Vector2 = corners[(i+1)%4]-Vector2(0,.5)
				gold.tri(p+Vector3.BACK*.018,p+Vector3(a.x,.060*a.y,.007)*.60,
						p+Vector3(b.x,.060*b.y,.007)*.60,[LIGHT,Color("e56b1d"),BRASS,GOLD][i])
		else:
			_star_stitch(gold,belt,Vector2(u,.5),Vector2(.026,.42))
	gold.finish()
	sash.finish()


func _skirt(root: Node3D) -> void:
	var cloth := Geo.new(root)
	var gold := Geo.new(root,"metal")
	# 擺動支點放在腰封下方，抬膝時前後片仍從腰封下展開。
	root.position.y = SKIRT_PIVOT
	var bell := func(u: float,v: float) -> Vector3:
		var a := u*TAU
		var drape := pow(maxf(0.,1.-v),1.38)
		var crease := .024*cos(8.*a)-.008*cos(16.*a)
		var r := .146+(.251+crease)*drape
		# 在髖骨周圍留活動量，頂端仍收進腰帶內。
		r += .014*smoothstep(.41,.76,v)*(1.-smoothstep(.76,.97,v))
		var h := -.319+.046*cos(a)-.012*cos(8.*a)-.011*pow(absf(cos(a)),22.)
		return Vector3(r*sin(a),lerpf(h,.12,v)-SKIRT_PIVOT,r*.808*cos(a))
	var lining := func(u: float,v: float) -> Vector3:
		var p: Vector3 = bell.call(u,v)
		var inner := lerpf(.96,.85,smoothstep(0.,.25,v))
		return Vector3(inner*p.x,p.y-.026*(1.-v),inner*p.z)
	cut._panel(cloth,lining,[0,.012,.027,.072,.13,.35,.61,.82,1.],
			[INK,PLUM,ROSE,WINE,PLUM,INK,INK,INK,INK],128)
	# 褶谷用深色嵌片。上下兩道窄金線沿著同一條布邊，避免蓋住裙片。
	var levels := [0.,.014,.038,.045,.09,.139,.165,.25,.42,.62,.78,.88,.94,1.]
	var palette := [INK,BRASS,GILT,INDIGO,TWILIGHT,INDIGO,VELVET,VIOLET,VIOLET,VELVET,DAMSON,INK,INK,INK]
	var panels := []
	var fabric := []
	for i in levels.size():
		var row := []
		var shades := []
		for k in 129:
			var u := k/128.
			var inset := smoothstep(.23,.98,-cos(8.*TAU*u))
			row.append(bell.call(u,levels[i]))
			var hue: Color = palette[i]
			shades.append(hue.lerp(INK,.57*inset) if i>=3 else hue)
		panels.append(row)
		fabric.append(shades)
	cloth.grid(panels,fabric)
	for h: float in [.025,.127]:
		cut._seam(gold,bell,Vector2(0,h),Vector2(1,h),128,.004 if h<.04 else .0024,GILT)
	for offset: float in [0.,.5]:
		# 正背兩片深色門襟繡同一顆四芒星。空心菱紋向上收尖，在腰釦下方留白。
		var facing := func(u: float,v: float) -> Vector3:
			var a := offset+(u-.5)*.12
			var p: Vector3 = bell.call(a,.045+.928*v)
			return p+Vector3(sin(TAU*a),.45,cos(TAU*a))*.006
		cut._panel(cloth,facing,[0,.065,.15,.27,.35,.44,.53,.62,.71,.81,.91,1.],
				[INK,INDIGO,TWILIGHT,TWILIGHT,TWILIGHT,INDIGO,INDIGO,DARK,DARK,INK,INK,INK],24)
		_embroider(gold,facing,Vector2(.5,.242),Vector2(.298,.203))
		_star_stitch(gold,facing,Vector2(.5,.241),Vector2(.107,.098))
		_star_stitch(gold,facing,Vector2(.5,.544),Vector2(.063,.059))
		for s: float in [-1.,1.]:
			var edge := .5+.5*s
			cut._seam(cloth,facing,Vector2(edge,.0),Vector2(edge,.95),22,.004,INK)
			cut._seam(gold,facing,Vector2(.5+s*.44,0),Vector2(.5+s*.44,.94),24,.0024,GILT)
			_star_stitch(gold,bell,Vector2(offset+s*.125,.264),Vector2(.014,.082))
			var border := []
			for k in 33:
				var t := k/32.
				var a := offset+s*(.0625+.125*t)
				var p: Vector3 = bell.call(a,.131+.043*pow(2.*t-1.,2.))
				border.append(p+Vector3(sin(TAU*a),.56,cos(TAU*a))*.003)
			gold.tube(border,.0019,THREAD,5)
	for u: float in [.25,.75]:
		_embroider(gold,bell,Vector2(u,.24),Vector2(.021,.108))
	_anchor_waist(_woven(cloth))
	_anchor_waist(gold.finish())


func _sleeve(upper: Node3D,lower: Node3D,s: int) -> void:
	var shoulder := Geo.new(upper)
	cut._profile(shoulder,[[-.362,.008,.009],[-.337,.053,.054],[-.301,.065,.066],
		[-.255,.062,.065],[-.239,.065,.067],[-.223,.062,.064],
		[-.177,.067,.070],[-.14,.073,.076],[-.107,.079,.082],[-.038,.086,.087],
		[.009,.079,.082],[.045,.063,.064],[.059,.031,.030],[.068,.002,.002]],
		[INK,DARK,DAMSON,VELVET,INDIGO,DARK,VELVET,VIOLET,VELVET,DARK,INDIGO,VELVET,VELVET,DARK])
	_woven(shoulder)
	var inner := Geo.new(lower)
	cut._profile(inner,[[-.282,.030,.034],[-.237,.044,.048],[-.136,.052,.054],
			[-.076,.061,.064],[.006,.062,.063],[.04,.033,.041]],[DARK,PLUM,LINING,DARK,VELVET,DARK])
	# 內袖包住手腕，手掌探出喇叭袖時仍看得到一圈緞邊。
	cut._profile(inner,[[-.274,.032,.037],[-.270,.038,.041],[-.265,.040,.043],
			[-.247,.043,.047],[-.242,.044,.048],[-.237,.044,.048]],
			[INK,GILT,PLUM,WINE,GILT,INK])
	_woven(inner)
	var wrist := Geo.new(lower,"skin")
	cut._profile(wrist,[[-.31,.022,.024],[-.28,.031,.032],[-.239,.035,.037],[-.194,.04,.042]],SKIN,16)
	wrist.finish()
	# 鐘形袖外側長，內側短。袖口包邊折入酒紅內襯，伸手時能看到縫線。
	var cuff := Node3D.new()
	lower.add_child(cuff)
	_cuffs.append(cuff)
	var cloth := Geo.new(cuff)
	var gold := Geo.new(cuff,"metal")
	var bell := func(u: float,v: float) -> Vector3:
		var a := TAU*u
		var drape := 1.-v
		var r := .064+(.084+.008*cos(6.*a))*pow(drape,1.45)
		var edge := -.224-.061*s*sin(a)+.009*cos(a)
		return Vector3(r*sin(a)+s*.038*drape,lerpf(edge,.026,v),r*cos(a))
	var inside := func(u: float,v: float) -> Vector3:
		var p: Vector3 = bell.call(u,v)
		return Vector3(.91*p.x,p.y+.003,.91*p.z)
	cut._panel(cloth,inside,[0,.07,.20,.45,.84],[PLUM,WINE,PLUM,LINING,INK],48)
	var facing := func(u: float,v: float) -> Vector3:
		var edge: Vector3 = inside.call(u,0.)
		return edge.lerp(bell.call(u,0.),v)
	cut._panel(cloth,facing,[0,1.],[PLUM,BRASS],48)
	cut._panel(cloth,bell,[0,.029,.07,.078,.145,.27,.45,.49,.53,.67,.82,.95,1.],
			[BRASS,GILT,THREAD,INK,INDIGO,TWILIGHT,INDIGO,HEATHER,VELVET,VIOLET,DARK,DAMSON,INK],64)
	for h: float in [.046,.148,.484]:
		cut._seam(gold,bell,Vector2(0,h),Vector2(1,h),64,.0042 if h<.07 else .0021,GILT)
	_embroider(gold,bell,Vector2(.25*s,.321),Vector2(.055,.147))
	_star_stitch(gold,bell,Vector2(.25*s,.321),Vector2(.019,.062))
	for u: float in [0.,.5]:
		_star_stitch(gold,bell,Vector2(u,.316),Vector2(.028,.095))
	_woven(cloth)
	gold.finish()


func _hand(root: Node3D,grip: bool) -> void:
	var skin := Geo.new(root,"skin")
	if grip:
		_grip(skin)
	else:
		_open_hand(skin)
	skin.finish_with_outline(.38,Color("9d5651"))


func _open_hand(skin: Geo) -> void:
	var shade := Color("e7a593")
	var palm := Vector3(0,.009,0)
	skin.ellipsoid(palm,Vector3(.029,.053,.048),SKIN,20,12)
	for i in 4:
		var z := -.035+.023*i
		var length: float = [.059,.074,.083,.078][i]
		var knuckle := Vector3(palm.x,-.019,z)
		var arc := [knuckle,Vector3(0,-.038,z),Vector3(-.005,-length*.8,z*1.13),
				Vector3(-.013,-length,z*1.16),Vector3(-.017,-length-.004,z*1.14)]
		skin.tube(arc,[.015,.014,.013,.012,.010],[SKIN,SKIN,SKIN,SKIN,shade],10)
		skin.ellipsoid(arc[-1],Vector3.ONE*.0102,SKIN,10,6)
	var tip := Vector3(-.031,-.030,.048)
	var joint := Vector3(-.024,.004,.047)
	skin.tube([palm+Vector3(.006,.016,.023),joint,tip],[.022,.018,.014],SKIN,12)
	skin.ellipsoid(tip,Vector3.ONE*.014,SKIN,10,6)


# 杖軸沿 +Z，掌根在手部縮放後對準手腕 (0, .055, 0)。掌背從指節往袖口收窄。
func _grip(skin: Geo) -> void:
	var rows := []
	for p: Vector4 in [Vector4(-.033,-.028,0,0),Vector4(-.035,-.021,.011,.039),
			Vector4(-.037,-.010,.016,.046),Vector4(-.037,.006,.017,.047),
			Vector4(-.031,.021,.020,.045),Vector4(-.018,.035,.029,.042),
			Vector4(-.007,.049,.031,.035),Vector4(0,.061,.028,.031),
			Vector4(0,.069,.023,.025),Vector4(0,.077,0,0)]:
		var ring := []
		for i in 21:
			var a := TAU*i/20.
			ring.append(Vector3(p.x+p.z*sin(a),p.y,p.w*cos(a)))
		rows.append(ring)
	skin.grid(rows,SKIN)
	# 沿握柄彎曲，指尖依指長收向掌心。小指較短，食指往中指靠攏。
	var blush := Color("f2c1ac")
	for i in 4:
		var z: float = [-.032,-.011,.011,.034][i]
		var r: float = [.0105,.0116,.012,.0115][i]
		var end: float = [-.28,.13,.38,.24][i]
		var curl: float = [.002,.004,.005,.004][i]
		var arc := [Vector3(-.036,-.006,z*.84),Vector3(-.032,-.021,z),
				Vector3(-.019,-.029-curl,z+.002),Vector3(.001,-.032-curl,z+.004),
				Vector3(.019,-.026-curl,z+.003),Vector3(.029,-.018,z),
				Vector3(.033*cos(end),.033*sin(end),z*.91)]
		skin.tube(arc,[r,1.14*r,1.02*r,r,r,.96*r,.91*r],[SKIN,SKIN,SKIN,SKIN,SKIN,blush,blush],12)
		skin.ellipsoid(arc[-1],Vector3.ONE*.92*r,blush,12,8)
	# 拇指從虎口繞到食指外面，末節壓在中指側面。
	var thumb := [Vector3(-.009,.048,.014),Vector3(.011,.038,.028),
			Vector3(.030,.027,.034),Vector3(.042,.015,.032),Vector3(.050,.003,.024),
			Vector3(.052,-.007,.015),Vector3(.050,-.016,.009)]
	skin.tube(thumb,[.023,.020,.017,.016,.015,.014,.012],SKIN,14)
	skin.ellipsoid(thumb[-1],Vector3.ONE*.0122,SKIN,12,8)


func _stocking(thigh: Node3D,shin: Node3D,s: int) -> void:
	var knit := Geo.new(thigh)
	var silk := Color("493751")
	# 在袍內貼合腰線，避免收膝時髖側頂穿裙褶。
	var hip := [[-.063,.061,.065,-.003],[-.006,.039,.035,-.004],[.012,.010,.013]] \
			if _layered_mantle else [[-.063,.075,.081,-.003],[.041,.052,.057,-.004],[.083,.015,.023]]
	cut._profile(knit,[[-.492,.002,.003],[-.477,.043,.046],[-.440,.064,.065,.004],
		[-.393,.066,.070,.003],[-.318,.073,.076,.003],[-.232,.082,.085,.005],
		[-.14,.089,.094,.002]]+hip,
		[LINING,DARK,silk,silk,silk,DARK,LINING,LINING,LINING,LINING])
	knit.finish()
	var leg := Geo.new(shin)
	var trim := Geo.new(shin,"metal")
	cut._profile(leg,[[-.32,.055,.060],[-.24,.066,.069,-.006],[-.18,.073,.075,-.011],
			[-.123,.073,.076,-.012],[-.069,.067,.069,-.006],[-.03,.063,.069,.001],
			[.003,.061,.067,.002],[.034,.042,.048]], [LINING,DARK,silk,silk,DARK,silk,silk,DARK])
	# 短靴摺邊和交叉金繩固定在小腿，鞋身則跟著腳掌抬起。
	const HIDE := Color("73342f")
	const TAN := Color("ae5d37")
	const SHADE := Color("492431")
	cut._profile(leg,[[-.454,.036,.045],[-.431,.062,.068],[-.395,.073,.078,.005],
			[-.360,.066,.076,.004],[-.329,.071,.078,.003],[-.280,.074,.079],[-.254,.076,.079]],
			[SHADE,HIDE,TAN,HIDE,TAN,HIDE,SHADE])
	cut._profile(leg,[[-.284,.068,.074],[-.282,.085,.089],[-.276,.09,.091],
			[-.235,.086,.089],[-.23,.077,.08],[-.235,.063,.067]], [SHADE,SHADE,HIDE,TAN,HIDE,SHADE])
	for i in 3:
		var y := -.373+.036*i
		for side: float in [-1.,1.]:
			var eye := Vector3(.041*side,y,.067)
			trim.ellipsoid(eye,Vector3(.008,.008,.007),BRASS,10,6)
			if i<2:
				trim.tube([eye,Vector3(0,y+.018,.085+side*.003),
						Vector3(-eye.x,y+.036,.067)],.0053,GOLD,7)
	cut._star(trim,Vector3(.09*s,-.256,0),Vector3.BACK*.017,Vector3.UP*.021,GOLD)
	leg.finish()
	trim.finish()
