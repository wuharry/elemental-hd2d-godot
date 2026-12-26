extends "res://tools/tide_mage/wizard_robe.gd"
## 月牙夜行輕甲與赤翎。沿用手掌、鞋楦和衣裝掛點，讓腰封跟著骨盆、護胸跟著肩膀。
var variant := 0
const NIGHT := Color("1b192c")
const INK_BLUE := Color("302948")
const SMOKE := Color("524c6b")
const OX := Color("482533")
const RUSSET := Color("5a3038")
const WAX := Color("986042")
const STEEL := Color("909ebc")
const PEARL := Color("d8efff")
const CRIMSON := Color("bd2139")
const MAROON := Color("65132a")
var _sash := Node3D.new()
var _metal: Color
var _edge: Color
var _fabric: Color
var _shade: Color
var _left_glove := preload("res://tools/tide_mage/wizard_glove.gd").new()


func build(j: Dictionary) -> void:
	_metal = GOLD if variant else STEEL
	_edge = LIGHT if variant else PEARL
	_fabric = CRIMSON if variant else Color("534073")
	_shade = MAROON if variant else INK_BLUE
	_doublet(j.chest)
	_baldric(j.chest)
	_war_belt(j.body)
	_muffler(j.chest)
	_skirt_joint = j.skirt.get_parent()
	j.skirt.add_child(_hem)
	_faulds()
	var boots := Boots.new()
	for s: int in [-1,1]:
		var suffix := "_r" if s < 0 else "_l"
		_shoulders.append(j["arm"+suffix].get_parent())
		_hips.append(j["thigh"+suffix].get_parent())
		_vambrace(j["arm"+suffix],j["fore"+suffix],s)
		_glove(j["hand"+suffix],s<0)
		_greave(j["thigh"+suffix],j["shin"+suffix],s)
		boots._foot(j["foot"+suffix])


func pose(t: float, stride: float, motion: float, cast: float, roll: float, _gesture := 0.) -> void:
	var tuck := smoothstep(.015,.26,roll)*(1.-smoothstep(.72,.98,roll))
	var rise := 0.
	for hip in _hips:
		var leg := -hip.basis.y
		rise = maxf(rise,atan2(leg.z,-leg.y))
	var step := sin(stride-.6)*motion
	_hem.rotation = Vector3(-maxf(0.,rise-.54)-_skirt_joint.rotation.x,.077*step,.04*step)
	_hem.scale = Vector3(1.,1.-.40*tuck,1.)
	_sash.rotation = Vector3(.04*sin(t*2.5)+.29*motion+.13*sin(PI*cast),.14*step,.08*step+.03*sin(t*1.9))
	_sash.scale.y = 1.-.46*tuck
	for i in 2:
		var lift := smoothstep(-.955,-.47,-_shoulders[i].basis.y.y)
		for part in _cape: part.set_blend_shape_value(i,lift)


func _diamond(part: Geo, at: Vector3, x: float, y: float, color: Color) -> void:
	var crossbar := Vector3.RIGHT*x
	var tip := Vector3.UP*y
	var corners := [at+tip,at+crossbar,at-tip,at-crossbar]
	for i in 4:
		part.tri(corners[i],at+Vector3.BACK*x*.43,corners[(i+1)%4],
				color if i==0 or i==3 else color.darkened(.33))


func _doublet(root: Node3D) -> void:
	var leather := Geo.new(root,"leather")
	cut._profile(leather,[[-.181,.138,.096],[-.080,.145,.112],[-.019,.144,.116],
		[.061,.160,.126],[.15,.184,.144,.007],[.206,.194,.128,.01],
		[.253,.198,.113],[.294,.169,.094],[.319,.082,.076],[.358,.067,.069]],
		[NIGHT,OX,RUSSET,INK_BLUE,SMOKE,INK_BLUE,NIGHT,INK_BLUE,NIGHT,NIGHT],32)
	for s in [-1.,1.]:
		leather.tube([Vector3(.068*s,-.055,.100),Vector3(.075*s,.051,.110),
				Vector3(.095*s,.134,.131),Vector3(.143*s,.241,.087)],.006,NIGHT)
	# 斜疊三片胸革，沿著肋骨的弧度往背面包。
	for layer in 3:
		var rows := []
		for h: float in [0.,.07,.14,.89,1.]:
			var row := []
			for i in 41:
				var a := TAU*i/40.
				var y := -.069+.057*layer+.079*h+.052*absf(sin(a))
				var r := .163+.011*layer-.006*h
				row.append(Vector3(r*sin(a),y,(r-.028)*cos(a)))
			rows.append(row)
		leather.grid(rows,[NIGHT,SMOKE,INK_BLUE,INK_BLUE,NIGHT])
	leather.finish_with_outline(.66,NIGHT)


func _baldric(root: Node3D) -> void:
	var strap := Geo.new(root,"leather")
	var metal := Geo.new(root,"metal")
	for z: float in [1.,-1.]:
		var rows := []
		for i in 21:
			var t := i/20.
			var row := []
			for dx: float in [-.031,-.026,-.021,0.,.021,.026,.031]:
				var x := .154-.306*t+dx
				var y := -.043+.344*t+.68*dx
				var curve := .168-.064*pow(2.*t-1.,2.)-.069*smoothstep(.54,.68,t)*(1.-variant)
				row.append(Vector3(x,y,z*curve-.52*dx*(1.-2.*t)*z))
			rows.append(row)
		strap.grid(rows,RUSSET)
		for k in [1,5]:
			var pts := []
			for row: Array in rows: pts.append(row[k])
			strap.tube(pts,.0034,WAX)
		for i in [4,6,8]:
			metal.ellipsoid(rows[i][3],Vector3.ONE*.007,_edge,8,5)
	_diamond(metal,Vector3(.023,.108,.168),.037,.043,_metal)
	_diamond(metal,Vector3(.023,.108,.181),.022,.028,_shade)
	strap.finish_with_outline(.45,NIGHT)
	metal.finish_with_outline(.50,NIGHT)


func _war_belt(root: Node3D) -> void:
	var cloth := Geo.new(root)
	var trim := Geo.new(root,"metal")
	cut._profile(cloth,[[.018,.162,.123],[.023,.18,.14],[.042,.185,.146],
		[.066,.181,.15],[.102,.175,.146],[.14,.165,.141],[.155,.142,.114]],
		[NIGHT,_shade,_fabric,_shade,_fabric,_shade,NIGHT])
	var rows := []
	for h: float in [-.037,-.034,-.029,.029,.034,.037]:
		var row := []
		for i in 49:
			var a := TAU*i/48.
			row.append(Vector3(.196*sin(a),.096+h-.035*sin(a),.164*cos(a)))
		rows.append(row)
	cloth.grid(rows,[NIGHT,WAX,OX,RUSSET,WAX,NIGHT])
	_diamond(trim,Vector3(-.024,.10,.166),.065,.064,_metal)
	_diamond(trim,Vector3(-.024,.10,.185),.045,.045,NIGHT)
	_diamond(trim,Vector3(-.024,.10,.200),.022,.027,_edge)
	# 腰包附有弧形蓋襟與單扣。
	var bag := Node3D.new()
	root.add_child(bag)
	bag.position = Vector3(.164,.018,.091)
	bag.rotation = Vector3(.09,.89,-.16)
	var pouch := Geo.new(bag,"leather")
	cut._profile(pouch,[[-.071,.035,.024],[-.059,.067,.046],[-.040,.076,.05],
			[.028,.077,.053],[.05,.070,.046],[.061,.048,.031]], [NIGHT,OX,RUSSET,OX,RUSSET,NIGHT],16)
	cut._profile(pouch,[[.002,.076,.055],[.009,.084,.060],[.046,.080,.058],
			[.064,.074,.045],[.068,.01,.010]], [OX,WAX,RUSSET,RUSSET,OX],16)
	pouch.ellipsoid(Vector3(0,.011,.059),Vector3(.012,.013,.007),GOLD,10,5)
	pouch.finish_with_outline(.55,NIGHT)
	cloth.finish_with_outline(.6,NIGHT)
	trim.finish_with_outline(.57,NIGHT)


func _muffler(root: Node3D) -> void:
	var collar := Geo.new(root)
	var trims := Geo.new(root,"metal")
	# 披肩由頸部朝肩窩落下，赤翎只覆在左肩。
	var rows := []
	for t: float in [0.,.06,.12,.18,.7,1.]:
		var row := []
		for i in 49:
			var a := TAU*i/48.
			var u := sin(a)
			var v := cos(a)
			var size := smoothstep(-.43,.76,u) if variant else 1.
			var extent := (1.-t)*size
			var y := .315-extent*(.078+.09*(1.-absf(u)))
			row.append(Vector3((.132+.186*extent)*u,y,(.136+.076*extent)*v))
		rows.append(row)
	collar.grid(rows,[NIGHT,_metal,_metal,_shade,_fabric,_shade])
	trims.tube(rows[3],.0035,_edge,6)
	_lift_shoulders(collar.finish_with_outline(.61,NIGHT))
	_lift_shoulders(trims.finish_with_outline(.4,NIGHT))
	var wrap := Geo.new(root)
	var folds := []
	for v: float in [0.,.16,.32,.57,.88,1.,1.08]:
		var row := []
		for i in 49:
			var a := TAU*i/48.
			var rad := .157+.01*sin(v*12.)-.067*maxf(0.,v-.81)
			var y := .244+.128*v+.023*cos(2.*a+v*3.)-.048*cos(a)*(1.-v)
			row.append(Vector3(rad*sin(a),y,rad*cos(a)))
		folds.append(row)
	wrap.grid(folds,[_shade,_fabric,_shade,_fabric,_shade,_fabric,NIGHT])
	wrap.finish_with_outline(.59,NIGHT)
	var brooch := Geo.new(root,"metal")
	var at := Vector3(.104,.281,.133)
	_diamond(brooch,at,.039,.047,_edge)
	_diamond(brooch,at+Vector3.BACK*.013,.027,.031,_shade)
	_diamond(brooch,at+Vector3.BACK*.024,.011,.016,_edge)
	brooch.finish_with_outline(.50,NIGHT)
	root.add_child(_sash)
	_sash.position = Vector3(.034,.274,-.135)
	var silk := Geo.new(_sash)
	for s: float in [-1.,1.]:
		var tails := []
		for t: float in [0.,.14,.33,.57,.78,.9,.94,.965,1.]:
			var row := []
			for i in 15:
				var u := i/7.-1.
				var w := (.044+.102*t) if not variant else (.047+.008*t)
				var x := s*(.071+.091*t)+w*u
				if variant: x += .27*t*t
				var z := -.094*sin(PI*.87*t)-.105*t+.012*cos(PI*u)
				var y := -(.602+.041*s)*t+.109*absf(u)*pow(t,5.)
				row.append(Vector3(x,y,z))
			tails.append(row)
		silk.grid(tails,[_shade,_fabric,_shade,_fabric,_fabric,_shade,_metal,_metal,_shade])
	silk.finish_with_outline(.77,NIGHT)


func _faulds() -> void:
	var hide := Geo.new(_hem,"leather")
	var trim := Geo.new(_hem,"metal")
	cut._profile(hide,[[-.142,.191,.135],[-.084,.207,.148],[.001,.196,.139],
			[.051,.176,.123],[.079,.148,.124]], [NIGHT,INK_BLUE,NIGHT,INK_BLUE,NIGHT])
	for k in 8:
		var panels := []
		for t: float in [0.,.07,.12,.24,.92,1.]:
			var row := []
			for i in 11:
				var u := i/5.-1.
				var a := TAU*(k+u*.494)/8.
				var length := .213-.036*cos(a)+.053*(1.-absf(u))
				var y := .055-length*(1.-t)
				var r := .238-.055*t
				row.append(Vector3(r*sin(a),y,(r-.062)*cos(a)))
			panels.append(row)
		var tint := _fabric if (k==0 or k==4) else INK_BLUE
		hide.grid(panels,[NIGHT,_metal,tint,tint,NIGHT,OX])
		trim.ellipsoid(panels[3][5],Vector3.ONE*.008,_edge,8,5)
	hide.finish_with_outline(.65,NIGHT)
	trim.finish_with_outline(.42,NIGHT)


func _vambrace(upper: Node3D, lower: Node3D, s: int) -> void:
	var arm := Geo.new(upper)
	var buckle := Geo.new(upper,"metal")
	cut._profile(arm,[[-.34,.029,.037],[-.304,.058,.059],[-.256,.061,.062],
			[-.182,.068,.071],[-.11,.076,.080],[-.04,.082,.088],[.015,.083,.086],
			[.054,.062,.064],[.074,.017,.018]], [NIGHT,INK_BLUE,SMOKE,INK_BLUE,NIGHT,INK_BLUE,SMOKE,NIGHT,NIGHT])
	cut._profile(arm,[[-.196,.064,.066],[-.19,.077,.078],[-.156,.079,.083],[-.149,.071,.079]],
			[OX,WAX,RUSSET,NIGHT])
	if variant and s<0:
		for k in 3:
			var y := -.146+.055*k
			var r := .107+.007*k
			cut._profile(buckle,[[y,r,.102],[y+.012,r+.004,.106],[y+.022,r+.003,.106],
					[y+.083,r-.023,.081]], [GOLD,_edge,SMOKE,INK_BLUE])
		_diamond(buckle,Vector3(0,-.018,.112),.031,.052,GOLD)
	buckle.ellipsoid(Vector3(.037*s,-.172,.072),Vector3.ONE*.009,_edge,8,4)
	arm.finish_with_outline(.55,NIGHT)
	buckle.finish_with_outline(.44,NIGHT)
	var guard := Geo.new(lower,"leather")
	var rivets := Geo.new(lower,"metal")
	cut._profile(guard,[[-.300,.041,.043],[-.283,.054,.058],[-.241,.054,.058],
			[-.144,.062,.068],[-.088,.068,.072],[-.053,.062,.065],[.001,.055,.055],
			[.032,.029,.039]], [NIGHT,OX,RUSSET,OX,WAX,INK_BLUE,INK_BLUE,NIGHT])
	for k in 3:
		var y := -.249+.065*k
		var r := .058+.005*k
		cut._profile(rivets,[[y,r,r+.004],[y+.008,r+.005,r+.007],[y+.038,r+.004,r+.005],
				[y+.045,r+.003,r+.004]], [_metal,_edge,SMOKE,NIGHT])
		_diamond(rivets,Vector3(0,y+.020,r+.007),.012,.019,_metal)
	guard.finish_with_outline(.57,NIGHT)
	rivets.finish_with_outline(.42,NIGHT)


func _glove(parent: Node3D, grip: bool) -> void:
	if not grip:
		_left_glove.build(parent,_metal)
		return
	var hand := Geo.new(parent,"leather")
	_grip(hand)
	for i in hand._c.size():
		hand._c[i] = OX if hand._c[i]!=SKIN else RUSSET
	hand.finish_with_outline(.5,NIGHT)


func grip_item(socket: Node3D, item: int, carry: float, toss: float) -> void:
	_left_glove.grip_item(socket,item,carry,toss)


func _greave(thigh: Node3D, shin: Node3D, s: int) -> void:
	var knit := Geo.new(thigh)
	cut._profile(knit,[[-.487,.029,.032],[-.451,.060,.066],[-.406,.066,.072],
			[-.270,.083,.084],[-.12,.095,.098],[-.047,.088,.083],[.036,.069,.068]],
			[NIGHT,INK_BLUE,INK_BLUE,SMOKE,INK_BLUE,NIGHT,NIGHT])
	for y: float in [-.306,-.245]:
		var r := .084+.08*(y+.306)
		cut._profile(knit,[[y,r,r],[y+.005,r+.005,r+.005],[y+.034,r+.004,r+.004],
				[y+.039,r,r]], [OX,WAX,OX,NIGHT])
	knit.finish_with_outline(.65,NIGHT)
	var boot := Geo.new(shin,"leather")
	var metal := Geo.new(shin,"metal")
	cut._profile(boot,[[-.455,.038,.045],[-.411,.061,.067],[-.37,.067,.071],
			[-.343,.062,.071],[-.279,.059,.061],[-.175,.074,.079,-.008],
			[-.123,.074,.081,-.012],[-.067,.069,.072],[.004,.061,.069],
			[.043,.038,.044]], [NIGHT,OX,RUSSET,OX,INK_BLUE,INK_BLUE,SMOKE,NIGHT,INK_BLUE,NIGHT])
	for y: float in [-.359,-.105]:
		var r := .075 if y<-.2 else .085
		cut._profile(boot,[[y,r-.012,r-.004],[y+.003,r,r],[y+.044,r+.002,r+.003],
				[y+.050,r-.006,r-.003]], [OX,WAX,RUSSET,NIGHT])
		_diamond(metal,Vector3(.029*s,y+.022,r-.004),.016,.021,_metal)
	var rows := []
	for t: float in [0.,.09,.76,.84,.96,1.]:
		var row := []
		for k in 17:
			var u := k/8.-1.
			var y := -.311+.03*absf(u)+t*(.342-.087*absf(u))
			var radius := .062+.018*sin(t*PI)
			row.append(Vector3(radius*sin(u),y,radius*cos(u)+.016+.009*(1.-absf(u))))
		rows.append(row)
	metal.grid(rows,[_metal,INK_BLUE,SMOKE,_metal,_edge,INK_BLUE])
	_diamond(metal,Vector3(0,-.074,.110),.020,.054,_edge)
	_diamond(metal,Vector3(0,-.074,.115),.012,.040,_shade)
	boot.finish_with_outline(.62,NIGHT)
	metal.finish_with_outline(.55,NIGHT)
