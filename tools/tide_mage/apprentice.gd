extends RefCounted
## 見習制服和禮服共用手套、握點與關節。風巾獨立掛在上身，不隨領口卸下。

const Geo := preload("res://tools/tide_mage/mesh.gd")
const Tailor := preload("res://tools/tide_mage/outfit.gd")
const INK := Color("#121932")
const NAVY := Color("#173049")
const SEA := Color("#165169")
const WAVE := Color("#208095")
const FOAM := Color("#8dd8cc")
const MILK := Color("#fff1d4")
const LINEN := Color("#c3b8ae")
const BROWN := Color("#502637")
const CUIR := Color("#824130")
const TAN := Color("#b46842")
const GOLD := Color("#e7ac50")
const SKIN := Color("#f8d6c2")
var cut := Tailor.new()


func build(j: Dictionary) -> void:
	_tunic(j.chest)
	_hem(j.skirt)
	_belt(j.body)
	for s: int in [-1, 1]:
		var suffix := "_r" if s < 0 else "_l"
		_linen(j["arm"+suffix], j["fore"+suffix], s)
		cut._glove(j["hand"+suffix], s)


func _tunic(root: Node3D) -> void:
	var g := Geo.new(root)
	var m := Geo.new(root, "metal")
	cut._profile(g, [[-.124,.136,.098],[-.059,.134,.101],[.005,.138,.109],
		[.077,.152,.121,.005],[.148,.178,.134,.008],[.212,.187,.131,.006],
		[.260,.195,.119],[.301,.144,.100],[.325,.073,.071]],
		[INK,NAVY,SEA,SEA,SEA,SEA,WAVE,SEA,NAVY])
	cut._profile(g, [[.302,.097,.091],[.311,.097,.089],[.348,.082,.076],[.350,.069,.060]],
			[LINEN,MILK,MILK,LINEN])
	# 象牙白襯衣的三角襟片收進深青背心，窄領讓出風巾和胸針位置。
	var bib := func(u: float, v: float) -> Vector3:
		var a := (u*2.-1.)*(.052+.62*v)
		var y := .119+.190*v
		var z := .150-.008*v-.032*pow(v,3.)+.002*cos(TAU*u*3.)
		return Vector3(.166*sin(a), y, z*cos(a))
	cut._panel(g,bib,[0,.16,.42,.63,.83,1],[LINEN,LINEN,MILK,MILK,MILK,LINEN],14)
	for s: int in [-1,1]:
		var end := float(s+1)*.5
		cut._seam(g,bib,Vector2(end,0),Vector2(end,1),12,.009,NAVY)
		var piping := .5 + .39*s
		cut._seam(g,bib,Vector2(piping,.23),Vector2(piping,1),10,.0036,FOAM)
		var collar := [Vector3(.006*s,.305,.115),Vector3(.084*s,.34,.061),
			Vector3(.141*s,.291,.078),Vector3(.063*s,.236,.138)]
		g.tri(collar[0],collar[1],collar[2],MILK)
		g.tri(collar[0],collar[2],collar[3],MILK)
		g.tube([collar[2],collar[3],collar[0]],.0034,LINEN,6)
		g.tube([Vector3(.077*s,-.069,.088),Vector3(.083*s,.013,.092),
			Vector3(.105*s,.139,.121),Vector3(.147*s,.265,.084)],.0035,NAVY,6)
		# 三對扣眼與交叉皮繩。
		for i in 3:
			var p := Vector3(s*(.022+.008*i),.017+.047*i,.114+.0125*i)
			m.ellipsoid(p,Vector3(.009,.009,.005),GOLD,8,6)
			if i < 2:
				g.tube([p, Vector3(0,p.y+.023,p.z+.013),
						Vector3(-p.x-.008*s,p.y+.047,p.z+.013)], .0047,TAN,6)
	var crest := Vector3(0,.194,.151)
	g.ellipsoid(crest,Vector3(.025,.028,.009),NAVY,12,6)
	cut._star(m,crest+Vector3.BACK*.010,Vector3.RIGHT*.025,Vector3.UP*.034,GOLD)
	g.finish()
	m.finish()


func _hem(root: Node3D) -> void:
	var g := Geo.new(root)
	# 兩側開衩高於前後襬，跨步時保留大腿的輪廓。
	var surface := func(u: float, v: float) -> Vector3:
		var a := u*TAU
		var flare := 1.-v
		var crease := .008*cos(a*10.)*flare
		var y := -.17+.048*cos(a)+.084*pow(absf(sin(a)),5.)-.011*cos(6.*a)
		var r := .142+.099*pow(flare,1.2)+crease
		return Vector3(r*sin(a),lerpf(y,.158,v),.84*r*cos(a))
	cut._panel(g,surface,[0,.036,.067,.096,.16,.36,.61,.85,1],
		[INK,NAVY,FOAM,WAVE,SEA,SEA,NAVY,SEA,INK],60)
	for u: float in [.115,.385,.615,.885]:
		cut._seam(g,surface,Vector2(u,.09),Vector2(u,.97),9,.003,NAVY)
	cut._star(g,surface.call(.5,.31)+Vector3.FORWARD*.006,
			Vector3.RIGHT*.028,Vector3(0,.051,.014),FOAM)
	g.finish()


func _belt(root: Node3D) -> void:
	var hide := Geo.new(root)
	var trim := Geo.new(root, "metal")
	cut._profile(hide, [[.085,.158,.127],[.101,.164,.130],[.109,.162,.130],
		[.154,.148,.117],[.163,.148,.117],[.170,.140,.109]], [INK,BROWN,CUIR,TAN,BROWN,BROWN])
	var c := Vector3(0,.132,.133)
	var dx := Vector3.RIGHT*.041
	var dy := Vector3(0,.029,-.006)
	trim.tube([c-dx-dy,c+dx-dy,c+dx+dy,c-dx+dy,c-dx-dy],.007,GOLD,6)
	trim.tube([c+dx,c-dx*.42],.005,GOLD,6)
	for s: int in [-1,1]:
		hide.tube([Vector3(s*.083,.094,.115),Vector3(s*.072,.166,.105)],.010,BROWN,7)
		trim.ellipsoid(Vector3(s*.078,.133,.119),Vector3.ONE*.0056,GOLD,8,5)
	hide.finish()
	trim.finish()


func _linen(upper: Node3D, lower: Node3D, s: int) -> void:
	var sleeve := Geo.new(upper)
	var elbow := Geo.new(upper,"skin")
	cut._profile(elbow,[[-.356,.009,.011],[-.340,.038,.039],[-.30,.054,.054],
		[-.25,.057,.056],[-.182,.063,.064]],SKIN,16)
	cut._profile(sleeve,[[-.232,.068,.069],[-.200,.072,.072],[-.164,.078,.082],
		[-.082,.076,.081],[-.016,.085,.083],[.037,.072,.068],[.059,.032,.030],[.063,.002,.002]],
		[LINEN,MILK,LINEN,MILK,MILK,MILK,LINEN,NAVY],18)
	cut._profile(sleeve,[[-.253,.054,.056],[-.250,.078,.077],[-.246,.081,.080],
		[-.231,.080,.078],[-.212,.085,.081],[-.201,.083,.080],[-.198,.073,.070]],
		[LINEN,LINEN,MILK,MILK,MILK,LINEN,LINEN],18)
	sleeve.tube([Vector3(.075*s,-.232,0),Vector3(.083*s,-.20,0),Vector3(.076*s,-.123,0)],.014,SEA,6)
	sleeve.ellipsoid(Vector3(.091*s,-.205,0),Vector3(.009,.013,.013),GOLD,9,5)
	sleeve.finish()
	elbow.finish()
	var wrist := Geo.new(lower)
	var skin := Geo.new(lower,"skin")
	cut._profile(skin,[[-.268,.037,.037],[-.115,.054,.055],[-.068,.059,.058],
		[.003,.053,.052],[.031,.032,.034]],SKIN,16)
	cut._profile(wrist,[[-.304,.034,.037],[-.272,.046,.047],[-.240,.051,.052],
		[-.201,.052,.054],[-.135,.062,.064],[-.116,.061,.062],[-.111,.050,.049]],
		[INK,BROWN,CUIR,BROWN,CUIR,TAN,BROWN],18)
	for i in 3:
		var y := -.240+.046*i
		var r := .052+.005*i
		var band := []
		for k in 19:
			var a := TAU*k/18.
			band.append(Vector3(r*sin(a),y+s*.021*sin(a),r*cos(a)))
		wrist.tube(band,.0053,TAN if i != 1 else BROWN,6)
	wrist.finish()
	skin.finish()
