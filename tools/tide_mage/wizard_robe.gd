extends RefCounted
## 黑短髮小法師的短袍。用原稿的肩披、緞帶、琥珀釦和菱形襬紋，
## 沿用試衣間的關節、鞋楦和握杖點。+Z 面向前方。

const Geo := preload("res://tools/tide_mage/mesh.gd")
const Tailor := preload("res://tools/tide_mage/outfit.gd")
const Boots := preload("res://tools/tide_mage/boots.gd")
const LINING := Color("21162f")
const DARK := Color("3b2155")
const VELVET := Color("542977")
const VIOLET := Color("703b92")
const MAUVE := Color("9956ae")
const PLUM := Color("640e32")
const WINE := Color("b01d42")
const ROSE := Color("df3853")
const BRASS := Color("b4662c")
const GOLD := Color("ffc264")
const LIGHT := Color("fff0aa")
const SKIN := Color("f8d6c2")

var cut := Tailor.new()
var _hem := Node3D.new()
var _skirt_joint: Node3D
var _ribbons: Array[Node3D] = []
var _cuffs: Array[Node3D] = []
var _hips: Array[Node3D] = []
var _shoulders: Array[Node3D] = []
var _cape: Array[MeshInstance3D] = []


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


func pose(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	var tuck := smoothstep(.015,.264,roll)*(1.-smoothstep(.724,.976,roll))
	var spell := sin(PI*cast)
	# 前襬由抬得較高的大腿撐起。翻滾時裙骨本身也在旋轉，扣掉已經抬起的角度。
	var rise := 0.
	for hip in _hips:
		var leg := -hip.basis.y
		rise = maxf(rise,atan2(leg.z,-leg.y))
	var sweep := sin(stride-.58)*motion
	_hem.rotation = Vector3(-maxf(0.,rise-.48)-_skirt_joint.rotation.x,
			.056*sweep+.011*sin(2.2*t),.035*sweep)
	_hem.scale = Vector3(1.+.045*spell,1.-.19*tuck,1.+.05*motion)
	for i in 2:
		var lift := smoothstep(-.955,-.47,-_shoulders[i].basis.y.y)
		for part in _cape:
			part.set_blend_shape_value(i,lift)
		var side := 2.*i-1.
		var breeze := sin(3.*t+.6*i)
		_ribbons[i].rotation = Vector3(-.06-.045*breeze-.13*motion-.22*spell,
				.08*breeze,.063*sweep+side*(.019*breeze+.12*spell))
		_cuffs[i].scale.y = 1.-.14*tuck-(.15*motion+.12*spell if i==0 else 0.)


func _bodice(root: Node3D) -> void:
	var cloth := Geo.new(root)
	var gold := Geo.new(root,"metal")
	cut._profile(cloth,[[-.149,.135,.098],[-.090,.137,.107],[-.04,.142,.114],
		[.04,.152,.117],[.125,.179,.133,.006],[.182,.186,.135,.009],
		[.239,.192,.121,.003],[.276,.191,.105],[.318,.082,.073]],
		[LINING,DARK,VELVET,VELVET,VIOLET,VELVET,DARK,VELVET,DARK],32)
	for s: float in [-1.,1.]:
		cloth.tube([Vector3(.063*s,-.09,.096),Vector3(.067*s,.024,.104),
			Vector3(.088*s,.124,.124),Vector3(.141*s,.239,.086)],.006,DARK)
	for i in 3:
		var p := Vector3(0,.022+.047*i,.119+.010*i)
		gold.ellipsoid(p,Vector3(.009,.009,.005),GOLD,10,6)
	# 領緣貼頸，向兩肩放寬。前端在胸針兩側收起，背後的 V 尖較低。
	cut._profile(cloth,[[.299,.10,.087],[.327,.078,.076],[.349,.075,.070],
			[.351,.068,.064],[.351,.059,.052],[.345,.044,.037]],
			[DARK,VELVET,DARK,WINE,WINE,LINING],48)
	cloth.finish()
	gold.finish()
	cloth = Geo.new(root)
	gold = Geo.new(root,"metal")
	var collar := func(u: float,v: float) -> Vector3:
		var a := TAU*u
		var f := cos(a)
		var flare := 1.-v
		var shoulder := pow(absf(sin(a)),4.)
		var hem := .201+.025*pow(maxf(f,0.),14.)-.058*pow(maxf(-f,0.),10.)+.014*cos(4.*a)+.053*shoulder
		var y := lerpf(hem,.334,v)+(.036+.017*shoulder)*sin(PI*v)
		var x := .076+.253*(1.-pow(v,1.87))
		var z := .074+.081*flare+.016*sin(v*PI)+.112*shoulder*flare
		return Vector3(x*sin(a),y,z*f)
	cut._panel(cloth,collar,[0,.04,.133,.23,.36,.47,.58,.72,.81,.89,1.],
			[DARK,VELVET,VELVET,VIOLET,VIOLET,VIOLET,MAUVE,MAUVE,VIOLET,VELVET,DARK],72)
	cut._seam(gold,collar,Vector2(0,.04),Vector2(1,.04),72,.0075,GOLD)
	cut._seam(gold,collar,Vector2(0,.133),Vector2(1,.133),72,.0024,BRASS)
	_lift_shoulders(cloth.finish())
	_lift_shoulders(gold.finish())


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
			var w := smoothstep(.085,.210,s*p.x)
			delta.append(Vector3(.07*p.x,.35+.08*(p.y-.24)-p.y,.22*p.z)*w)
		var lift := []
		lift.resize(Mesh.ARRAY_MAX)
		lift[Mesh.ARRAY_VERTEX] = delta
		var normals := PackedVector3Array()
		normals.resize(delta.size())
		lift[Mesh.ARRAY_NORMAL] = normals
		if base[Mesh.ARRAY_TANGENT] != null:
			var tangents := PackedFloat32Array()
			tangents.resize(delta.size()*4)
			lift[Mesh.ARRAY_TANGENT] = tangents
		lifts.append(lift)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,lifts)
	part.mesh = mesh
	_cape.append(part)


func _bow(root: Node3D) -> void:
	var ribbon := Geo.new(root)
	var gold := Geo.new(root,"metal")
	var gem := Geo.new(root,"jewel")
	var pin := Vector3(0,.252,.172)
	for s: float in [-1.,1.]:
		# 從中央結繞至外緣再折回的緞帶，兩道折痕由釦下散開。
		var loop := func(u: float,v: float) -> Vector3:
			var a := TAU*u
			var fold := .5-.5*cos(a)
			var w := 2.*v-1.
			return pin+Vector3(s*(.009+.108*fold),
					(.016+.031*fold)*w+.014*fold,
					-.010*fold+.022*sin(a)+.006*cos(w*PI*1.6))
		cut._panel(ribbon,loop,[0,.10,.25,.5,.72,.94,1.],[PLUM,WINE,ROSE,WINE,WINE,ROSE,WINE],28)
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
			return Vector3(s*(.066*r+w*(.014+.021*r)),
					-r*(.139+.028*absf(w)+.008*s),
					.013*sin(r*PI)-.020*r+.009*cos(w*PI)-.01*w*r)
		cut._panel(silk,strip,[0,.03,.26,.55,.82,1.],[PLUM,WINE,ROSE,WINE,WINE,PLUM],12)
		silk.finish()
	var center := pin+Vector3.BACK*.031
	var rim := [Vector3.UP*.045,Vector3.RIGHT*.038,Vector3.DOWN*.045,Vector3.LEFT*.038]
	for i in 4:
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[(i+1)%4]
		var c := center+a*.66+Vector3.BACK*.008
		var d := center+b*.66+Vector3.BACK*.008
		gold.quad(center+a,center+b,d,c,LIGHT if i in [0,3] else GOLD)
		gold.quad(pin+a*.81,pin+b*.81,center+b,center+a,BRASS)
		gem.tri(c,d,center+Vector3.BACK*.025,
				[Color("ff9c29"),Color("dc4510"),Color("b62e10"),Color("ffe256")][i])
	ribbon.finish()
	gold.finish()
	gem.finish()


func _waist(root: Node3D) -> void:
	var sash := Geo.new(root)
	cut._profile(sash,[[-.107,.133,.107],[-.074,.18,.124],[.008,.184,.128],
			[.093,.163,.130],[.168,.143,.119]], [LINING,LINING,DARK,VELVET,DARK])
	cut._profile(sash,[[.085,.162,.137],[.095,.171,.142],[.109,.166,.136],
			[.139,.161,.132],[.157,.157,.127],[.168,.145,.119]],
			[LINING,PLUM,DARK,DARK,PLUM,LINING],32)
	sash.finish()


func _skirt(root: Node3D) -> void:
	var cloth := Geo.new(root)
	var gold := Geo.new(root,"metal")
	# 八個褶襉，中心以較寬的前片承接菱形金繡。內襯在金邊下方露出細窄一圈。
	var bell := func(u: float,v: float) -> Vector3:
		var a := u*TAU
		var drape := pow(1.-v,1.27)
		var crease := .015*cos(8.*a)-.005*cos(16.*a)
		var r := .149+(.183+crease)*drape
		var h := -.238+.034*cos(a)-.014*cos(8.*a)-.027*pow(absf(cos(a)),22.)
		return Vector3(r*sin(a),lerpf(h,.122,v),r*.852*cos(a))
	var lining := func(u: float,v: float) -> Vector3:
		var p: Vector3 = bell.call(u,v)
		return Vector3(.961*p.x,p.y-.026*(1.-v),.961*p.z)
	cut._panel(cloth,lining,[0,.024,.10,.45,1.],[LINING,DARK,PLUM,LINING,LINING],96)
	cut._panel(cloth,bell,[0,.011,.034,.066,.071,.13,.35,.61,.82,1.],
			[DARK,BRASS,GOLD,LIGHT,VELVET,VIOLET,VIOLET,VELVET,DARK,LINING],96)
	for h: float in [.012,.065,.098]:
		cut._seam(gold,bell,Vector2(0,h),Vector2(1,h),96,.0026,GOLD if h<.09 else BRASS)
	for offset: float in [0.,.5]:
		var center := Vector2(offset,.248)
		var diamond := [Vector2(0,.163),Vector2(.031,0),Vector2(0,-.154),Vector2(-.031,0)]
		for i in 4:
			cut._seam(gold,bell,center+diamond[i],center+diamond[(i+1)%4],6,.007,GOLD)
		cut._seam(gold,bell,center+diamond[0],Vector2(offset,.97),14,.0046,GOLD)
		for s: float in [-1.,1.]:
			var u := offset+s*.064
			cut._seam(cloth,bell,Vector2(u,.106),Vector2(u,.97),12,.0045,DARK)
			cut._seam(gold,bell,Vector2(u,.107),Vector2(u,.243),5,.0036,GOLD)
	cloth.finish()
	gold.finish()


func _sleeve(upper: Node3D,lower: Node3D,s: int) -> void:
	var shoulder := Geo.new(upper)
	cut._profile(shoulder,[[-.362,.008,.009],[-.337,.053,.054],[-.301,.065,.066],
		[-.232,.061,.064],[-.158,.068,.071],[-.096,.078,.081],[-.038,.086,.087],
		[.009,.079,.082],[.045,.063,.064],[.059,.031,.030],[.068,.002,.002]],
		[DARK,DARK,VELVET,VIOLET,VELVET,DARK,VELVET,VIOLET,VIOLET,VELVET,DARK])
	shoulder.finish()
	var inner := Geo.new(lower)
	cut._profile(inner,[[-.282,.030,.034],[-.237,.044,.048],[-.136,.052,.054],
			[-.076,.061,.064],[.006,.062,.063],[.04,.033,.041]],[DARK,PLUM,LINING,DARK,VELVET,DARK])
	inner.finish()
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
		var r := .063+(.065+.005*cos(6.*a))*pow(drape,1.6)
		var edge := -.219-.052*s*sin(a)+.018*cos(a)
		return Vector3(r*sin(a)+s*.026*drape,lerpf(edge,.021,v),r*cos(a))
	var inside := func(u: float,v: float) -> Vector3:
		var p: Vector3 = bell.call(u,v)
		return Vector3(.94*p.x,p.y+.003,.94*p.z)
	cut._panel(cloth,inside,[0,.09,.33,.84],[PLUM,WINE,PLUM,LINING],36)
	cut._panel(cloth,bell,[0,.076,.093,.26,.50,.72,.87,1.],
			[BRASS,GOLD,DARK,VIOLET,VIOLET,VELVET,VELVET,DARK],36)
	for h: float in [0.,.075,.146]:
		cut._seam(gold,bell,Vector2(0,h),Vector2(1,h),36,.0048 if h==0. else .0027,GOLD)
	var edge: Vector3 = bell.call(.25*s,.265)
	cut._star(gold,edge+Vector3.RIGHT*.005*s,Vector3.BACK*.021,Vector3(-.019*s,.038,0),GOLD)
	cloth.finish()
	gold.finish()


func _hand(root: Node3D,grip: bool) -> void:
	var skin := Geo.new(root,"skin")
	var shade := Color("e7a593")
	# 英雄把杖繞 X 轉了 90°，故在手掌座標內杖沿 Z 軸，四指沿 XY 圍住半徑 .020 的握把。
	var palm := Vector3(-.034,.014,0) if grip else Vector3(0,.009,0)
	skin.ellipsoid(palm,Vector3(.029,.053,.048),SKIN,20,12)
	for i in 4:
		var z := -.035+.023*i
		var length: float = [.059,.074,.083,.078][i]
		var knuckle := Vector3(palm.x,-.019,z)
		var arc := [knuckle,Vector3(-.027,-.031,z),Vector3(0,-.037,z),
				Vector3(.024,-.027,z),Vector3(.031,-.008+.003*i,z)] if grip else [
				knuckle,Vector3(0,-.038,z),Vector3(-.005,-length*.8,z*1.13),
				Vector3(-.013,-length,z*1.16),Vector3(-.017,-length-.004,z*1.14)]
		skin.tube(arc,[.015,.014,.013,.012,.010],[SKIN,SKIN,SKIN,SKIN,shade],10)
		skin.ellipsoid(arc[-1],Vector3.ONE*.0102,SKIN,10,6)
	var tip := Vector3(.033,.004,.025) if grip else Vector3(-.031,-.030,.048)
	var joint := Vector3(.015,.028,.042) if grip else Vector3(-.024,.004,.047)
	skin.tube([palm+Vector3(.006,.016,.023),joint,tip],[.022,.018,.014],SKIN,12)
	skin.ellipsoid(tip,Vector3.ONE*.014,SKIN,10,6)
	skin.finish_with_outline(.38,Color("9d5651"))


func _stocking(thigh: Node3D,shin: Node3D,s: int) -> void:
	var knit := Geo.new(thigh)
	var silk := Color("493751")
	# 在袍內貼合腰線，避免收膝時髖側頂穿裙褶。
	cut._profile(knit,[[-.492,.002,.003],[-.477,.043,.046],[-.440,.064,.065,.004],
		[-.393,.066,.070,.003],[-.318,.073,.076,.003],[-.232,.082,.085,.005],
		[-.14,.089,.094,.002],[-.063,.075,.081,-.003],[.041,.052,.057,-.004],[.083,.015,.023]],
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
