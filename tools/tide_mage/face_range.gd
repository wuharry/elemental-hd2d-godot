extends SceneTree
## 獨立造型檢查。讀取實際生成的網格與傳給材質的五官參數，不影響遊戲或模型載入。
const Face := preload("res://tools/tide_mage/features.gd")
const NAMES := ["Mage","Candace","Yelan"]
# 除了共同範圍，也要能辨識兩位人物的不同鼻唇輪廓，順序與 NAMES 一致。
# 坎蒂絲從下唇往後斜收，夜蘭則接近直立。側面量法見 FACE_GUIDE.md。
const NOSE_LIP := [Vector2(15.,22.),Vector2(25.,29.),Vector2(12.,16.)]
const LIP_CHIN := [Vector2(8.,15.),Vector2(10.,13.),Vector2(3.,7.)]
var failed := false


func _init() -> void:
	for person in NAMES.size():
		_measure(person)
	print("Face proportions: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)


func _band(label: String, value: float, low: float, high: float) -> void:
	print("  %s %.2f [%.1f, %.1f]" % [label, value, low, high])
	if not is_finite(value) or value < low or value > high:
		push_error("Outside study range: " + label)
		failed = true


# 取最接近該高度的網格環，回傳 (-最左 x, 最右 x, 最前 z)。
# 斜側時下巴可能偏到中線同一邊，兩個方向都要由負無限大起算。
func _section(vertices: PackedVector3Array, y: float) -> Vector3:
	var nearest := INF
	var result := Vector3.ZERO
	for v in vertices:
		var d := absf(v.y-y)
		if d > nearest:
			continue
		if d < nearest:
			result = Vector3(-INF,-INF,-INF)
			nearest = d
		result = result.max(Vector3(-v.x,v.x,v.z))
	return result


# 從頦底沿下顎量到兩張參考都能看見的區段。模型未套用轉台的抬頭、低頭角度。
func _jaw_angle(rear: Dictionary, heights: Array, person: int) -> void:
	var start: float = heights[0]
	var run := (.144-start)*(.40 if person==1 else .68)
	var target: float = rear[start]-run
	for i in range(1,heights.size()):
		var y: float = heights[i]
		if rear[y]>target: continue
		var prev: float = heights[i-1]
		var h := lerpf(prev,y,inverse_lerp(rear[prev],rear[y],target))
		var angle := rad_to_deg(atan2(h-start,run))
		var expected := 20. if person==1 else 12.
		_band("Under-jaw angle (degrees)",angle,expected-2.,expected+2.)
		return
	push_error(NAMES[person] + " under-jaw span too short")
	failed = true


func _measure(person: int) -> void:
	var head := Node3D.new()
	var material := Face.attach(head,person)
	var eyes: Vector4 = material.get_shader_parameter("eye_region")
	var mouth: float = material.get_shader_parameter("mouth_y")
	var surface: Mesh = head.get_node("Portrait").mesh
	var points: PackedVector3Array = surface.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var low := surface.get_aabb().position.y
	var unit := 100./(eyes.y-low)
	var temple := _section(points,eyes.y)
	var jaw := _section(points,.106)
	var chin := _section(points,.061)
	var nose := _section(points,.144).z
	var lip := _section(points,mouth).z
	var tip := _section(points,.039).z
	print(NAMES[person])
	_band("Eye centers", 2.*eyes.x*unit,90.,97.)
	_band("Eye region width", 2.*eyes.z*unit,37.,49.)
	_band("Eye line to mouth", (eyes.y-mouth)*unit,60.,66.)
	_band("Jaw / temples", 100.*jaw.y/temple.y,61.,68.)
	_band("Chin / temples", 100.*chin.y/temple.y,32.,39.)
	# 同一截面轉 30°。斜側看到的寬度也包含頦後緣，正面半寬無法反映這段變化。
	if person!=0:
		var oblique := Transform3D(Basis(Vector3.UP,deg_to_rad(-30.)),Vector3.ZERO)*points
		var oblique_chin := _section(oblique,.061)
		var target := 71. if person==1 else 65.
		_band("Oblique chin width", (oblique_chin.x+oblique_chin.y)*unit,target-2.5,target+2.5)
	_band("Left-right difference", maxf(absf(chin.x-chin.y),absf(jaw.x-jaw.y))*unit,0.,.1)
	_band("Nose to lip depth", (nose-lip)*unit,NOSE_LIP[person].x,NOSE_LIP[person].y)
	_band("Lip to chin depth", (lip-tip)*unit,LIP_CHIN[person].x,LIP_CHIN[person].y)
	# 比較局部轉折。只比兩個端點會漏掉唇縫被磨平、頦前過圓的情形。
	if person!=0:
		var crest := _section(points,.049).z
		var fold := _section(points,.066).z
		if person==1:
			_band("Chin setback below fold", (fold-crest)*unit,2.5,5.)
			_band("Lip seam ahead of chin", (lip-crest)*unit,8.,11.)
		else:
			_band("Chin projection past fold", (crest-fold)*unit,.6,2.5)
			_band("Lip seam ahead of chin", (lip-crest)*unit,1.5,5.5)
		_band("Chin rounding", (crest-tip)*unit,.5,2.5)
		# 下顎底沿高度向後移，檢查整段是否有尖角或反摺。
		var rear := {}
		for vertex in points:
			if vertex.y<=.071:
				rear[vertex.y] = minf(rear.get(vertex.y, INF), vertex.z)
		var heights := rear.keys()
		heights.sort()
		for i in range(1,heights.size()):
			if rear[heights[i]] >= rear[heights[i-1]]:
				push_error(NAMES[person] + " underside reversed at y=" + str(heights[i]))
				failed = true
				break
		_jaw_angle(rear,heights,person)
	if person==1:
		var upper := _section(points,mouth+.012).z
		var lower := _section(points,mouth-.004).z
		_band("Upper lip to seam", (upper-lip)*unit,4.,6.)
		_band("Lower lip to seam", (lower-lip)*unit,.1,1.8)
	elif person==2:
		var front := _section(points,.057).z
		_band("Chin front slope", (front-tip)*unit,.1,1.7)
	# 取三個不同高度檢查下顎持續收窄，並且頦底向後捲。
	var edge := _section(points,low)
	if not (temple.y > jaw.y and jaw.y > chin.y and chin.y > edge.y and tip > edge.z):
		push_error(NAMES[person] + " jaw taper / chin curve")
		failed = true
	head.free()
