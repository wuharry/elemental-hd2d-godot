extends RefCounted
## 轉台用坎蒂絲。以下剪裁座標用毫米，+Z 朝前。
const Geo := preload("res://tools/tide_mage/mesh.gd")
const SUN := Color("edc589")
const AUREATE := Color("cf9856")
const FLAX := Color("f4ede2")
const LILAC := Color("d3c9d5")
const NIGHT := Color("1d163e")
const RIM := Color("fff0c6")
const BRONZE := Color("a3643d")
const VELVET := Color("312053")
const INK := Color("201531")
const BLUE := Color("51428a")
const HAZE := Color("8571b3")
const SILK := Color("fffaee")
const FOLD := Color("bbb6cd")
const SKIN := Color("eab387")
const DUSK := Color("c58266")


func build(j: Dictionary) -> void:
	_bodice(j.chest)
	_sash(j.body)
	for s:float in [-1.,1.]:
		var suffix := "_r" if s<0 else "_l"
		_arm(j["arm"+suffix],j["fore"+suffix],j["hand"+suffix],s)
		_leg(j["thigh"+suffix],j["shin"+suffix],j["foot"+suffix],s)


func _p(x: float,y: float,z: float) -> Vector3:
	return Vector3(x,y,z)*.001


func _spin(g: Geo, rings: Array, shade: Variant, sides:=36) -> void:
	var rows := []
	for r in rings:
		rows.append(Vector4(r[0],r[1],r[2],r[3] if r.size()>3 else 0)*.001)
	# 局部暖色半影沿肢體曲面轉折，亮面保留大面積平塗。
	var swatches := []
	for index in rings.size():
		var base: Color = shade if shade is Color else shade[index]
		var colors := []
		for k in sides+1:
			var a := TAU*k/sides
			var rim := smoothstep(.30,.66,sin(a))
			var occlusion := smoothstep(.30,.56,-cos(a))
			var band := smoothstep(.01,.16,-sin(a))*(1.-smoothstep(.66,.90,-sin(a)))
			if g._style=="skin":
				colors.append(base.lerp(DUSK,.52*maxf(rim,occlusion)).lerp(Color("f4c095"),.27*band))
			elif g._style=="metal":
				var gobo:float = cos(a*4.+rows[index].x*15.)
				var tint := base.lerp(BRONZE,.65*smoothstep(.08,.85,-gobo))
				colors.append(tint.lerp(RIM,.72*smoothstep(.76,.99,gobo)))
			else:
				var warp:float = .5+.5*cos(a*5.+rows[index].x*13.)
				var tint:Color = base.lerp(NIGHT,.43*warp)
				colors.append(tint.lerp(HAZE,.21*band*(1.-warp)))
		swatches.append(colors)
	g.loft(rows,swatches,sides)


# 橢圓金托與翻光切面分開生成。外緣背光，上左一條小切面收亮。
func _stone(g: Geo,c: Vector3,rx: float,ry: float,blue:=false) -> void:
	var ring := []
	var rim := []
	var side := []
	var crown := []
	var glint := []
	var tint := []
	var low := Color("0353a2") if blue else Color("301535")
	var high := Color("42eaff") if blue else Color("9154bd")
	for k in 25:
		var a := k*TAU/24.
		var v := _p(rx*cos(a),ry*sin(a),0)
		ring.append(c+v*1.49-_p(0,0,4))
		rim.append(c+v*1.20+_p(0,0,1))
		side.append(c+v*.99)
		crown.append(c+v*.66+_p(0,0,4))
		var warm := SUN.lerp(BRONZE,.94*smoothstep(-.15,.4,cos(a+.36)))
		glint.append(warm.lerp(RIM,.88*smoothstep(.71,.94,sin(a))))
		tint.append(low.lerp(high,smoothstep(-.46,.50,-sin(a))))
	g.grid([ring,rim,side],[BRONZE,glint,SUN])
	g.tube(ring,.001,BRONZE)
	g.tube(side,.0016,INK)
	for k in 24:
		g.quad(side[k],side[k+1],crown[k+1],crown[k],tint[k])
		g.tri(crown[k],crown[k+1],c+_p(0,0,6),low.lerp(high,.38))
	g.ellipsoid(c+_p(-.33*rx,.40*ry,5.2),_p(.21*rx,.24*ry,1.4),Color("fff4df"),10,5)
	g.ellipsoid(c+_p(.36*rx,-.44*ry,4.8),_p(.12*rx,.08*ry,1.),high,10,5)


func _drop(g: Geo, at: Vector3, radius: float) -> void:
	g.tube([at,at+_p(0,-2*radius,0),at+_p(0,-2.36*radius,0),at+_p(0,-2.65*radius,0)],
		[.0015,.001*radius,.00082*radius,.0003],[BRONZE,SUN,RIM,SUN],12)


func _crescent(g: Geo, c: Vector3, size: float, angle: float) -> void:
	var pts := []
	var radii := []
	var colors := []
	for i in 33:
		var t := i/32.
		var a := angle+lerpf(-2.37,2.37,t)
		pts.append(c+_p(size*cos(a),size*sin(a),0))
		radii.append(.001*size*(.012+.338*pow(sin(t*PI),.68)))
		colors.append(BRONZE.lerp(RIM,.60+.32*cos(t*PI*6.)))
	g.tube(pts,radii,colors,8)


func _pleat(a: float,t: float) -> Vector3:
	var u := absf(sin(a))
	var front := smoothstep(.08,.70,cos(a))
	var crest := sin(PI*t)
	var cut := front*(sin(PI*minf(u*1.1,1.))*26.-8.)
	var y := 53.+t*(143.+cut)+16.*u*(1.-t)
	var x := (135.+23.*t+12.*crest)*sin(a)
	var z := (98.+t*20.+crest*10.)*cos(a)+front*(35.+25.*sin(u*PI))*crest
	return _p(x,y,z)


# 膚色基底和外層交疊織物共用弧面，以免在背面產生縫隙。
func _bodice(parent: Node3D) -> void:
	var skin := Geo.new(parent,"skin")
	var cloth := Geo.new(parent)
	var gold := Geo.new(parent,"metal")
	_spin(skin,[[-264,159,112],[-214,174,119],[-178,165,110],[-135,146,102],[-93,123,96],
		[-56,116,90],[-23,118,87],[38,133,93],[108,149,101],[187,153,111,3],[233,159,100],
		[273,187,85],[296,166,75],[316,107,65],[333,63,53],[352,50,49],[368,45,44],[381,41,41,1],
		[394,39,40,1],[406,39,40,2],[416,40,41,3],[419,40,41,4],[421,40,42,5],
		[423,40,44,8],[429,41,46,9],[445,44,53,12],[468,46,54,10]],
		[DUSK,DUSK,SKIN,SKIN,SKIN,SKIN,SKIN,DUSK,SKIN,SKIN,SKIN,SKIN,SKIN,SKIN,DUSK,DUSK,
		SKIN,SKIN,Color("d99a75"),Color("cb896a"),DUSK,DUSK,DUSK,DUSK,DUSK,DUSK,DUSK])
	# 斜襟的褶痕從腰扣向兩側放射。折線顏色和實體起伏沿同一條裁線。
	var rows := []
	var dye := []
	var heights := [0.,.03,.12,.30,.35,.425,.57,.66,.71,.82,.98,1.,1.04,1.19,1.47,1.78,1.9,2.]
	var ridges := [0.,1.,2.,3.5,2.,-.8,.1,2.,2.3,1.,.4,.1,0.,0.,0.,0.,0.,0.]
	var tones := [BRONZE,SUN,FOLD,FLAX,LILAC,Color("bbb2c2"),LILAC,SILK,SILK,FLAX,LILAC,FOLD,
		INK,NIGHT,VELVET,Color("59355e"),Color("724776"),Color("4b2850")]
	for i in heights.size():
		var part := []
		var palette := []
		for k in 161:
			var a := TAU*k/160.-PI
			var u := absf(sin(a))
			var edge := .088+.742*pow(u,.85)
			var h: float = heights[i]
			var spread := h+.127*sin(a*4.1)*sin(PI*h)
			var t:float = edge*spread if h<=1. else edge+(h-1.)*(1.-edge)
			var crease:float = ridges[i]*sin(u*PI)*cos(a)
			part.append(_pleat(a,t)+_p(0,0,crease))
			var tint: Color = tones[i]
			if h<=1.:
				tint=tint.lerp(Color("8f7c9d"),.48*smoothstep(.61,.945,u))
			else:
				tint=tint.lerp(INK,.78*smoothstep(.33,.89,u))
				tint=tint.lerp(Color("ae7a99"),.14*smoothstep(1.45,1.88,h)*sin(PI*u))
			palette.append(tint)
		rows.append(part)
		dye.append(palette)
	cloth.grid(rows,dye)
	gold.tube(rows[11],.0024,SUN)
	gold.tube(rows[0],.0026,RIM)
	for s: float in [-1.,1.]:
		var braid := []
		var leaf := []
		var shades := []
		# 內側金格亦以弧面生成，避免在斜角時和內襯相交。
		for i in 33:
			var a := i*.025
			var edge := .088+.742*pow(sin(a),.85)
			var strip := []
			var width := sin(PI*i/32.)*.155
			for k in 6:
				var t := edge+width*k/5.
				strip.append(_pleat(s*a,t)+_p(s*1.2*sin(a),0,2.35))
			braid.append(strip[-1]+_p(0,0,.65))
			leaf.append(strip)
			shades.append([FOLD,LILAC,SILK,FLAX,FLAX,FOLD])
			if i in [5,13,22,29]:
				gold.tube(strip,.0023,[BRONZE,SUN,RIM,SUN,RIM,BRONZE])
		gold.tube(braid,.0028,AUREATE)
		cloth.grid(leaf,shades)
	for s:float in [-1.,1.]:
		# 肩帶與兩道金邊
		var strip := []
		for c in [[45,324,66,15],[58,300,80,18],[74,271,90,20],[91,234,99,22],[109,204,106,22],[123,170,115,22],[132,146,114,18]]:
			strip.append([_p((c[0]-c[3])*s,c[1],c[2]+13),_p((c[0]+c[3])*s,c[1],c[2]-13)])
		cloth.grid(strip,[NIGHT,INK,VELVET,Color("442962"),VELVET,INK,NIGHT])
		var trim := []
		for r in strip: trim.append(r[1])
		gold.tube(trim,.0025,SUN)
		gold.tube([_p(51*s,319,70),_p(78*s,287,89),_p(86*s,278,89)],[.003,.006,.001],RIM)
	# 領圈與安卡
	_spin(gold,[[304,98,83],[310,104,84],[316,90,77],[322,78,68],[346,59,55],[349,62,58],
		[353,61,57],[361,60,56],[377,56,53],[387,51,48],[388,43,44]],
		[BRONZE,RIM,SUN,AUREATE,SUN,BRONZE,RIM,SUN,AUREATE,RIM,BRONZE],56)
	for k in range(-9,10):
		var a := k*.163
		gold.tube([_p(60*sin(a),348,56*cos(a)),_p(77*sin(a),322,69*cos(a)),_p(102*sin(a),310,84*cos(a))],
			[.0006,.0014,.0017],[BRONZE,AUREATE,BRONZE])
		if k%2==0:
			gold.ellipsoid(_p(98*sin(a),306,83*cos(a)),_p(4.2,5.1,4.2),RIM,8,6)
	_stone(gold,_p(0,314,91),14.,17.)
	gold.tube([_p(-32,285,91),_p(-19,285,92),_p(19,285,92),_p(32,285,91)],[.011,.006,.006,.011],[AUREATE,RIM,SUN,AUREATE])
	gold.tube([_p(0,296,90),_p(0,265,100),_p(0,235,114),_p(0,227,117)],[.008,.006,.014,.002],[SUN,RIM,SUN,BRONZE],6)
	# 腰間的流蘇與珍珠鏈
	gold.ellipsoid(_p(0,62,119),_p(16,16,9),BRONZE,4,4)
	gold.ellipsoid(_p(0,62,121),_p(13,13,9),RIM,4,4)
	gold.tube([_p(0,57,113),_p(0,23,103),_p(0,-60,99),_p(0,-72,101)],[.005,.007,.018,.0002],[AUREATE,RIM,SUN,BRONZE],5)
	for s:float in [-1.,1.]:
		var arc := []
		for i in 14:
			var t := i/13.
			var pt := _p(129*t*s,62.-90.*pow(t,.77),109.*sqrt(1.-.85*t*t))
			if s<0 and i%2==1:
				gold.ellipsoid(pt,_p(8,10,7),AUREATE,12,8)
				gold.ellipsoid(pt+_p(0,2,2),_p(6,7.8,6),RIM,12,8)
			arc.append(pt)
		gold.tube(arc,.003,SUN)
	skin.ellipsoid(_p(0,-84,96),_p(3.5,6,1.5),DUSK)
	# 腹部垂鏈下的夜色三角刺繡。
	var scallops := []
	var hems := []
	for i in 37:
		var t := i/36.
		var a := .242+1.13*t
		var x := -128.*sin(a)
		var z := 103.*cos(a)+5.
		var top := _p(x,62.-90.*pow(absf(x)/129.,.77),z)
		var toe := _p(x,top.y*1000.-17.-71.*t-14.*sin(t*TAU*3.),z+5.)
		scallops.append([top,toe])
		hems.append(toe)
		if i%12==3:
			gold.ellipsoid((top+toe)*.5+_p(0,-9,2),_p(3,5,3),SUN,4,4)
	var stitch_colors := []
	for i in scallops.size():
		var shade := .2+.42*pow(sin(i*PI/12.),2.)
		stitch_colors.append([Color("51314c"),VELVET.lerp(Color("ce9785"),shade)])
	cloth.grid(scallops,stitch_colors)
	gold.tube(hems,.0027,RIM)
	# 肩披由頸圈向外展開。
	var cover := []
	var border := []
	for k in 25:
		var a := k*PI/24.
		var out := _p(-304.+109.*absf(cos(a)),198.+13.*cos(a),87.*cos(a)-7.)
		cover.append([_p(-48,306.+22.*sin(a),66.*cos(a)),_p(-121,249.+89.*sin(a),82.*cos(a)),
			_p(-163,238.+96.*sin(a),95.*cos(a)),_p(-189.-56.*sin(a),225.+50.*sin(a),97.*cos(a)),out])
		border.append(out)
	var colors := []
	for k in cover.size():
		var q := sin(PI*k/24.)
		var light := Color("584078")
		colors.append([INK,VELVET.lerp(light,q*.57),NIGHT.lerp(light,q),VELVET.lerp(light,q*.48),NIGHT])
	cloth.grid(cover,colors)
	# 鎏金護肩上的蝕刻，低亮度斜紋順著布料摺線。
	for i in 4:
		var pts := []
		for k in 6:
			var line:Array = cover[k]
			pts.append(line[1].lerp(line[2],i*.19+.13)+_p(0,0,2))
		cloth.tube(pts,.00095,Color("594478"))
	gold.tube(border,.007,SUN)
	# 深紫肩披上的星點與襯線依附肩面，避免由側面看到飾品懸空。
	for k in [2,4,6,7,10]:
		var at:Vector3 = cover[k][2].lerp(cover[k][3],.31+.21*sin(1.7*k))
		cloth.ellipsoid(at+_p(0,1,1),_p(2,4,2),FOLD,4,4)
	gold.tube([_p(-260,203,87),_p(-241,207,90),_p(-211,212,94),_p(-182,229,94),_p(-167,240,93)],[.005,.006,.006,.005,.002],SUN)
	gold.ellipsoid(_p(-207,214,96),_p(11,11,4),BRONZE,4,6)
	gold.ellipsoid(_p(-207,214,99),_p(7,7,4),RIM,4,6)
	gold.tube([_p(-274,192,75),_p(-258,216,93),_p(-245,285,55)],[.001,.004,.0001],[AUREATE,RIM,SUN])
	gold.tube([_p(-278,184,68),_p(-259,214,76),_p(-245,285,53)],[.003,.021,.001],SUN,6)
	skin.finish_with_outline(.37,Color("94524f"))
	gold.finish()
	cloth.finish()


func _sash(parent: Node3D) -> void:
	var cloth := Geo.new(parent)
	var gold := Geo.new(parent,"metal")
	_spin(cloth,[[-65,176,119],[-33,188,128],[-24,186,126],[-16,184,124],[15,172,114],[46,164,108],[70,158,103]],
		[INK,VELVET,BLUE,FOLD,FOLD,FOLD,VELVET])
	# 腰間斜織絲巾。面料從月牙扣向反側斜纏，保留垂布收束處。
	var scarf := []
	var silk_colors := [FOLD,LILAC,SILK,FLAX,LILAC,FOLD,LILAC,SILK,SILK,LILAC,Color("948494")]
	for i in 11:
		var row := []
		var t := i*.1
		for k in 73:
			var a := TAU*k/72.
			var z := 132.-t*14.+2.8*sin(PI*4.*t)
			var r := 191.-t*24.+2.*cos(PI*t*4.)
			var slope := sin(a)*(.24+.39*sin(t*PI))
			var y := -28.+95.*t+40.*slope
			row.append(_p((r+3)*sin(a),y,(z+3.)*cos(a)))
		scarf.append(row)
	cloth.grid(scarf,silk_colors)
	# 星夜披風。披片分兩瓣，轉身可見暗紫的內層。
	for s:float in [-1.,1.]:
		var rows := []
		var colors := []
		for i in 41:
			var t := i/40.
			var row := []
			var paint := []
			for k in 29:
				var u := k/28.
				var w := sin(t*PI)
				var x := s*(20.+u*(202.+91.*w-139.*pow(t,4.))+(1.-t)*(1.-u)*20.)
				var y := 466.-t*(1099.-174.*u)-47.*u
				var z := -86.-94.*t-116.*w+(31.*u+16.*sin(PI*3*u))*w
				x *= .812+.188*smoothstep(0.,.27,t)
				row.append(_p(x,y,z))
				var ridge := .5+.5*sin(PI*3.*u+t*.53)
				var col := NIGHT.lerp(VELVET,.45+ridge*.5).lerp(HAZE,t*t*.88)
				col=col.lerp(Color("6e568a"),ridge*.25*smoothstep(.35,.74,u))
				if k in [0,1,27,28] or i>38: col=INK
				if k==2 or i==38: col=SUN

				paint.append(col)
			rows.append(row)
			colors.append(paint)
		cloth.grid(rows,colors)
		var tail: Vector3 = rows[-1][0]
		_drop(gold,tail,6)
		_crescent(gold,tail-_p(0,39,0),20.,PI if s<0 else 0.)
		# 依兩瓣的織物座標縫上月紋與星點。
		var stitch := Geo.new(parent,"ink")
		for k in 37:
			var kx := 4+int(posmod(k*31,19))
			var ky := 20+int(posmod(k*11,17))
			var at:Vector3 = rows[ky][kx]
			var size := 1.0+1.37*absf(sin(3.1*k))
			stitch.ellipsoid(at,_p(size,size*1.45,size),FOLD,4,4)
		for d: float in [-1.,1.]:
			var loop := []
			var inner := []
			for k in 17:
				var u := k/16.
				var strip: Array = rows[14+k]
				var idx := 14.-9.*sin(u*PI)*d
				var at:Vector3 = strip[int(idx)].lerp(strip[int(idx)+1],fposmod(idx,1.))
				loop.append(at+_p(0,0,-3.))
				if k in [0,8,16]:
					stitch.ellipsoid(at+_p(0,0,-4.),_p(6,12,3),FOLD,4,4)
				if k>3 and k<13:
					var center:Vector3 = strip[14]
					var f := (1.-absf(k-8.)*.25)
					inner.append(center+_p(32.*d*f*f,0,-5))
			stitch.tube(loop,.0024,HAZE)
			stitch.tube(inner,.003,SUN)
		stitch.finish()
	# 背面深紫繫結
	for s:float in [-1.,1.]:
		var ties := []
		for c in [[45,554,-55,18],[72,537,-75,18],[91,491,-104,25],[111,443,-114,36],[107,418,-110,39]]:
			ties.append([_p((c[0]-c[3])*s,c[1],c[2]),_p((c[0]+c[3])*s,c[1],c[2])])
		cloth.grid(ties,VELVET)
		gold.tube([ties[0][0],ties[1][0],ties[2][0],ties[3][0],ties[4][0]],.0036,SUN)
		gold.tube([_p(0,432,-128),_p(44*s,446,-118),_p(73*s,439,-116)],.005,SUN)
	gold.ellipsoid(_p(0,432,-128),_p(30,37,9),SUN,6,6)
	gold.ellipsoid(_p(0,432,-135),_p(21,29,10),VELVET,6,6)
	gold.ellipsoid(_p(-4,441,-144),_p(5,8,2),HAZE,6,6)
	_drop(gold,_p(0,404,-146),11)
	# 腰帶左側漸層斜襬，星藤刺繡。
	var panel := []
	var silk := []
	for i in 21:
		var row := []
		var t := i/20.
		for k in 15:
			var u := k/14.
			var a := .85+1.04*u
			row.append(_p((182.+61.*t)*sin(a),14.-t*(322.-126.*u),(151.+32.*t)*cos(a)+10.*sin(PI*t)))
		panel.append(row)
		silk.append(FOLD.lerp(BLUE,pow(t,.87)))
	cloth.grid(panel,silk)
	gold.tube(panel[-1],.003,INK)
	var vine := []
	for i in 16:
		var idx := int(6+2.4*sin(i*.4))
		var at:Vector3 = panel[4+i][idx]
		vine.append(at+_p(3,0,1))
		if i in [5,9,13]:
			gold.tube([at+_p(3,0,1),at+_p(7,4,-16),at+_p(7,17,-25)],[.002,.005,.0001],SILK)
	gold.tube(vine,.0025,FOLD)
	# 佩帶與月牙腰扣
	_crescent(gold,_p(146,36,110),48.,.37)
	gold.ellipsoid(_p(186,52,119),_p(11,17,7),AUREATE,4,4,Vector3(0,0,.39))
	gold.ellipsoid(_p(186,52,125),_p(7,12,3),RIM,4,4,Vector3(0,0,.39))
	cloth.ellipsoid(_p(-189,-53,73),_p(36,92,26),INK,12,8,Vector3(.045,0,-.25))
	gold.ellipsoid(_p(-185,-50,102),_p(24,42,7),SUN,6,6)
	_stone(gold,_p(-185,-50,112),14.,24.,true)
	gold.tube([_p(-179,43,87),_p(-197,-69,101),_p(-208,-125,87)],.003,SUN)
	# 正面織金垂布
	var rows := []
	var shades := []
	for i in 35:
		var t := i/34.
		var row := []
		var paint := []
		for k in 33:
			var u := (k-16.)/16.
			var w := absf(u)
			row.append(_p(u*(49.+23.*t*t)+6.*sin(TAU*t),76.-t*589.-66.*pow(t,8.)*(1.-w),135.+24.*sin(t*PI)+6.*cos(PI*u*2.)))
			var c := INK.lerp(Color("6a416d"),.88*t)
			c=c.lerp(Color("80609d"),.16*pow(cos(PI*u*2.+t),2.))
			if abs(k-16) in [7,12,16] or i==34: c=SUN
			paint.append(c)
		rows.append(row)
		shades.append(paint)
	cloth.grid(rows,shades)
	for n in [1,16,31]:
		var p: Vector3 = rows[-1][n]
		gold.ellipsoid(p,_p(17,17,6),SUN)
		gold.ellipsoid(p+_p(0,0,6),_p(9,9,3),VELVET)
		_drop(gold,p-_p(0,17,0),13.)
	for side: float in [-1.,1.]:
		gold.tube([_p(-5,-450,141),_p(side*23.-3.,-495,148),_p(0,-540,151)],[.001,.003,.001],SUN)
	cloth.finish()
	gold.finish()


func _arm(arm: Node3D, fore: Node3D, hand: Node3D, s: float) -> void:
	# 手掌維持在髖部，先在胸口座標中解肘關節，讓兩節長度不變。
	var wrist := _p(-199,-123,120) if s<0 else _p(308,-292,66)
	var dir := wrist-arm.position
	var n := dir.normalized()
	var d := (.301*.301-.28*.28+dir.length_squared())/(2.*dir.length())
	var elbow := n*d+_p(s*500,-71,-165).slide(n).normalized()*sqrt(maxf(0.,.301*.301-d*d))
	arm.basis = Basis(Quaternion(Vector3.DOWN,elbow.normalized()))
	var low := Basis(Quaternion(Vector3.DOWN,(dir-elbow).normalized()))
	fore.basis = arm.basis.inverse()*low
	hand.basis = low.inverse()*Basis.from_euler(Vector3(.06,.26*s,.97 if s<0 else .18))
	var skin := Geo.new(arm,"skin")
	_spin(skin,[[-305,36,37],[-264,38,39],[-198,42,45],[-112,49,50],[-64,50,54],[-24,54,59],
		[-5,54,57],[13,50,51],[27,39,42],[37,27,28],[42,14,17],[43,1,1]],SKIN)
	skin.finish()
	var metal := Geo.new(arm,"metal")
	var cloth := Geo.new(arm)
	if s<0:
		_spin(metal,[[-107,52,55],[-104,55,58],[-95,55,58],[-92,54,57]],[BRONZE,SUN,RIM,SUN])
		_spin(cloth,[[-96,55,57],[-74,57,60],[-42,60,64],[14,55,58],[28,48,48],[36,31,31],[46,16,16],[49,1,1]],VELVET)
	else:
		_spin(metal,[[-144,51,55],[-139,52,56],[-129,56,58],[-110,54,57],[-103,52,53]],[SUN,BRONZE,SUN,RIM,SUN])
		_spin(cloth,[[-309,67,60],[-240,62,56],[-180,54,54],[-127,52,54]],VELVET)
		metal.ellipsoid(_p(10,-110,49),_p(26,40,11),SUN,4,6)
		_stone(metal,_p(10,-110,65),12.,21.)
	cloth.finish()
	metal.finish()
	skin = Geo.new(fore,"skin")
	skin.ellipsoid(Vector3.ZERO,_p(37,39,38),SKIN)
	_spin(skin,[[-282,24,24],[-189,32,31],[-89,42,42],[-48,41,42],[1,35,36]],SKIN)
	skin.finish()
	cloth = Geo.new(fore)
	metal = Geo.new(fore,"metal")
	if s<0:
		_spin(cloth,[[-265,29,30],[-246,30,31],[-137,43,42],[-74,47,48],[-14,45,45]],INK)
		_spin(metal,[[-73,46,48],[-66,49,50],[-31,46,48],[-16,48,48],[-12,43,44]],[BRONZE,SUN,SUN,RIM,SUN])
		_spin(metal,[[-268,28,29],[-258,32,32],[-253,32,32]],SUN)
		for side in [-1.,1.]:
			metal.tube([_p(27*side,-58,41),_p(24*side,-116,38),_p(0,-185,39),_p(-20*side,-250,23)],.0038,SUN)
		metal.ellipsoid(_p(0,-113,45),_p(14,37,8),SUN,4,6)
		_stone(metal,_p(0,-113,55),8.3,22.,true)
	else:
		_spin(cloth,[[-225,75,72],[-187,71,67],[-88,68,62],[-12,69,61],[23,69,61]],VELVET)
		_spin(metal,[[-271,31,31],[-265,35,36],[-243,38,38],[-239,34,34],[-227,36,36],[-210,35,36]], [BRONZE,SUN,BRONZE,SUN,RIM,SUN])
		_spin(metal,[[-231,73,68],[-227,77,74],[-221,76,73],[-217,75,73]],[BRONZE,SUN,RIM,AUREATE])
		_spin(metal,[[-210,75,70],[-208,75,70]],AUREATE)
		for k in 8:
			var lattice := []
			for i in 17:
				var t := i/16.
				var a := .125*TAU*k+sin(t*PI)*.147-.07
				var r := 74.-5.*t
				lattice.append(_p(r*sin(a),-215.+116.*t,(r-5.)*cos(a)))
			cloth.tube(lattice,.00125,Color("593877"))
		# 左袖窗邊壓了兩道細緣，袖尾以小金菱收邊。
		for i in 16:
			var a := TAU*i/16.
			metal.ellipsoid(_p(74.*sin(a),-203,70.*cos(a)),_p(4,7,4),SUN,4,4)
		# 前臂披帶邊框與懸墜。
		var panels := []
		for i in 17:
			var t := i/16.
			panels.append([_p(-36-73*t,-135.-171*t,-47-89*t),_p(64.-37*t,-116.-310*t,-27.-129*t)])
		cloth.grid(panels,VELVET)
		metal.tube(panels[-1],.005,SUN)
		_drop(metal,panels[-1][1],12)
		var oval := _p(8,-55,62)
		metal.ellipsoid(oval,_p(39,82,6),SUN,6,10,Vector3(0,0,.29))
		for side:float in [-1.,1.]:
			var pin := oval+_p(-side*23.,side*72.,1)
			metal.ellipsoid(pin,_p(11,23,4),SUN,4,4,Vector3(0,0,.29))
			metal.ellipsoid(pin+_p(-side*3.,side*8.,3),_p(4,9,2),AUREATE,4,4,Vector3(0,0,.29))
		skin = Geo.new(fore,"skin")
		skin.ellipsoid(oval+_p(0,0,3),_p(31,69,6),SKIN,6,10,Vector3(0,0,.29))
		skin.finish()
	metal.finish()
	cloth.finish()
	skin = Geo.new(hand,"skin")
	skin.loft([Vector4(-.086,.024,.011,.004),Vector4(-.072,.037,.016,.006),Vector4(-.043,.036,.020,.005),
		Vector4(-.016,.029,.019,.001),Vector4(.002,.025,.023,0)],SKIN)
	var nails := Geo.new(hand)
	var charm := Geo.new(hand,"metal")
	for k in 4:
		var x := (k-1.5)*17.*s
		var length: float = [67.,76.,69.,55.][k]
		var end := _p(1.27*x,-70.-length,-8.-k*2.)
		skin.tube([_p(x,-67,4),_p(x*1.1,-78.-.32*length,6),_p(x*1.18,-71.-.78*length,-2),end,end-_p(0,5,4)],
			[.010,.009,.0076,.006,.002],SKIN,10)
		var nail := end+_p(0,7,10.+1.8*k)
		nails.ellipsoid(nail,_p(4.7,6.6,2.4),VELVET,10,6,Vector3(.50+.062*k,0,0))
		if k==1:
			charm.tube([_p(x*1.1,-83.,6),_p(x*1.1,-88.,6)],.0102,[SUN,AUREATE],12)
			charm.ellipsoid(_p(x*1.1,-85.,16.),_p(3.,4.,1.5),RIM,4,4)
	skin.tube([_p(-23*s,-24,0),_p(-40*s,-50,0),_p(-49*s,-63,-12),_p(-51*s,-78,-27),_p(-49*s,-82,-29)],
		[.014,.012,.011,.008,.004],SKIN)
	skin.finish()
	nails.finish()
	charm.finish()


func _leg(thigh: Node3D, shin: Node3D, foot: Node3D, s: float) -> void:
	thigh.rotation.z = .041*s
	foot.rotation.y = .172*s
	foot.rotation.z = -.041*s
	var skin := Geo.new(thigh,"skin")
	_spin(skin,[[-470,52,57,2],[-449,55,60,3],[-390,58,62],[-315,68,73],[-245,79,86],[-166,86,93],[-90,91,100],[-32,90,103]],[SKIN,SKIN,SKIN,SKIN,SKIN,SKIN,DUSK,DUSK])
	skin.finish()
	var cloth := Geo.new(thigh)
	var metal := Geo.new(thigh,"metal")
	# 短褲鋸齒蕾絲、右腿折金箍
	var rows := []
	for i in 5:
		var row := []
		for k in 49:
			var a := TAU*k/48.
			var zig := cos(8.*a)
			var y: float = [-169.+13.*zig,-150.+9.*zig,-119.,-59.,-16.][i]
			var width: float = [89.,90.,92.,96.,91.][i]
			row.append(_p(sin(a)*width,y,cos(a)*(width+11.)))
		rows.append(row)
	cloth.grid(rows,[INK,Color("4d3555"),Color("422f51"),VELVET,VELVET])
	for i in 8:
		var a := TAU*i/8.
		cloth.ellipsoid(_p(90.*sin(a),-137,101.*cos(a)),_p(11,14,11),INK,12,6)
	if s<0:
		rows.clear()
		for i in 4:
			var row := []
			for k in 49:
				var a := TAU*k/48.
				var y: float = -286.+17.*i-14.*cos(8.*a)
				row.append(_p(sin(a)*(79.+2.*i),y,cos(a)*(86.+2.*i)))
			rows.append(row)
		metal.grid(rows,[BRONZE,AUREATE,SUN,RIM])
		metal.tube(rows[0],.002,BRONZE)
		metal.tube(rows[-1],.0025,RIM)
		for k in range(0,48,6):
			var center: Vector3 = rows[2][k]
			metal.ellipsoid(center,_p(5,9,5),BRONZE,4,4)
			metal.ellipsoid(center+_p(0,3,0),_p(5.6,6,5.6),RIM,4,4)
	cloth.finish()
	metal.finish()
	skin = Geo.new(shin,"skin")
	_spin(skin,[[-470,26,27],[-397,30,33,-4],[-321,35,43,-8],[-233,50,58,-15],[-151,61,66,-19],[-98,61,60,-19],[-32,51,53,-6],[10,54,59,2]],[DUSK,SKIN,SKIN,SKIN,SKIN,SKIN,SKIN,SKIN])
	skin.finish()
	cloth = Geo.new(shin)
	metal = Geo.new(shin,"metal")
	var lines := []
	for k in 2:
		var edge := []
		for i in 37:
			var t := i/36.
			var a := s*lerpf(-.95,3.79,t)
			var y := -409.+259.*t+65.*k
			var r := clampf(31.+(y+396.)*.146,31.,63.)
			edge.append(_p(r*sin(a),y,(r+10.)*cos(a)-4.-17.*t))
		lines.append(edge)
	cloth.grid(lines,VELVET)
	metal.tube(lines[1],.004,SUN)
	_spin(metal,[[-453,30,31],[-448,37,36],[-434,38,37],[-427,35,34]],[BRONZE,SUN,RIM,BRONZE])
	metal.finish()
	cloth.finish()
	skin = Geo.new(foot,"skin")
	skin.ellipsoid(_p(0,-51,25),_p(39,43,64),SKIN,24,12,Vector3(.43,0,0))
	skin.ellipsoid(_p(0,-70,79),_p(47,27,54),SKIN)
	skin.ellipsoid(_p(0,-19,2),_p(31,34,37),SKIN)
	for i in 5:
		var center := _p((i-2.)*17*s,-81,131.-3.*i)
		skin.ellipsoid(center,_p(11.-.5*i,12,22),SKIN)
		skin.ellipsoid(center+_p(0,11,11),_p(6,2,6),VELVET)
	skin.finish()
	metal = Geo.new(foot,"metal")
	_spin(metal,[[-117,44,91,59],[-112,49,97,59],[-93,48,98,59],[-91,47,94,59]],[BRONZE,SUN,BRONZE,INK])
	for k in [-1.,1.]:
		metal.tube([_p(28*k,8,16),_p(21*k,-2,28),_p(0,-22,43),_p(-23*k,-52,67)],[.007,.006,.005,.001],SUN)
		metal.tube([_p(42*k,-88,73),_p(28*k,-48,49),_p(-25*k,-21,37),_p(-31*k,12,22)],.0065,SUN)
		metal.tube([_p(46*k,-90,110),_p(34*k,-55,102),_p(0,-46,111),_p(-22*k,-58,121)],.007,SUN)
	metal.finish()
