extends RefCounted
## 髮束的放樣工具，和軍帽、紅羽、星砂羽梳、耳墜這些頭飾。髮型由 anime_mage 的 anime_hair.gd、anime_styles.gd 負責。
const Geo := preload("res://tools/tide_mage/mesh.gd")
const GOLD := Color("feb961")
const LIGHT := Color("fff2ae")
const DARK := Color("783e32")
const NAVY := Color("182240")
const BLUE := Color("314879")
const RED := Color("b4203a")
const TIDE := Color("28f2ed")
const INK := Color("142445")
const MILK := Color("f7f3e5")
const MIST := Color("e1e5f1")
const BLUEGRAY := Color("9baac8")
const FROST := Color("abd6dd")
const SHADOW := Color("72829d")
const LAGOON := Color("2b889e")
const AMBER := Color("d19849")
var pendants := []
var plume: Node3D
var comb: Node3D
var trail: Node3D


func _node(parent: Node3D,p: Vector3,title: String) -> Node3D:
	var joint := Node3D.new()
	joint.name = title
	parent.add_child(joint)
	joint.position = p
	return joint


func _curve(points: Array, u: float) -> Vector3:
	var a := float(points.size()-1)*clampf(u,0,1)
	var i := mini(floori(a),points.size()-2)
	return (points[i] as Vector3).cubic_interpolate(points[i+1],points[maxi(0,i-1)],points[mini(i+2,points.size()-1)],a-i)


# 帶狀髮束的前面寬緩，背面收成銳邊。依前一截面的法線定出下一截的扭轉。
# 髮絲高光直接沿著束面畫，避開窄圓管在遠景閃爍的問題。
func _lock(g: RefCounted, path: Array, widths: Array, normal: Vector3, base := Color("e6f4ff"), end := Color("9ec5ef"), thickness := 0.50, rays := true) -> void:
	var rings := []
	var paint := []
	var fg := Vector3.ZERO
	var steps := 6*(path.size()-1)
	var count := 16
	var phase: float = path[1].x*21. + path[1].z*13.
	for k in steps+1:
		var t := float(k)/steps
		var pos := _curve(path,t)
		var dir := (_curve(path,t+.003)-_curve(path,t-.003)).normalized()
		var norm := normal.slide(dir).normalized()
		if k>0:
			var prior := fg.slide(dir).normalized()
			norm = (prior*.88 + norm*.12).normalized()
		if norm.is_zero_approx(): norm=Vector3.UP.slide(dir).normalized()
		fg=norm
		var left := dir.cross(norm).normalized()
		var s := t*(widths.size()-1)
		var index := mini(floori(s),widths.size()-2)
		var radius: float = cubic_interpolate(widths[index],widths[index+1],
			widths[maxi(index-1,0)],widths[mini(index+2,widths.size()-1)],s-index)
		radius=maxf(radius,.0001)
		var border := []
		var shades := []
		var tone := base.lerp(end,smoothstep(.28,.99,t))
		var ink := tone.lerp(Color("4c537b"),.56)
		var glint := .37+.055*sin(phase)
		for i in count+1:
			var a := TAU*i/count
			var u := sin(a)
			var y := cos(a)
			var ridge := y*(.26+.74*absf(y))*(.90+.16*u)
			var tint := ink.lerp(tone,.10+.90*smoothstep(-.22,.79,y))
			if y>.08 and rays:
				# 髮流的內側偏冷，轉折附近分成兩三段反光。
				var shade := smoothstep(-.82,-.38,u)*(1.-smoothstep(-.37,.30,u))
				var band := 1.-smoothstep(.015,.057,absf(t-glint-.041*u+.018*cos(a*5.+phase)))
				var flare := .62+.37*cos(a*7.+phase)
				var strand := smoothstep(.14,.42,t)*(1.-smoothstep(.64,.84,t))
				tint=tint.lerp(ink,.26*shade*strand)
				tint=tint.lerp(Color("fffae1"),flare*band*y)
				tint=tint.lerp(Color("fffbe8"),.36*strand*(1.-smoothstep(.0,.28,absf(u-.38))))
			border.append(pos+radius*(u*left+ridge*thickness*norm))
			shades.append(tint)
		rings.append(border)
		paint.append(shades)
	g.grid(rings,paint)


func _mist_comb(parent: Node3D) -> void:
	# 星砂羽梳的嵌片從一個銷釘向耳後散開。外緣的金絲與中心藍晶有各自的材質。
	comb = _node(parent,Vector3(.256,.359,.188),"Sextant")
	comb.rotation.y = .68
	var gilt := Geo.new(comb,"metal")
	var shell := Geo.new(comb,"cloth")
	var gem := Geo.new(comb,"jewel")
	for i in 5:
		var a := 1.12-.50*i
		var run := Vector3(cos(a),sin(a),.126-.043*i)
		var width := Vector3(-sin(a),cos(a),.02)
		var reach:float=[.136,.204,.174,.139,.097][i]
		var flare:float=[.031,.044,.031,.033,.024][i]
		var peak := []
		var edge := []
		var rows := []
		var tint := []
		for k in 13:
			var t := k/12.
			var u := sin(PI*t)
			var w := u*flare
			var at := run*(t*reach)+width*(.036*t*t)+Vector3.BACK*(.033*u+.001*t*t-.007)
			var p := at+Vector3.BACK*w*.45
			rows.append([at-width*w,at-width*.72*w,p,at+width*.67*w,at+width*w])
			var c := LAGOON.lerp(Color("a2ebeb"),t)
			var light := Color("77d2de").lerp(MILK,t)
			if i%2==0:
				c=BLUEGRAY.lerp(MIST,t)
				light=MIST.lerp(MILK,t)
			tint.append([AMBER,c,light,c,MILK])
			peak.append(p)
			edge.append(at+width*w)
		shell.grid(rows,tint)
		gilt.tube(edge,.0025,GOLD,5)
		if i%2:
			gilt.tube(peak,.0029,LIGHT,5)
	for i in 3:
		var at := Vector3(-.011-.048*i,-.028-.009*i,.026-.006*i)
		gilt.tube([at,at+Vector3(-.042,.041,-.006)],[.004,.003],GOLD)
		gilt.ellipsoid(at,Vector3.ONE*.007,LIGHT,8,6)
	var center := Vector3(0,0,.014)
	gilt.ellipsoid(center,Vector3(.047,.05,.018),AMBER,16,8)
	var outer := []
	for k in 33:
		var a := k*TAU/32.
		outer.append(center+Vector3(.062*sin(a),.060*cos(a),.003))
	gilt.tube(outer,.003,GOLD,6)
	_star(gilt,center+Vector3.BACK*.011,.073)
	for i in 8:
		var a := PI*i/4.
		var b := PI*(i+1)/4.
		var p := Vector3(0.,0.,.056)
		gem.tri(p+Vector3.BACK*.021,p+Vector3(.024*sin(a),.032*cos(a),0.),
			p+Vector3(.024*sin(b),.032*cos(b),0.),[TIDE,LAGOON,Color("b4fff5"),LAGOON][i%4])
	gilt.finish()
	shell.finish()
	gem.finish()
	trail = _node(comb, Vector3(.098,-.017,.005),"Silk")
	var ribbon := Geo.new(trail,"cloth")
	var braid := Geo.new(trail,"metal")
	for i in 2:
		var edge := []
		var rows := []
		var tint := []
		for k in 19:
			var t := k/18.
			# 休息時絲帶落在肩膀外側，跑動後整段向後揚起。
			var bend := .074*sin(t*5.8)+.031*sin(t*(8.7+1.2*i))
			var p := Vector3(bend+(.567+.070*i)*t,-(.726-.111*i)*t+.018*sin(7.6*t),
				(-.213-.086*i)*t*t+.049*sin(6.*t))
			var axis := Vector3(.39,.71-.78*sin(t*3.),.62-.4*sin(t*3.))*(.017+.020*sin(t*PI))
			if k==18: axis=axis*.06
			edge.append(p-axis)
			rows.append([p-axis,p,p+axis])
			var color := LAGOON.lerp(FROST,t) if i==0 else MIST.lerp(MILK,t)
			tint.append([color,color.lightened(.23),color])
		ribbon.grid(rows,tint)
		braid.tube(edge,.0026,GOLD,5)
		_star(braid,edge[-1],.025)
	ribbon.finish()
	braid.finish()


# 帽身向左傾，另一側拉高。帽牆、帽簷、編繩和星章各自建模。
func _cap_point(a:float,h:float,r:float,d:float,offset:=0.) -> Vector3:
	var x:=offset+r*.94*sin(a)
	return Vector3(x,h+.145*x-.018*cos(2.*a),d*.97*cos(a)-.012)


func _cap(parent: Node3D) -> void:
	var cloth:=Geo.new(parent,"cloth")
	var wire:=Geo.new(parent,"metal")
	var leather:=Geo.new(parent,"cloth")
	var rows:=[]
	var shades:=[]
	for p:Array in [
		[.405,.258,.242,.0,INK],[.413,.332,.351,.0,NAVY],[.429,.336,.350,.0,BLUE],
		[.487,.334,.344,.0,NAVY],[.502,.329,.34,.0,INK],[.509,.354,.35,-.02,NAVY],
		[.52,.371,.354,-.033,BLUE],[.553,.383,.348,-.049,Color("354b80")],
		[.596,.364,.331,-.059,Color("273965")],[.641,.28,.273,-.052,Color("253259")],
		[.665,.166,.176,-.047,Color("243358")],[.674,0.,0.,-.032,BLUE]]:
		var row:=[]
		for k in 65:
			var a:=TAU*k/64.
			var point:=_cap_point(a,p[0],p[1],p[2],p[3])
			var fold:=smoothstep(.49,.554,p[0])*smoothstep(.0,.264,p[1])
			point.y+=.018*cos(2.*a)*(1.-smoothstep(.0,.264,p[1]))
			point.y+=fold*(.019*sin(3.*a)+.009*sin(6.*a)-.035*(1.-cos(a))-.045*sin(a))
			point.x+=fold*.019*sin(4.*a)
			row.append(point)
		rows.append(row)
		shades.append(p[4])
	cloth.grid(rows,shades)
	var top:=[]
	var base:=[]
	for k in 65:
		var a:=TAU*k/64.
		base.append(_cap_point(a,.421,.336,.353))
		top.append(_cap_point(a,.499,.339,.347))
	wire.tube(top,.006,GOLD,6)
	wire.tube(base,.0049,GOLD,6)
	var bill:=[]
	for q:Array in [[0.,0.],[.82,0.],[1.,0.],[1.,.013],[.85,.014],[0.,.012]]:
		var ring:=[]
		for k in 41:
			var t:=k/40.
			var a:float=lerpf(-1.33,1.09,t)
			var reach:float=q[0]*(.025+.111*sin(t*PI))
			var at:=_cap_point(a,.422,.307,.326)
			at+=Vector3(.32*reach*sin(a),-.18*reach+.013*sin(PI*t)-q[1],reach*cos(a))
			ring.append(at)
		bill.append(ring)
	leather.grid(bill,[INK,NAVY,BLUE,INK,INK,NAVY])
	wire.tube(bill[1],.0048,GOLD,6)
	for strand in 2:
		var cord:=[]
		for k in 73:
			var t:=k/72.
			var a:=lerpf(-1.39,1.23,t)
			var h:=.486-(.046-.021*strand)*sin(PI*t)+.002*cos(t*TAU*15.)
			var at:=_cap_point(a,h,.343,.359)
			cord.append(at)
			if k==0 or k==72:
				wire.ellipsoid(at,Vector3(.022,.022,.022),GOLD,10,6)
		wire.tube(cord,.007,GOLD if strand==0 else LIGHT,6)
	cloth.finish()
	wire.finish()
	leather.finish()
	_badge(parent)
	_feather(parent)


func _star(g: RefCounted, c: Vector3, scale: float) -> void:
	for i in 8:
		var a:=PI*i/4
		var b:=a+PI/4
		var v:=c+Vector3(sin(a),1.22*cos(a),0)*scale*(1. if i%2==0 else .36)
		var q:=c+Vector3(sin(b),1.22*cos(b),0)*scale*(.36 if i%2==0 else 1.)
		g.tri(c+Vector3(0,0,scale*.46),v,q,LIGHT if i%2 else GOLD)


func _badge(parent:Node3D) -> void:
	var mount:=_node(parent,Vector3(.166,.54,.294),"Polaris")
	mount.rotation=Vector3(-.12,.51,.102)
	var wire:=Geo.new(mount,"metal")
	var plate:=Geo.new(mount,"cloth")
	var jewel:=Geo.new(mount,"jewel")
	plate.ellipsoid(Vector3.ZERO,Vector3(.09,.102,.03),Color("122344"),24,9)
	for j in 2:
		var loop:=[]
		for i in 33:
			var a:=PI*i/16
			loop.append(Vector3(sin(a)*(.085-.019*j),cos(a)*(.09-.019*j),.018+.011*j))
		wire.tube(loop,.0069 if j==0 else .003,GOLD,6)
	for s:float in [-1.,1.]:
		for i in 3:
			var a:=Vector3(s*.054,-.048+.021*i,.016)
			var b:=a+Vector3(s*(.065+i*.022),.023+i*.009,-.022)
			wire.quad(a,b+Vector3(0,.019,0),b,a-Vector3(0,.015,0),LIGHT if i==2 else GOLD)
	_star(wire,Vector3(0,0,.036),.083)
	jewel.ellipsoid(Vector3(0,0,.074),Vector3(.018,.027,.014),TIDE,8,6)
	wire.finish()
	plate.finish()
	jewel.finish()


func _feather(parent:Node3D) -> void:
	plume=_node(parent,Vector3(.273,.538,.173),"Scarlet")
	var silk:=Geo.new(plume,"cloth")
	var wire:=Geo.new(plume,"metal")
	for i in 3:
		var quill:=[]
		var rows:=[]
		var shades:=[]
		for k in 29:
			var t:=k/28.
			var at:=Vector3((.184+.052*i)*t+.012*sin(PI*t),
				(.299-.117*i)*t+.035*sin(t*PI),-.31*t*t)
			var w:float=(.061-.009*i)*pow(maxf(.0001,sin(t*PI)),.73)
			var cross_dir:=Vector3(-.81+.269*i,.49+.16*i,.05)
			var ring:=[]
			var slit:=.52 if k%4==0 else 1.
			quill.append(at+Vector3(0,0,.003))
			for j in 9:
				var x:=j*.25-1.
				var offset:=cross_dir*w*x+Vector3(.033,.061-.021*i,-.045)*absf(x)*sin(PI*t)
				offset.z-=.017*x*x
				ring.append(at+offset*lerpf(1.,slit,pow(absf(x),4)))
			rows.append(ring)
			var c:=RED.lerp(Color("ff4d43"),.76*t+.12*sin(k*2.))
			shades.append([RED,c,c,c,RED,Color("9d193a"),RED,c,c])
		silk.grid(rows,shades)
		wire.tube(quill,.0032,GOLD,5)
	silk.finish()
	wire.finish()


func _earrings(head:Node3D) -> void:
	for s:float in [-1.,1.]:
		var jewel:=_node(head,Vector3(.242*s,.162,.096),"Jewel")
		pendants.append(jewel)
		var metal:=Geo.new(jewel,"metal")
		var drop:=Geo.new(jewel,"jewel")
		metal.tube([Vector3(-.046*s,.012,-.085),Vector3.ZERO],.006,GOLD)
		_star(metal,Vector3.ZERO,.026)
		metal.tube([Vector3.ZERO,Vector3(0,-.06,.002)],.004,LIGHT)
		drop.loft([Vector4(-.136,.001,.001,0),Vector4(-.094,.017,.017,0),Vector4(-.072,.016,.016,0),Vector4(-.06,.002,.002,0)],
			[TIDE,Color("1889c1"),TIDE,LIGHT],6)
		metal.finish()
		drop.finish()
