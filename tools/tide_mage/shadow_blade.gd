extends Node3D
## 影職的琥珀短刃。掌心是原點，+Y 指向刃尖，+Z 為銀刃，−Z 為鎏金刀背。
const Geo := preload("res://tools/tide_mage/mesh.gd")
const TIP := Vector3(0,.770,.083)
const INK := Color("281a33")
const NIGHT := Color("292340")
const IRIS := Color("544378")
const BRASS := Color("ba693b")
const GOLD := Color("f4be6b")
const PALE := Color("fff2b7")
const SILVER := Color("bad6f8")
const EDGE := Color("f3faff")
const AMBER := Color("ed812b")
var _ember := ShaderMaterial.new()


func build() -> void:
	var steel := Geo.new(self,"metal")
	var gold := Geo.new(self,"metal")
	var leather := Geo.new(self,"leather")
	var glow := Geo.new(self,"glow")
	_grip(leather,gold)
	_edge(steel,glow)
	_guard(gold,glow)
	leather.finish_with_outline(.42,INK)
	steel.finish_with_outline(.40,Color("262039"))
	gold.finish_with_outline(.48,Color("693429"))
	_ember.shader = Shader.new()
	_ember.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float energy = .0;
uniform float sweep = .0;
varying float height;
void vertex() {
	height = VERTEX.y;
}
void fragment() {
	float gleam = 1. - smoothstep(.0,.089,abs(height-sweep));
	ALBEDO = pow(COLOR.rgb,vec3(2.2))*(.93+.39*energy) + vec3(.66,.43,.11)*gleam*energy;
}
"""
	glow.finish().material_override = _ember
	for part: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		part.layers = 2


func tip() -> Vector3:
	return to_global(TIP)


func pose(t: float, cast: float, roll: float) -> void:
	var pulse := smoothstep(.04,.39,cast)*(1.-smoothstep(.63,.95,cast))
	var rest := .19+.10*sin(3.2*t)
	_ember.set_shader_parameter("energy",lerpf(rest,1.,pulse)*(1.-sin(PI*roll)))
	_ember.set_shader_parameter("sweep",lerpf(.06,.74,smoothstep(.13,.71,cast)))


static func _grip(leather: Geo, gold: Geo) -> void:
	# 螺旋皮革用同一截面的頂點著色，保留測過握拳的半徑。
	var rows := []
	var paint := []
	for k in 41:
		var row := []
		var colors := []
		for i in 17:
			var a := TAU*i/16.
			row.append(Vector3(.020*sin(a),-.11+k*.0055,.020*cos(a)))
			var seam := .5+.5*cos(a-k*TAU/5.)
			colors.append(Color("382236").lerp(Color("965041"),seam*seam))
		rows.append(row)
		paint.append(colors)
	leather.grid(rows,paint)
	for y: float in [-.099,.099]:
		gold.loft([Vector4(y-.013,.020,.020,0),Vector4(y-.008,.027,.027,0),
			Vector4(y+.008,.027,.027,0),Vector4(y+.013,.020,.020,0)],
			[BRASS,PALE,GOLD,BRASS],12)
	gold.loft([Vector4(-.178,0,0,0),Vector4(-.141,.034,.042,0),
		Vector4(-.134,.036,.046,0),Vector4(-.117,.027,.035,0),
		Vector4(-.103,.023,.023,0)],[GOLD,BRASS,PALE,NIGHT,BRASS],8)


# y 高度、z 中線、半寬、脊厚。刃腹略鼓，尖端銀面跨過中脊，與金背收成一點。
static func _edge(steel: Geo, glow: Geo) -> void:
	var sections := [Vector4(.136,0,.046,.020),Vector4(.222,0,.063,.022),
		Vector4(.270,.001,.052,.019),Vector4(.427,.009,.060,.019),
		Vector4(.551,.021,.061,.017),Vector4(.643,.038,.048,.014),
		Vector4(.706,.055,.031,.009),Vector4(TIP.y,TIP.z,0,0)]
	var colors := [GOLD,BRASS,NIGHT,IRIS,AMBER,IRIS,Color("65719d"),SILVER,EDGE]
	for face: float in [-1.,1.]:
		var last := []
		for s: Vector4 in sections:
			var row := []
			var belly := smoothstep(.53,.77,s.x)
			for p: Vector2 in [Vector2(-1.,0.),Vector2(-.80,.54),Vector2(-.73,.67),
					Vector2(-.62,.71),Vector2(-.33,.96),Vector2(-.24,.99),
					Vector2(-.07,1.),Vector2(.31-.51*belly,.76),
					Vector2(.82-.42*belly,.20),Vector2(1.,0.)]:
				row.append(Vector3(face*s.w*p.y,s.x,s.y+s.z*p.x))
			if not last.is_empty():
				for i in colors.size():
					var part := glow if i==4 else steel
					var tint: Color = colors[i]
					if face>0.:
						part.quad(last[i],row[i],row[i+1],last[i+1],tint)
					else:
						part.quad(last[i+1],row[i+1],row[i],last[i],tint)
			last = row


# 護手沿兩側向上勾，末段留下透光的缺口，左右兩面都能看見菱形琥珀。
static func _guard(gold: Geo, glow: Geo) -> void:
	var sections := [Vector4(0,.191,0,.095), Vector4(.048,.177,.051,.111),
		Vector4(.085,.163,.091,.130), Vector4(.115,.174,.132,.151),
		Vector4(.133,.197,.153,.193),Vector4(.144,.238,.144,.238)]
	for face: float in [-1.,1.]:
		for side: float in [-1.,1.]:
			var last := []
			for s: Vector4 in sections:
				var a := Vector3(0,s.y,s.x*side)
				var b := Vector3(0,s.w,s.z*side)
				var depth := Vector3.RIGHT*face*minf(.032,.48*a.distance_to(b))
				var row := [a,a.lerp(b,.19)+depth*.86,a.lerp(b,.30)+depth,
					a.lerp(b,.71)+depth*.88,a.lerp(b,.83)+depth*.75,b]
				if not last.is_empty():
					for i in 5:
						var tint: Color = [GOLD,PALE,IRIS if s.x<.133 else GOLD,GOLD,BRASS][i]
						if face*side>0.:
							gold.quad(last[i],row[i],row[i+1],last[i+1],tint)
						else:
							gold.quad(last[i+1],row[i+1],row[i],last[i],tint)
				last = row
		_gem(gold,face,.025,.166,.059,.080,.029,PALE,BRASS)
		_gem(gold,face,.042,.166,.040,.057,.016,NIGHT,INK)
		_gem(glow,face,.050,.166,.027,.044,.021,Color("ffcb64"),AMBER)
		_gem(glow,face,.035,-.135,.018,.023,.013,GOLD,AMBER)


static func _gem(g: Geo, face: float, x: float, y: float, w: float, h: float, depth: float,
		light: Color, dark: Color) -> void:
	var center := Vector3(x*face,y,0)
	var tip_point := center+Vector3.RIGHT*depth*face
	var inset := Vector3.LEFT*face*minf(x,.025)
	for z: float in [-1.,1.]:
		for v: float in [-1.,1.]:
			var a := center+Vector3.UP*v*h
			var b := center+Vector3.BACK*z*w
			var col := light if v>0 else dark
			if z*face<0.: col = col.lerp(BRASS,.24)
			if z*v*face<0.:
				g.tri(b,a,tip_point,col)
				g.quad(a,b,b+inset,a+inset,dark)
			else:
				g.tri(a,b,tip_point,col)
				g.quad(b,a,a+inset,b+inset,dark)
