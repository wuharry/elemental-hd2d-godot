extends SceneTree
## godot --headless --path . --script res://tools/tide_mage/wizard_ground_test.gd
## 量模型頂點到平地的距離。含肩披變形與影武者收刀，忽略著色器描邊與髮尾。
const Driver := preload("res://tools/tide_mage/wizard_driver.gd")
const Wizard := Driver.Wizard
const TICKS := 100
var failed := 0


func _init() -> void:
	_run.call_deferred()


class Surface:
	var part: MeshInstance3D
	var vertices: PackedVector3Array
	var offsets: Array[PackedVector3Array] = []

	func _init(node: MeshInstance3D, index: int) -> void:
		part = node
		vertices = part.mesh.surface_get_arrays(index)[Mesh.ARRAY_VERTEX]
		if part.get_blend_shape_count():
			assert(part.mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_RELATIVE)
			for shape in part.mesh.surface_get_blend_shape_arrays(index):
				offsets.append(shape[Mesh.ARRAY_VERTEX])

	func lowest() -> float:
		var tr := part.global_transform
		var up := tr.basis.transposed().y
		var low := INF
		if offsets.is_empty():
			for v in vertices:
				low = minf(low,v.dot(up))
		else:
			var weights := []
			for i in offsets.size():
				weights.append(part.get_blend_shape_value(i))
			for k in vertices.size():
				var v := vertices[k]
				for i in offsets.size(): v += offsets[i][k]*weights[i]
				low = minf(low,v.dot(up))
		return tr.origin.y+low


func _check_outfit(hero: Wizard, look: int) -> void:
	hero.change_costume(look)
	hero.pose(.61,0.,0.,0.,0.)
	var surfaces: Array[Surface] = []
	var blade: Array[Surface] = []
	for part: MeshInstance3D in hero.find_children("*","MeshInstance3D",true,false):
		if not part.mesh or not part.is_visible_in_tree(): continue
		for index in part.mesh.get_surface_count():
			if hero.wand.is_ancestor_of(part):
				if hero.wand is Wizard.Blade: blade.append(Surface.new(part,index))
			else: surfaces.append(Surface.new(part,index))
	var low := INF
	var high := -INF
	var blade_low := INF
	var blade_phase := 0.
	var grip_ok := true
	var initial: Vector3 = hero.wand.tip()
	for tick in TICKS+1:
		var phase := float(tick)/TICKS
		hero.pose(.61+phase*Driver.ROLL_SECONDS,0.,0.,0.,phase)
		var floor_y := INF
		for surface in surfaces:
			if surface.part.is_visible_in_tree():
				floor_y = minf(floor_y,surface.lowest())
		if not blade.is_empty():
			grip_ok = grip_ok and hero.wand.visible and hero.wand.scale.is_equal_approx(Vector3.ONE) \
					and hero.wand.global_position.distance_to(hero.j.hand_r.global_position)<.0001
			for surface in blade:
				var y := surface.lowest()
				if y<blade_low:
					blade_low = y
					blade_phase = phase
		low = minf(low,floor_y)
		high = maxf(high,floor_y)
	print("%s   %.1f .. %.1f mm" % [Wizard.LOOKS[look],1000.*low,1000.*high])
	if not blade.is_empty():
		print("Blade min %.1f mm at %.2f"%( [1000.*blade_low,blade_phase] ))
		if not grip_ok or blade_low<-.009 or hero.wand.tip().distance_to(initial)>.025:
			push_error("短刀握點、尺寸、接地與收勢 %s"%Wizard.LOOKS[look])
			failed += 1
	if low<-.014 or high>.046:
		push_error("肩滾穿地或懸空 %s" % Wizard.LOOKS[look])
		failed += 1


func _run() -> void:
	var hero := Wizard.new()
	hero.scale = Vector3.ONE*Driver.SIZE
	root.add_child(hero)
	for look in Wizard.LOOKS.size():
		_check_outfit(hero,look)
	hero.free()
	print("Roll support: %d looks x %d samples, %d failed" % [Wizard.LOOKS.size(),TICKS+1,failed])
	quit(int(failed!=0))
