extends RefCounted
## 森林試穿的影武者道具。掌心與飛行共用網格，+Z 朝鼠鼻或鏢尖，手裡劍繞 Y 軸轉。
const Geo := preload("res://tools/tide_mage/mesh.gd")
const Item := FieldKit.Item
const INK := Color("292139")
const BRASS := Color("a75b35")
const GOLD := Color("f4ba59")
const PALE := Color("ffe59b")
const STEEL := Color("617197")
const SILVER := Color("bad6f8")
const EDGE := Color("f3faff")
const DART_TINT := [Color("b9ff7e"), Color("63c5ff"), Color("b992fc")]
const DART_BASE := [Color("268562"), Color("245994"), Color("673a9a")]

# 網格照 .90 倍的角色做。人物縮小後道具用同樣比例跟著縮，手指才貼得住外殼。
const SCALE := preload("res://tools/tide_mage/hero.gd").SIZE/.90
static var _meshes: Dictionary[int, ArrayMesh] = {}


static func make(item: int) -> Node3D:
	var root := Node3D.new()
	root.name = FieldKit.KEYS[item].capitalize()
	var part := MeshInstance3D.new()
	part.mesh = _mesh(item)
	part.layers = 2
	part.scale = Vector3.ONE*SCALE
	root.add_child(part)
	return root


static func clearance(item: int) -> float:
	return -_mesh(item).get_aabb().position.y*SCALE


# 只保留六件道具的資源，每件一個表面，沿用衣裝的琺瑯著色與細描邊。
static func _mesh(item: int) -> ArrayMesh:
	if not _meshes.has(item):
		var staging := Node3D.new()
		var g := Geo.new(staging, "jewel" if item == Item.SMOKE else "metal")
		match item:
			Item.MOUSE: _mouse(g)
			Item.SMOKE: _bottle(g)
			Item.STAR: _star(g)
			_: _dart(g, item - Item.POISON)
		var part := g.finish_with_outline(.45, INK)
		part.mesh.surface_set_material(0, part.material_override)
		_meshes[item] = part.mesh
		staging.free()
	return _meshes[item]


static func _mouse(g: Geo) -> void:
	# 兩片銅殼、腰帶和上弦鑰匙。兩個圈都鏤空，從斜上方仍看得見。
	g.ellipsoid(Vector3(0,-.034,-.043), Vector3(.089,.077,.116), GOLD, 12, 8)
	g.tube([Vector3(0,-.034,-.072),Vector3(0,-.034,-.066),Vector3(0,-.034,-.044),Vector3(0,-.034,-.039)],
			[.077,.085,.091,.084], [BRASS,PALE,BRASS,GOLD], 12)
	g.tube([Vector3(0,.031,-.057),Vector3(0,.063,-.057),Vector3(0,.10,-.057)],
			[.021,.012,.011], [INK,BRASS,GOLD], 8)
	g.ellipsoid(Vector3(0,-.035,.079), Vector3(.074,.065,.086), PALE, 12, 8)
	g.ellipsoid(Vector3(0,-.057,.162), Vector3(.018,.016,.015), INK, 8, 5)
	for side: float in [-1.,1.]:
		var ring := []
		for i in 13:
			var a := i * TAU / 12.
			ring.append(Vector3(side*(.031+.031*cos(a)),.109+.031*sin(a),-.057+.012*side))
		g.tube(ring,.009,GOLD,6)
		var ear := Vector3(side*.068,.022,.075)
		var turn := Vector3(-.28,side*.48,0)
		g.ellipsoid(ear,Vector3(.044,.048,.017),GOLD,10,6,turn)
		g.ellipsoid(ear+Vector3(side*.006,.004,.012),Vector3(.029,.034,.009),BRASS,8,6,turn)
		var eye := Vector3(.047*side,-.027,.140)
		g.ellipsoid(eye,Vector3(.014,.018,.014),INK,8,5)
		g.ellipsoid(eye+Vector3(.004*side,.007,.011),Vector3.ONE*.0055,EDGE,6,4)
		for z: float in [-.085,.068]:
			g.ellipsoid(Vector3(side*.052,-.105,z),Vector3(.025,.024,.032),BRASS,8,4)
	g.tube([Vector3(0,-.05,-.145),Vector3(0,-.064,-.18),Vector3(-.024,-.058,-.202),
			Vector3(-.057,-.029,-.19),Vector3(-.068,-.016,-.17)],
			[.012,.009,.008,.006,.003],BRASS,6)


static func _bottle(g: Geo) -> void:
	# 切面紫晶瓶，肩部收進銀頸，黃銅束口上方留一截軟木塞。
	g.loft([Vector4(-.147,0,0,0),Vector4(-.147,.064,.064,0),Vector4(-.126,.09,.09,0),
			Vector4(-.077,.109,.109,0),Vector4(-.018,.101,.101,0),Vector4(.027,.066,.066,0),
			Vector4(.047,.037,.037,0),Vector4(.10,.037,.037,0)],
			[STEEL,SILVER,Color("53307e"),Color("834ac1"),Color("b992fc"),Color("dfccff"),SILVER,STEEL],12)
	g.loft([Vector4(.077,.037,.037,0),Vector4(.083,.051,.051,0),Vector4(.103,.051,.051,0),
			Vector4(.115,.037,.037,0),Vector4(.115,.031,.031,0),Vector4(.144,.032,.032,0),
			Vector4(.149,0,0,0)],[BRASS,GOLD,PALE,GOLD,Color("723c38"),Color("ca8447"),PALE],10)
	for side: float in [-1.,1.]:
		var path := []
		for i in 18:
			var a := -.28 + i*.44
			var r := .051 - i*.0023
			var x := r*cos(a)
			var y := -.063+r*sin(a)
			var z := sqrt(.111*.111 - x*x - pow(y+.067,2)*.83)
			path.append(Vector3(x,y,side*z))
		g.tube(path,.0065,Color("efe7ff"),5)


static func _star(g: Geo) -> void:
	# 金色空心軸套。四片偏鋒的上、下兩側各有中央脊及銀色切刃。
	g.loft([Vector4(-.022,.021,.021,0),Vector4(-.019,.04,.04,0),Vector4(0,.058,.058,0),
			Vector4(.019,.04,.04,0),Vector4(.022,.021,.021,0),Vector4(-.022,.021,.021,0)],
			[PALE,GOLD,BRASS,GOLD,PALE,BRASS],12)
	for i in 4:
		var turn := Basis(Vector3.UP,i*PI*.5)
		var rim := [Vector3(-.045,0,.045),Vector3(.026,0,.167),Vector3(.034,0,.082),
				Vector3(.045,0,.045),Vector3(0,0,.026)]
		var colors := [EDGE,Color("6acfff"),STEEL,STEEL,SILVER]
		for k in rim.size():
			var a: Vector3 = turn*rim[k]
			var b: Vector3 = turn*rim[(k+1)%rim.size()]
			g.tri(a,b,turn*Vector3(.011,.015,.064),colors[k])
			g.tri(b,a,turn*Vector3(.011,-.015,.064),colors[k])


static func _dart(g: Geo, index: int) -> void:
	var tint: Color = DART_TINT[index]
	var dark: Color = DART_BASE[index]
	var shaft := []
	for z: float in [-.166,-.146,-.077,-.067,-.06,.042,.048,.056,.068,.092,.117,.17]:
		shaft.append(Vector3.BACK*z)
	g.tube(shaft,[0.,.012,.013,.018,.014,.012,.019,.018,.015,.028,.017,0.],
			[PALE,dark,tint,GOLD,STEEL,SILVER,PALE,GOLD,dark,tint,EDGE,SILVER],8)
	for i in 3:
		var turn := Basis(Vector3.BACK,i*TAU/3.)
		var feather := [Vector3(0,.008,-.15),Vector3(0,.048,-.164),
				Vector3(0,.044,-.125),Vector3(0,.01,-.067)]
		for k in 4:
			var a: Vector3 = turn*feather[k]
			var b: Vector3 = turn*feather[(k+1)%4]
			g.tri(a,b,turn*Vector3(.006,.024,-.118),tint if k in [1,2] else dark)
			g.tri(b,a,turn*Vector3(-.006,.024,-.118),tint if k in [1,2] else dark)
