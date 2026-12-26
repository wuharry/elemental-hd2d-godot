extends "res://tools/tide_mage/wizard_robe.gd"
## 楓林旅裝。單肩斗篷和圍巾外搭斜背帶，短前片方便跨步。
const OAK := Color("49232a")
const HIDE := Color("6e3524")
const TOBACCO := Color("a25831")
const SAFFRON := Color("d69448")
const BONE := Color("ffddac")
const OAT := Color("c5976a")
const PINE := Color("263731")
const FERN := Color("48513a")
const MOSS := Color("778154")
const OXBLOOD := Color("792023")
const RUST := Color("be3e22")
const MAPLE := Color("ed7030")


func _bodice(root: Node3D) -> void:
	var cloth := Geo.new(root)
	var trim := Geo.new(root,"metal")
	cut._profile(cloth,[[-.14,.14,.11],[-.085,.145,.113],[.03,.15,.12],
			[.134,.185,.143],[.22,.193,.134],[.278,.183,.108],[.32,.078,.07]],
			[OAK,PINE,FERN,MOSS,FERN,PINE,OAK],36)
	# 象牙色麻布襯衣的中襟，夾在橄欖色短外套裡。
	var blouse := func(u: float,v: float) -> Vector3:
		var w := 2.*u-1.
		return Vector3(w*(.042+.056*v),-.097+.376*v,
				.121+.032*sin(PI*v*.85)-w*w*(.004+.013*v))
	cut._panel(cloth,blouse,[0.,.23,.44,.72,1.],[OAT,BONE,BONE,BONE,OAT],18)
	for s: float in [0.,1.]:
		cut._seam(cloth,blouse,Vector2(s,0),Vector2(s,1),14,.006,OAK)
	for i in 3:
		var p: Vector3 = blouse.call(.5,.16+.20*i)
		trim.ellipsoid(p,Vector3(.009,.009,.005),GOLD,8,6)
	for s: float in [-1.,1.]:
		var strap := func(u: float,v: float) -> Vector3:
			var x := lerpf(.144,-.125,v)+.026*(u*2.-1.)
			var depth := lerpf(.109,.155,v)+.049*sin(v*PI)-x*x*2.35
			return Vector3(x,lerpf(-.102,.278,v),s*depth)
		cut._panel(cloth,strap,[0.,.2,.35,.53,.69,.85,1.],[HIDE,HIDE,TOBACCO,HIDE,HIDE,OAK,OAK],8)
		for edge: float in [0.,1.]:
			cut._seam(cloth,strap,Vector2(edge,0),Vector2(edge,1),15,.0038,SAFFRON)
		if s>0.:
			for v: float in [.30,.44]:
				cut._seam(trim,strap,Vector2(-.05,v),Vector2(1.05,v),6,.006,GOLD)
	cloth.finish()
	trim.finish()
	_half_cape(root)


func _half_cape(root: Node3D) -> void:
	var hide := Geo.new(root)
	var trim := Geo.new(root,"metal")
	# 正面由右肩落下，繞過背心，外層下緣比內襯高一截。
	var cape := func(u: float,v: float) -> Vector3:
		var a := TAU*u
		var side := sin(a)
		var f := cos(a)
		var long_side := smoothstep(-.75,.87,-side)
		var drop := .04+.173*long_side+.194*pow(maxf(0.,-f),3.)
		var edge := .181+.182*long_side+.050*absf(side)
		var x := lerpf(edge,.083,pow(v,1.49))
		var depth := .179+.081*pow(absf(side),2.)+.064*maxf(0.,-f)
		var z := lerpf(depth,.079,pow(v,1.8))
		return Vector3(x*side,.333-drop*(1.-v)+.078*sin(PI*v),z*f)
	cut._panel(hide,cape,[0.,.035,.065,.18,.40,.62,.78,.91,1.],
			[OAK,SAFFRON,OAK,HIDE,HIDE,HIDE,TOBACCO,HIDE,OAK],96)
	var flap := func(u: float,v: float) -> Vector3:
		var a := TAU*u
		var p: Vector3 = cape.call(u,.19+.057*cos(6.*a)+v*(.81-.057*cos(6.*a)))
		return p+Vector3(.013*sin(a),.01,.013*cos(a))
	cut._panel(hide,flap,[0.,.055,.071,.20,.38,.55,.72,1.],
			[OAK,TOBACCO,HIDE,TOBACCO,HIDE,TOBACCO,TOBACCO,OAK],96)
	cut._seam(hide,flap,Vector2(0,.05),Vector2(1,.05),96,.004,SAFFRON)
	_embroider(trim,flap,Vector2(.57,.32),Vector2(.039,.22))
	_lift_shoulders(hide.finish())
	_lift_shoulders(trim.finish())


func _bow(root: Node3D) -> void:
	var silk := Geo.new(root)
	var trim := Geo.new(root,"metal")
	var scarf := func(u: float,v: float) -> Vector3:
		var a := TAU*u
		var fullness := sin(PI*v)
		var r := .132+.054*fullness+.013*cos(5.*PI*v+.58*sin(a))
		var y := lerpf(.277,.367,v)-.076*pow(maxf(cos(a),0.),5.)*(1.-v)+.022*sin(a+.51)
		return Vector3(r*sin(a),y,r*1.12*cos(a)+.016*(1.-v))
	cut._panel(silk,scarf,[0.,.07,.16,.24,.33,.44,.51,.66,.81,.93,1.],
			[OXBLOOD,RUST,MAPLE,RUST,OXBLOOD,RUST,MAPLE,RUST,RUST,OXBLOOD,RUST],64)
	cut._seam(silk,scarf,Vector2(0,.14),Vector2(1,.14),64,.005,OAT)
	cut._profile(silk,[[.332,.127,.126],[.364,.147,.144],[.368,.079,.079],[.322,.063,.063]],
			[RUST,MAPLE,OXBLOOD,OAK],32)
	var pin := Vector3(-.099,.284,.206)
	trim.ellipsoid(pin,Vector3(.043,.043,.018),GOLD)
	silk.ellipsoid(pin+Vector3.BACK*.012,Vector3(.033,.033,.012),PINE)
	cut._star(trim,pin+Vector3.BACK*.026,Vector3.RIGHT*.024,Vector3.UP*.031,LIGHT)
	silk.finish()
	trim.finish()
	for s: float in [-1.,1.]:
		var tail := Node3D.new()
		root.add_child(tail)
		tail.position=Vector3(.10,.32,-.108)
		_ribbons.append(tail)
		var end := Geo.new(tail)
		var tape := func(u: float,v: float) -> Vector3:
			var k := 1.-v
			var w := u*2.-1.
			return Vector3((.124+.103*s)*k+w*(.032+.039*k),
					-(.43-.11*s+.038*w)*k,-.23*k-.065*sin(PI*k)-.011*cos(PI*w))
		cut._panel(end,tape,[0.,.04,.068,.09,.17,.37,.66,.84,1.],
				[OXBLOOD,RUST,BONE,RUST,MAPLE,RUST,RUST,OXBLOOD,OXBLOOD],14)
		end.finish()


func _waist(root: Node3D) -> void:
	var leather := Geo.new(root)
	var trim := Geo.new(root,"metal")
	cut._profile(leather,[[-.092,.129,.1],[.025,.161,.128],[.081,.17,.137],
			[.086,.181,.152],[.095,.179,.15],[.147,.172,.143],[.157,.173,.145],[.164,.166,.139]],
			[PINE,PINE,OAK,OAK,TOBACCO,HIDE,SAFFRON,OAK],40)
	for y: float in [.093,.149]:
		trim.tube([Vector3(-.047,y,.15),Vector3(.047,y,.15)],.006,GOLD)
	for s: float in [-1.,1.]:
		trim.tube([Vector3(.047*s,.093,.15),Vector3(.047*s,.149,.15)],.006,GOLD)
	# 皮包固定在腰帶側邊，袋蓋沿圓角包身翻下。
	var bag := func(u: float,v: float) -> Vector3:
		var a := TAU*u
		var x := .18+.108*signf(sin(a))*pow(absf(sin(a)),.54)
		var z := .171+.052*signf(cos(a))*pow(absf(cos(a)),.54)
		return Vector3(x,-.058+.167*v,z).rotated(Vector3.UP,.28)
	cut._panel(leather,bag,[0.,.05,.18,.88,1.],[OAK,HIDE,TOBACCO,HIDE,OAK],44)
	var lid := func(u: float,v: float) -> Vector3:
		var w := 2.*u-1.
		var b := smoothstep(.58,1.,v)
		return Vector3(.18+w*.107,.023+.034*w*w+.098*v,.229-.114*b).rotated(Vector3.UP,.28)
	cut._panel(leather,lid,[0.,.12,.29,.54,.66,.78,.89,1.],[OAK,TOBACCO,HIDE,HIDE,TOBACCO,HIDE,HIDE,OAK],20)
	cut._seam(leather,lid,Vector2(0,.10),Vector2(1,.10),20,.0035,SAFFRON)
	trim.ellipsoid(lid.call(.5,.17),Vector3(.022,.022,.016),GOLD)
	leather.finish()
	trim.finish()


func _skirt(root: Node3D) -> void:
	var cloth := Geo.new(root)
	var trim := Geo.new(root,"metal")
	var tunic := func(u: float,v: float) -> Vector3:
		var a := u*TAU
		var r := .134+(.086+.062*pow(maxf(cos(a),0.),5.))*pow(1.-v,1.14)
		return Vector3(r*sin(a),lerpf(-.168+.021*cos(a),.122,v),.893*r*cos(a))
	cut._panel(cloth,tunic,[0.,.04,.061,.10,.3,.71,1.],[OAK,OAT,BONE,OAT,BONE,OAT,OAK],80)
	var tails := func(u: float,v: float) -> Vector3:
		var a := TAU*u
		var r := .149+(.194+.016*cos(6.*a))*pow(1.-v,1.23)
		var front := pow(maxf(0.,cos(a)),5.)
		var split := pow(maxf(0.,-cos(a)),38.)
		var low := -.241+.197*front+.036*cos(a)+.131*split-.037*absf(sin(3.*a))
		return Vector3(r*sin(a),lerpf(low,.122,v),(.94-.18*front)*r*cos(a))
	cut._panel(cloth,tails,[0.,.034,.065,.08,.33,.53,.86,1.],
			[OAK,TOBACCO,SAFFRON,PINE,FERN,MOSS,FERN,PINE],128)
	cut._seam(trim,tails,Vector2(0,.06),Vector2(1,.06),128,.0032,SAFFRON)
	for s: float in [-1.,1.]:
		_embroider(trim,tails,Vector2(.5+s*.071,.24),Vector2(.018,.12))
		cut._seam(cloth,tails,Vector2(.5+s*.16,.086),Vector2(.5+s*.16,.98),15,.005,PINE)
	cloth.finish()
	trim.finish()


func _sleeve(upper: Node3D,lower: Node3D,s: int) -> void:
	var blouse := Geo.new(upper)
	cut._profile(blouse,[[-.355,.014,.014],[-.329,.056,.057],[-.305,.063,.066],
			[-.26,.070,.071],[-.241,.088,.088],[-.211,.077,.084],[-.16,.084,.076],
			[-.11,.074,.076],[-.076,.103,.099],[-.038,.093,.095],[.02,.091,.089],[.064,.015,.017]],
			[OAK,OAT,BONE,OAT,BONE,OAT,BONE,OAT,BONE,BONE,OAT,OAK],28)
	blouse.finish()
	var wrist := Geo.new(lower,"skin")
	cut._profile(wrist,[[-.311,.026,.026],[-.280,.031,.034],[-.215,.038,.042]],SKIN,16)
	wrist.finish()
	var sleeve := Geo.new(lower)
	cut._profile(sleeve,[[-.263,.054,.057],[-.228,.066,.068],[-.142,.068,.070],
			[-.062,.077,.076],[.004,.071,.073],[.044,.034,.045]],
			[OAK,HIDE,HIDE,TOBACCO,OAT,BONE],28)
	sleeve.finish()
	# 兩側束帶固定皮革護腕，手肘彎曲時護腕可向上滑。
	var cuff := Node3D.new()
	lower.add_child(cuff)
	_cuffs.append(cuff)
	var arm := Geo.new(cuff)
	var trim := Geo.new(cuff,"metal")
	cut._profile(arm,[[-.271,.044,.051],[-.260,.068,.068],[-.232,.070,.073],
			[-.15,.075,.079],[-.081,.082,.085],[-.068,.093,.094],[-.044,.104,.105],[-.031,.076,.078]],
			[OAK,TOBACCO,OAK,HIDE,TOBACCO,OAK,RUST,OXBLOOD],32)
	for y: float in [-.228,-.121]:
		var r := .076 if y<-.2 else .085
		cut._profile(arm,[[y-.019,r,r],[y-.016,r+.005,r+.005],[y+.016,r+.005,r+.005],[y+.018,r,r]],
				[OAK,TOBACCO,HIDE,OAK],28)
		trim.ellipsoid(Vector3(s*r,y,.021),Vector3(.012,.011,.011),GOLD)
	arm.finish()
	trim.finish()
