extends Node3D
## B 版琥珀杖。原點留給右手握點，+Y 往杖首，+Z 朝向正面的副石。

const Geo := preload("res://tools/tide_mage/mesh.gd")
const GOLD := Color("ffbe54")
const LIGHT := Color("ffe99b")
const BRONZE := Color("ad542b")
const OAK := Color("763d33")
const BARK := Color("42202a")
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
	wood.loft([Vector4(-.666,.021,.021,0), Vector4(-.58,.018,.018,0),
		Vector4(-.11,.020,.020,0), Vector4(.11,.020,.020,0),
		Vector4(.365,.023,.023,0), Vector4(.472,.031,.031,0), Vector4(.53,.027,.027,0)],
		[BARK,OAK,OAK,BARK,OAK,OAK,BARK], 12)
	# 杖尾的黃銅護套和頸部雙環。握柄保留深木色。
	metal.loft([Vector4(-.72,0,0,0), Vector4(-.686,.024,.024,0),
		Vector4(-.657,.028,.028,0), Vector4(-.614,.018,.018,0)],
		[LIGHT,GOLD,BRONZE,GOLD], 8)
	for band: Vector2 in [Vector2(-.645,.031), Vector2(-.595,.022),
			Vector2(-.116,.023), Vector2(.114,.024), Vector2(.37,.031), Vector2(.44,.042)]:
		var r := band.y
		var h := band.x
		metal.loft([Vector4(h-r*.46,r*.68,r*.68,0), Vector4(h-r*.30,r,r,0),
			Vector4(h+r*.21,r,r,0), Vector4(h+r*.42,r*.66,r*.66,0)],
			[BRONZE,GOLD,LIGHT,BRONZE], 12)


static func _fork(g: Geo) -> void:
	# 左右兩叉各有一道凸起的刃脊。外側在轉角處向外突出，內側與晶石間留空。
	var sections := [
		Vector4(.000,.570, .000,.484), Vector4(.067,.584, .076,.511),
		Vector4(.112,.641, .151,.611), Vector4(.124,.697, .188,.678),
		Vector4(.117,.727, .149,.722), Vector4(.093,.799, .093,.799)]
	for side: float in [-1, 1]:
		for face: float in [-1, 1]:
			var previous := []
			for i in sections.size():
				var s: Vector4 = sections[i]
				var inner := Vector3(s.x * side, s.y, 0)
				var outer := Vector3(s.z * side, s.w, 0)
				var depth := Vector3(0,0,face * minf(.028, inner.distance_to(outer) * .46))
				var row := [inner, inner.lerp(outer,.38) + depth, outer]
				if side * face < 0:
					row.reverse()
				if i > 0:
					var bright := LIGHT if i == 3 or i == 5 else GOLD
					var dark := GOLD if i == 4 else BRONZE
					for j in 2:
						var inside := (j == 0) == (side * face > 0)
						g.quad(previous[j], previous[j+1], row[j+1], row[j], bright if inside else dark)
				previous = row
	# 金托兩面各嵌一顆棗紅色琥珀，從背後也能辨認杖首。
	for face: float in [-1,1]:
		var base := Vector3(0,.532,0)
		_inlay(g, base, Vector3(.054,.074,.046*face), LIGHT, GOLD)
		_inlay(g, base + Vector3(0,0,.018*face), Vector3(.030,.044,.039*face),
			Color("ff8c28"),Color("ab311b"))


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
		var a := Vector3(sin(angle),0,cos(angle)) * .078
		var b := Vector3(sin(angle + PI/4),0,cos(angle + PI/4)) * .078
		var c := Vector3(sin(angle + PI/8)*.043,.066,cos(angle + PI/8)*.043)
		var d := Vector3(sin(angle - PI/8)*.043,.066,cos(angle - PI/8)*.043)
		stone.tri(a,b,c, Color("ffac1d") if i % 2 else Color("ffce4a"))
		stone.tri(a,c,d, Color("f4790c") if i % 2 else Color("ff9616"))
		stone.tri(d,c,Vector3(0,.14,0), Color("ffbc33") if i % 2 else LIGHT)
		stone.tri(b,a,Vector3(0,-.127,0), Color("ec5709") if i % 2 else Color("c63810"))
		var u := a * .72 + Vector3.UP * (.094 if i % 2 == 0 else .118)
		var v := b * .72 + Vector3.UP * (.118 if i % 2 == 0 else .094)
		crown.tri(u,v,Vector3(0,.185,0), LIGHT if i % 2 else GOLD)
		crown.tri(v,u,Vector3(0,.113,0), BRONZE)
	crown.finish()
	# 晶心依晶面位置明滅，不額外照亮場景，也不改共用材質。
	_amber.shader = Shader.new()
	_amber.shader.code = """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float pulse = .38;
varying vec3 from_center;
void vertex() {
	from_center = mat3(MODELVIEW_MATRIX) * VERTEX;
}
void fragment() {
	vec3 tint = pow(COLOR.rgb, vec3(2.2));
	float core = smoothstep(.72 - .24*pulse, .99, dot(normalize(from_center), VIEW));
	float flash = pow(max(0., dot(NORMAL, VIEW)), 18.);
	ALBEDO = tint * .93 + vec3(1., .65, .16) * (core * pulse + .37*flash);
}
"""
	stone.finish().material_override = _amber
