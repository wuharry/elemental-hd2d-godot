extends SceneTree
## godot --headless --path . --script res://tools/tide_mage/wizard_glove_test.gd
const Wizard := preload("res://tools/tide_mage/wizard.gd")
const Prop := preload("res://tools/tide_mage/wizard_prop.gd")
const Item := FieldKit.Item
var passed := 0
var failures := 0
var wizard := Wizard.new()


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failures += 1
		push_error(label)


# 用實際變形權重重建手套表面，再從道具的軸線或中面往指腹打射線。
# 記錄每一指和掌心離外殼的最小間距，負值代表手套壓入道具。
func _gaps(glove: MeshInstance3D, prop: Prop) -> Array:
	var model := prop.get_child(0).get_child(0) as MeshInstance3D
	var faces := model.mesh.get_faces()
	var vertices: PackedVector3Array = glove.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var deltas := glove.mesh.surface_get_blend_shape_arrays(0)
	for i in deltas.size():
		var weight := glove.get_blend_shape_value(i)
		if weight==0.: continue
		var offsets: PackedVector3Array = deltas[i][Mesh.ARRAY_VERTEX]
		for k in vertices.size(): vertices[k] += offsets[k]*weight
	var space := model.global_transform.affine_inverse()*glove.global_transform
	var gaps := [1.,1.,1.,1.,1.,1.]
	# 掌心之後依序是小指至拇指，每指 6 個截面，每圈 8 段加封口。
	const FINGER_VERTICES := 6.*9.
	for k in vertices.size():
		var point := space*vertices[k]
		var center := Vector3(0,0,point.z)
		match prop.item:
			Item.MOUSE: center = Vector3(point.x,-.034,point.z)
			Item.SMOKE: center = Vector3(0,point.y,0)
			Item.STAR: center = Vector3(point.x,0,point.z)
		var ray := (point-center).normalized()
		var at := maxi(0,5-floori((vertices.size()-1-k)/FINGER_VERTICES))
		for i in range(0,faces.size(),3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(center,ray,faces[i],faces[i+1],faces[i+2])
			if hit!=null:
				var gap := center.distance_to(point)-center.distance_to(hit)
				gaps[at] = minf(gaps[at],gap)
	return gaps


# 用護腕內側的圓柱檢查發條鼠後腳和鏢尾是否陷入前臂。
func _clear_of_sleeve(prop: Prop) -> bool:
	var model := prop.get_child(0).get_child(0) as MeshInstance3D
	var sleeve: Node3D = wizard.j.fore_l
	var arm_space := sleeve.global_transform.affine_inverse()*model.global_transform
	for vertex: Vector3 in model.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var p := arm_space*vertex
		if p.y>-.30*wizard.reach and p.y<-.05 and Vector2(p.x,p.z).length()<.045:
			return false
	return true


func _sample(glove: MeshInstance3D, prop: Prop, carry: float, toss: float) -> Array:
	wizard.hands.carry = carry
	wizard.hands.toss = toss
	wizard.grip_item(prop.item)
	wizard.rotation.y = carry*2.-toss
	wizard.pose(.8,.65,.9,0.,0.)
	prop.carry(wizard.palm,wizard.rotation.y,.12)
	var grip := wizard.palm.global_transform.orthonormalized()
	_check(grip.is_equal_approx(prop.global_transform),"轉身時道具和握點一致")
	_check(_clear_of_sleeve(prop),FieldKit.NAMES[prop.item]+" 避開護腕")
	var gaps := _gaps(glove,prop)
	_check(gaps.min()>-.0015,"%s 拿取 %.2f 鬆手 %.2f 穿插量 %.2f mm" %
			[FieldKit.NAMES[prop.item],carry,toss,-1000.*gaps.min()])
	return gaps


func _run() -> void:
	wizard.scale = Vector3.ONE*Wizard.SIZE
	root.add_child(wizard)
	for costume in [Wizard.Look.MOON,Wizard.Look.FEATHER]:
		wizard.change_costume(costume)
		var glove := (wizard.robe as Wizard.Armor)._left_glove._part
		_check(glove.mesh.get_surface_count()==1 and glove.layers==2,"單一左手套表面")
		for item in FieldKit.KEYS.size():
			var prop := Prop.make(item)
			wizard.add_child(prop)
			if costume==Wizard.Look.MOON and item<=Item.POISON:
				for carry: float in [0.,.085,.17,.27,.36,.45,.50]:
					_sample(glove,prop,carry,0.)
			var gaps := _sample(glove,prop,1.,0.)
			_check(maxf(gaps[4],gaps[5])<.0015,FieldKit.NAMES[item]+" 拇指與食指貼合")
			if item==Item.MOUSE:
				_check(maxf(gaps[0],gaps[3])<.0015,"發條鼠由掌根和中指托住")
			elif item>=Item.STAR:
				_check(gaps[3]>.002,"中指退開讓出鏢身")
			_sample(glove,prop,.74,.38)
			_check(glove.get_blend_shape_value(mini(item,Item.POISON))>.99,"送手前維持握持")
			_sample(glove,prop,.54,1.)
			_check(glove.get_blend_shape_value(mini(item,Item.POISON))==0.,"出手時張開")
			prop.free()
			wizard.hands.reset()
			wizard.pose(0.,0.,0.,0.,0.)
			for i in glove.mesh.get_blend_shape_count():
				_check(glove.get_blend_shape_value(i)==0.,"放開後無殘留")
	wizard.free()
	print("Wizard glove PASS %d FAIL %d" % [passed,failures])
	quit(1 if failures else 0)
