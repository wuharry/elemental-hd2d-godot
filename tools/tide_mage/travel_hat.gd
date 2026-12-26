extends "res://tools/tide_mage/wizard_hat.gd"
## 旅行帽的羽穗與禮帽的銀羽各自釘在帽帶上，星墜隨步伐擺動。
var ocean := false
var _pin := Node3D.new()
var _drop := Node3D.new()


func _dye(tint: Color) -> Color:
	if ocean:
		return {INK:Color("182341"),LINING:Color("203454"),VIOLET:Color("395979"),
				VELVET:Color("4a8799"),EDGE:Color("99ebdf"),WINE:Color("867da9"),
				RED:Color("f7ede2"),LIGHT:Color("fff8ed")}.get(tint,tint)
	return {INK:Color("2e1e29"),LINING:Color("402226"),VIOLET:Color("603329"),
			VELVET:Color("894d2d"),EDGE:Color("b87546"),WINE:Color("661d25"),
			RED:Color("ae341f"),LIGHT:Color("dc6130")}.get(tint,tint)


func _rim(a: float, rx: float, rz: float, y: float) -> Vector3:
	var pos := super(a,rx,rz,y)
	var rim := smoothstep(.36,.69,rx)
	pos.x *= 1.-rim*(.04 if ocean else .14)
	pos.y += rim*(.022*cos(6.*a) if ocean else .053*absf(sin(a)))
	return pos


func _fold() -> void:
	super()
	if not ocean: _crown.scale = Vector3(.99,.77,.99)


func _bow() -> void:
	add_child(_pin)
	_pin.position = Vector3(-.241,.476,.251)
	_pin.rotation = Vector3(-.14,-.70,.20)
	var silk := Geo.new(_pin)
	var gold := Geo.new(_pin,"metal")
	var hues: Array = [Color("4e97ae"),Color("b6e8df"),Color("fff4dd")] if ocean else [
			Color("892323"),Color("da5321"),Color("ffbd48")]
	for k in 3:
		var base := Vector3(-.03*k,0,.036)
		var length: float = [.294,.393,.227][k]
		var spine := []
		var panel := []
		for i in 17:
			var t := i/16.
			var p := base+Vector3(-length*t,.08*sin(t*PI)+(.24-k*.085)*t,.013*sin(PI*t)-.042*t*t)
			var w := (.055+.006*k)*pow(maxf(0.,sin(PI*t)),.69)
			if i in [6,11,14]: w *= .49
			var side := Vector3(.25-.64*t,1.,-.15)*w
			panel.append([p+side,p+Vector3.BACK*.018,p-side*.8])
			spine.append(p+Vector3.BACK*.019)
		var colors := []
		for i in 17: colors.append([hues[k].darkened(.32),hues[k],hues[k].lightened(.18)])
		silk.grid(panel,colors)
		gold.tube(spine,.0037,GOLD,6)
	gold.ellipsoid(Vector3(0,.012,.042),Vector3(.075,.074,.026),GOLD,12,6)
	silk.ellipsoid(Vector3(0,.012,.053),Vector3(.063,.062,.023),_dye(LINING),12,6)
	gold.ellipsoid(Vector3(0,.012,.074),Vector3(.041,.045,.022),hues[1],8,4)
	silk.finish_with_outline(.45,INK)
	gold.finish()


func _buckle() -> void:
	var trim := Geo.new(self,"metal")
	var line := []
	for i in RINGS+1: line.append(_rim(TAU*i/RINGS,.681,.590,.398))
	trim.tube(line,.0046,GOLD)
	for i in 23:
		var a := -.74+1.58*i/22.
		var y := .570+.071*sin(a)-.062*sin(PI*i/22.)
		var p := Vector3(.342*sin(a),y,.358*cos(a)-.012)
		trim.ellipsoid(p,Vector3.ONE*(.012 if i%2 else .009),GOLD,8,5)
	add_child(_drop)
	# 星墜垂在耳後，讓出轉頭時的眼線。
	_drop.position = _rim(-1.39,.686,.590,.384)
	var chain := Geo.new(_drop,"metal")
	var stone := Geo.new(_drop,"jewel")
	chain.tube([Vector3.ZERO,Vector3(0,-.078,0)],.0045,GOLD)
	chain.ellipsoid(Vector3(0,-.078,0),Vector3.ONE*.015,GOLD,10,6)
	stone.loft([Vector4(-.191,.0,.0,0),Vector4(-.141,.034,.034,0),
			Vector4(-.12,.025,.025,0),Vector4(-.083,.0,.0,0)],
			[Color("fff4bb"),Color("4be3ee") if ocean else Color("eb4721"),
			Color("3164a9") if ocean else Color("ae3716"),GOLD],6)
	chain.finish()
	stone.finish()
	trim.finish()


func pose(t: float, stride: float, motion: float, cast: float, roll: float) -> void:
	super(t,stride,motion,cast,roll)
	_drop.rotation = Vector3(.16*sin(t*2.5)+.42*motion,-.27,-.12+.13*sin(t*2.8)+.23*motion*sin(stride))
	_pin.rotation.z = .20+.013*sin(3.*t)+.074*motion*sin(stride-.64)
