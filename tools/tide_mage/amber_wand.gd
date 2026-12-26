extends Node3D
## B 版琥珀杖。原點留給右手握點，+Y 往杖首，+Z 朝向正面的副石。

const Geo := preload("res://tools/tide_mage/mesh.gd")
const GOLD := Color("ffbe54")
const LIGHT := Color("ffe99b")
const BRONZE := Color("ad542b")
const OAK := Color("763d33")
const BARK := Color("42202a")
const PLUM := Color("411d62")
const WINE := Color("89173b")
const EDGE := Color("723528")
const CENTER := Vector3(0, .735, 0)

var _crystal := Node3D.new()
var _amber := ShaderMaterial.new()


func build() -> void:
	_crystal.name = "Amber"
	_crystal.position = CENTER
	add_child(_crystal)
	var metal := Geo.new(self, "metal")
	var shaft := Geo.new(self, "cloth")
	_handle(shaft, metal)
	_fork(metal)
	shaft.finish_with_outline(.65, Color("381c2b"))
	metal.finish_with_outline(.59, Color("854021"))
	_cut_amber()
	for part in find_children("*", "MeshInstance3D", true, false):
		part.layers = 2


func tip() -> Vector3:
	return _crystal.global_position


func pose(t: float, cast: float, roll: float) -> void:
	var charge := smoothstep(.04, .51, cast) * (1.0 - smoothstep(.53, .86, cast))
	var drift := sin(t * 3.1) * (1.0 - sin(PI * roll))
	_crystal.position.y = CENTER.y + .005 * drift
	_crystal.rotation.y = .12 * drift + PI * smoothstep(.08, .72, cast)
	_amber.set_shader_parameter("pulse", .38 + .09 * drift + .53 * charge)


static func _handle(wood: Geo, metal: Geo) -> void:
	# 順著杖身拉長的木理，用頂點色表現。掌心前後保留原來的 .020 半徑。
	var rings := []
	var colors := []
	for p: Vector2 in [Vector2(-.666,.021), Vector2(-.58,.018),Vector2(-.36,.019),
			Vector2(-.11,.020),Vector2(.11,.020),Vector2(.255,.021),
			Vector2(.365,.023),Vector2(.472,.031),Vector2(.53,.027)]:
		var row := []
		var tint := []
		for i in 25:
			var a := TAU*i/24.
			var grain := a+.13*sin(p.x*8.+a*3.)
			row.append(Vector3(sin(a)*p.y,p.x,cos(a)*p.y))
			var tone := OAK.lerp(Color("aa5840"),.34+.32*cos(4.*grain))
			tint.append(tone.lerp(BARK,.28+.22*sin(9.*grain)+.28*cos(3.*grain)))
		rings.append(row)
		colors.append(tint)
	wood.grid(rings,colors)
	# 紫漆套筒與尖拱鎏金線，呼應紫袍的金邊。握手範圍不加浮飾。
	wood.loft([Vector4(.343,.022,.022,0),Vector4(.36,.027,.027,0),
			Vector4(.442,.035,.035,0),Vector4(.508,.044,.044,0)],
			[BARK,PLUM,Color("693b92"),PLUM],16)
	for i in 4:
		var line := []
		for k in range(-6,7):
			var a := i*PI/2.+k*PI/24.
			var u := pow(absf(k/6.),.6)
			var r := .028+.009*u
			line.append(Vector3(sin(a)*r,.364+.087*u,cos(a)*r))
		metal.tube(line,.0021,GOLD,6)
	# 杖尾的黃銅護套和頸部雙環。握柄保留深木色。
	metal.loft([Vector4(-.72,0,0,0), Vector4(-.686,.024,.024,0),
		Vector4(-.657,.028,.028,0), Vector4(-.614,.018,.018,0)],
		[LIGHT,GOLD,BRONZE,GOLD], 8)
	for band: Vector2 in [Vector2(-.645,.031), Vector2(-.595,.022),
			Vector2(-.116,.023), Vector2(.114,.024), Vector2(.352,.031), Vector2(.449,.042)]:
		var r := band.y
		var h := band.x
		metal.loft([Vector4(h-r*.46,r*.68,r*.68,0), Vector4(h-r*.30,r,r,0),
			Vector4(h+r*.21,r,r,0), Vector4(h+r*.42,r*.66,r*.66,0)],
			[EDGE,GOLD,LIGHT,BRONZE], 16)
	for h: float in [-.575,-.141,.139,.331]:
		metal.loft([Vector4(h-.006,.018,.018,0),Vector4(h-.003,.024,.024,0),
			Vector4(h+.003,.024,.024,0),Vector4(h+.006,.018,.018,0)],
			[EDGE,BRONZE,GOLD,EDGE],16)


static func _fork(g: Geo) -> void:
	# 內枝捧住琥珀，外枝沿鏤空處彎回，相接處以紫色琺瑯鑲入金邊。
	var outer := [
		Vector4(.000,.563,.000,.482),Vector4(.066,.553,.075,.506),
		Vector4(.115,.602,.140,.570),Vector4(.154,.661,.185,.640),
		Vector4(.150,.694,.199,.688),Vector4(.127,.756,.144,.764),
		Vector4(.102,.820,.102,.820)]
	var inner := [
		Vector4(.016,.569,.025,.524),Vector4(.064,.588,.079,.553),
		Vector4(.097,.627,.116,.608),Vector4(.108,.671,.124,.663),
		Vector4(.109,.698,.140,.701),Vector4(.107,.729,.107,.729)]
	for side: float in [-1, 1]:
		for face: float in [-1, 1]:
			_branch(g,outer,side,face,true)
			_branch(g,inner,side,face,false)
			var socket := Vector3(.155*side,.689,.015*face)
			_inlay(g,socket,Vector3(.031,.043,.019*face),LIGHT,BRONZE)
			_inlay(g,socket+Vector3.BACK*.010*face,Vector3(.017,.029,.015*face),Color("9655bc"),PLUM)
	# 金托正反兩面都能看見四芒星與棗紅色的菱形石。
	for face: float in [-1,1]:
		var base := Vector3(0,.531,.025*face)
		var star := [Vector2(0,.052),Vector2(.021,.023),Vector2(.078,0),Vector2(.021,-.018),
			Vector2(0,-.083),Vector2(-.021,-.018),Vector2(-.078,0),Vector2(-.021,.023)]
		var peak := base+Vector3.BACK*.036*face
		for i in 8:
			var a: Vector2 = star[i]
			var b: Vector2 = star[(i+1)%8]
			var u := base+Vector3(-a.x*face,a.y,(.006 if i%2 else -.014)*face)
			var v := base+Vector3(-b.x*face,b.y,(-.014 if i%2 else .006)*face)
			g.tri(u,v,peak,LIGHT if i%2 else GOLD)
			g.quad(v,u,Vector3(u.x,u.y,0),Vector3(v.x,v.y,0),BRONZE)
		_inlay(g,base+Vector3.BACK*.028*face,Vector3(.029,.041,.014*face),EDGE,BRONZE)
		_inlay(g,base+Vector3.BACK*.029*face,Vector3(.023,.034,.020*face),Color("ff4862"),WINE)


static func _branch(g: Geo, sections: Array, side: float, face: float, enamel: bool) -> void:
	var previous := []
	for i in sections.size():
		var s: Vector4 = sections[i]
		var a := Vector3(s.x*side,s.y,0)
		var b := Vector3(s.z*side,s.w,0)
		var depth := Vector3(0,0,face*minf(.029,a.distance_to(b)*.52))
		var row := [a,a.lerp(b,.23)+depth*.78,a.lerp(b,.41)+depth,
				a.lerp(b,.79)+depth*.66,a.lerp(b,.87)+depth*.48,b]
		if i>0:
			var paint := [GOLD,LIGHT,PLUM if enamel and i<5 else GOLD,GOLD,BRONZE]
			for k in 5:
				if side*face>0:
					g.quad(previous[k],previous[k+1],row[k+1],row[k],paint[k])
				else:
					g.quad(previous[k+1],previous[k],row[k],row[k+1],paint[k])
		previous = row


static func _inlay(g: Geo, center: Vector3, size: Vector3, upper: Color, lower: Color) -> void:
	for x: float in [-1,1]:
		for y: float in [-1,1]:
			var a := center + Vector3(x*size.x,0,0)
			var b := center + Vector3(0,y*size.y,0)
			var c := center + Vector3(0,0,size.z)
			var col := upper if y > 0 else lower
			if x*y*size.z > 0:
				g.tri(a,b,c,col)
			else:
				g.tri(b,a,c,col)


func _cut_amber() -> void:
	var stone := Geo.new(_crystal, "glow")
	var crown := Geo.new(_crystal, "metal")
	# 上下兩組交錯切面。金冠和晶體一同浮動，叉臂固定在木柄。
	for i in 8:
		var angle := i * PI / 4
		var a := Vector3(sin(angle),0,cos(angle)) * .081
		var b := Vector3(sin(angle + PI/4),0,cos(angle + PI/4)) * .081
		var c := Vector3(sin(angle + PI/8)*.052,.064,cos(angle + PI/8)*.052)
		var d := Vector3(sin(angle - PI/8)*.052,.064,cos(angle - PI/8)*.052)
		var e := Vector3(c.x,-.062,c.z)
		var f := Vector3(d.x,-.062,d.z)
		stone.tri(a,b,c, Color("ff991b") if i % 2 else Color("ffbc42"))
		stone.tri(a,c,d, Color("fc7b0d") if i % 2 else Color("ffe177"))
		stone.tri(d,c,Vector3(0,.14,0), Color("ee600a") if i % 2 else GOLD)
		stone.tri(b,a,e, Color("f55d08") if i % 2 else Color("d03a13"))
		stone.tri(a,f,e, Color("ff9d12") if i % 2 else Color("ed671b"))
		stone.tri(e,f,Vector3(0,-.127,0), Color("bc2f1b") if i % 2 else Color("e4490d"))
		var u := a*.73+Vector3.UP*(.078 if i%2==0 else .113)
		var v := b*.73+Vector3.UP*(.113 if i%2==0 else .078)
		var p := a*.46+Vector3.UP*.132
		var q := b*.46+Vector3.UP*.132
		crown.tri(u,v,p,LIGHT if i%2 else GOLD)
		crown.tri(v,q,p,BRONZE if i%2 else GOLD)
		crown.tri(v,u,Vector3(0,.113,0),BRONZE)
		crown.tri(p,q,Vector3(0,.185,0),LIGHT if i%2 else GOLD)
		crown.tube([u,p,Vector3(0,.182,0)],[.001,.003,.001],BRONZE,5)
	crown.finish()
	# 晶心依晶面位置明滅，不額外照亮場景，也不改共用材質。
	_amber.shader = Shader.new()
	_amber.shader.code = """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float pulse = .38;
varying vec3 from_center;
varying vec3 shaft;
void vertex() {
	from_center = MODELVIEW_NORMAL_MATRIX * VERTEX;
	shaft = MODELVIEW_NORMAL_MATRIX[1];
}
void fragment() {
	vec3 tint = pow(COLOR.rgb, vec3(2.2));
	vec3 ray = normalize(from_center);
	float core = smoothstep(.67-.2*pulse,1.,dot(ray, VIEW));
	float flash = smoothstep(.90,.99,dot(NORMAL,normalize(VIEW+vec3(-.42,.61,0.))));
	// 晶心的四芒星沿杖軸轉向。使用晶體內部的視線投影，轉到側面也保有深度。
	vec3 x = cross(VIEW,normalize(shaft));
	float visible = smoothstep(.01,.08,dot(x,x));
	x *= inversesqrt(max(dot(x,x),.0001));
	vec2 p = abs(vec2(dot(ray,x),dot(ray,cross(x,VIEW)))) * vec2(2.35,1.61);
	float star = 1.-smoothstep(.52+.36*pulse,.59+.36*pulse,p.x+p.y+6.*p.x*p.y);
	vec3 glow = vec3(.56,.38,.071)*core*pulse + vec3(.29,.32,.14)*flash;
	vec3 color = tint*.90 + glow;
	ALBEDO = mix(color,vec3(1.09,.89,.51),star*core*visible);
}
"""
	stone.finish().material_override = _amber
