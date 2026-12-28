extends RefCounted
## 左手的握持與鬆手共用一個連續變形的網格。手心朝 -X、指尖朝 -Y、拇指在 +Z 側。
const Geo := preload("res://tools/tide_mage/mesh.gd")
const Items := preload("res://tools/tide_mage/wizard_items.gd")
const Item := FieldKit.Item
const OPEN_PINCH := 4
const OPEN_PALM := 5
const INK := Color("1b192c")
const LEATHER := Color("5a3038")
const SHADE := Color("482533")
const WAX := Color("986042")
const PALM_UP := Basis(Vector3.BACK,Vector3.LEFT,Vector3.DOWN)
const PINCH := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
var _slot: Node3D
var _part: MeshInstance3D
var _weights := Vector3(FieldKit.NONE,0,0)


func build(slot: Node3D, metal: Color) -> void:
	_slot = slot
	var rest := _hand(FieldKit.NONE,metal)
	_part = rest.finish_with_outline(.46,INK)
	_part.name = "Glove"
	_part.layers = 2
	var base := _part.mesh.surface_get_arrays(0)
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	var shapes: Array[Array] = []
	for i in OPEN_PALM+1:
		mesh.add_blend_shape(["Cradle","Neck","Rim","Pinch","OpenPinch","OpenPalm"][i])
		var target := _hand(i,metal)
		for k in rest._v.size():
			target._v[k] -= rest._v[k]
			target._n[k] -= rest._n[k]
		var delta := []
		delta.resize(Mesh.ARRAY_MAX)
		delta[Mesh.ARRAY_VERTEX] = target._v
		delta[Mesh.ARRAY_NORMAL] = target._n
		if base[Mesh.ARRAY_TANGENT]!=null:
			var tangents := PackedFloat32Array()
			tangents.resize(rest._v.size()*4)
			delta[Mesh.ARRAY_TANGENT] = tangents
		shapes.append(delta)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,shapes)
	_part.mesh = mesh
	_part.custom_aabb = AABB(Vector3(-.12,-.12,-.08),Vector3(.17,.20,.18))


func grip_item(socket: Node3D, item: int, carry: float, toss: float) -> void:
	var pose := mini(item,Item.POISON)
	# 鏢先脫手，瓶、鼠多留一瞬。手指送開後隨手臂回收自然放鬆。
	var pinch := pose>=Item.STAR
	var spread := smoothstep(.42 if pinch else .55,.94,toss)
	var hold := smoothstep(.17,.56,carry)*(1.-spread) if item!=FieldKit.NONE else 0.
	var ready := maxf(smoothstep(0.,.17,carry),smoothstep(0.,.60,toss)) if item!=FieldKit.NONE else 0.
	var weights := Vector3(pose,hold,ready)
	if weights!=_weights:
		_weights = weights
		for i in OPEN_PINCH:
			_part.set_blend_shape_value(i,hold if pose==i else 0.)
		_part.set_blend_shape_value(OPEN_PINCH,ready-hold if pinch else 0.)
		_part.set_blend_shape_value(OPEN_PALM,ready-hold if not pinch else 0.)
	if item==FieldKit.NONE: return
	# 物件以實際大小飛出。將模型上的接觸點貼到手套上，消去道具、全身與手套的縮放差。
	var turn := PALM_UP
	var contact := Vector3.ZERO
	var anchor := Vector3.ZERO
	match pose:
		Item.MOUSE:
			turn = Basis(Vector3.BACK,.16)*PALM_UP
			contact = Vector3(-.027,-.010,0)
			anchor = Vector3(0,-.125,-.044)
		Item.SMOKE:
			turn = Basis(Vector3.UP,.54)*PINCH
			contact = Vector3(-.062,-.079,.058)
			contact += Vector3(-.014,-.022,0)*(1.-ready)
			anchor = Vector3(0,.062,0)
		Item.STAR:
			turn = Basis(Vector3.BACK,Vector3.RIGHT,Vector3.UP)
			contact = Vector3(-.054,-.070,.034)
			anchor = Vector3(.011,0,.090)
		Item.POISON:
			turn = Basis(Vector3.BACK,.34)*PALM_UP
			contact = Vector3(-.057,-.068,.033)
	var size := _slot.get_parent_node_3d().global_basis.get_scale().x
	socket.transform = Transform3D(turn,_slot.transform*contact-turn*anchor*Items.SCALE/size)


# 指節控制點用毫米記錄。指腹逐段變細，指尖收圓，縫線和色帶隨指節一起走。
func _finger(g: Geo, root: Vector3, mid: Vector3, bend: Vector3, tip: Vector3, width: float) -> void:
	var axis := (tip-bend).normalized()
	var path := [root,mid,bend,tip,tip+axis*width*.66,tip+axis*width*.87]
	for i in path.size(): path[i] *= .001
	var r := width*.001
	g.tube(path,[r*1.23,r*1.04,r,r*.88,r*.54,0.],[SHADE,LEATHER,SHADE,LEATHER,LEATHER,SHADE],8)


func _hand(pose: int, metal: Color) -> Geo:
	var g := Geo.new(_slot,"leather")
	g.ellipsoid(Vector3(0,.009,0),Vector3(.029,.053,.048),LEATHER,16,10)
	g.loft([Vector4(.029,.028,.046,0),Vector4(.034,.030,.046,0),
			Vector4(.047,.029,.039,0),Vector4(.051,.026,.036,0)],[SHADE,WAX,SHADE,INK],16)
	g.ellipsoid(Vector3(.030,.040,0),Vector3(.004,.007,.008),metal,8,4)
	for i in 4:
		var z := -34.+23.*i
		var root := Vector3(0,-18,z)
		var length: float = [60.,74.,83.,78.][i]
		var width: float = [10.,11.,11.6,11.][i]
		var mid := Vector3(-1,-length*.60,z*1.04)
		var bend := Vector3(-4,-length*.88,z*1.09)
		var tip := Vector3(-11,-length,z*1.10)
		match pose:
			Item.MOUSE:
				mid = Vector3(-6,-length*.56,z*1.08)
				bend = Vector3(-16,-length*.77,z*1.16)
				tip = Vector3(-[37.,34.,36.,43.5][i],-length*.90,z*1.24)
			Item.SMOKE:
				mid = Vector3(0,-length*.60,z)
				bend = Vector3(3 if i<2 else -4,-length*.90,z)
				tip = Vector3([0.,-1.,-19.,-12.][i],-length*1.08,z)
			Item.STAR,Item.POISON:
				if i==3:
					bend = Vector3(-10,-68,35)
					tip = Vector3(-31 if pose==Item.STAR else -28,-74,34)
				else:
					mid = Vector3(-3,-length*.61,z)
					bend = Vector3(-23,-length*.77,z)
					tip = Vector3(-38,-length*.61,z)
			OPEN_PALM,OPEN_PINCH:
				if pose==OPEN_PALM: z *= .78
				mid = Vector3(3,-length*.60,z*1.18)
				bend = Vector3(7,-length*.88,z*1.37)
				tip = Vector3(7,-length*1.05,z*1.52)
		_finger(g,root,mid,bend,tip,width)
	var joint := Vector3(-22,6,50)
	var base := Vector3(-29,-12,61)
	var pad := Vector3(-35,-28,65)
	match pose:
		Item.MOUSE:
			joint = Vector3(-19,3,54)
			base = Vector3(-28,-20,66)
			pad = Vector3(-50,-45,66)
		Item.SMOKE:
			joint = Vector3(-29,5,48)
			base = Vector3(-57,-10,55)
			pad = Vector3(-83,-25,55)
		Item.STAR:
			joint = Vector3(-30,2,61)
			base = Vector3(-60,-23,74)
			pad = Vector3(-76,-54,36)
		Item.POISON:
			joint = Vector3(-30,2,67)
			base = Vector3(-64,-21,77)
			pad = Vector3(-87,-52,50)
		OPEN_PALM:
			joint = Vector3(-19,11,50)
			base = Vector3(-25,1,61)
			pad = Vector3(-30,-8,65)
		OPEN_PINCH:
			joint = Vector3(-27,9,57)
			base = Vector3(-54,-3,79)
			pad = Vector3(-80,-19,80)
	_finger(g,Vector3(6,24,23),joint,base,pad,14.)
	return g
