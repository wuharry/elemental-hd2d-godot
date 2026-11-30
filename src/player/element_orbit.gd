extends Node3D
## 捏在手上的元素：每格佇列一隻 9×9 的元素小靈，順序與施法佇列相同。
## 要看得出是哪幾個元素，但不能搶戲：不發 HDR、不打光，後面只拖兩格漸暗的殘影。
## 空佇列會停止更新。

const PX := 1.0 / 32.0
const TILE := 9
const RADIUS := 0.74
const HEIGHT := 0.78
const SPEED := TAU / 4.2
const BOB_PX := 1.5
const FLASH_SECONDS := 0.14
## 殘影落後本體的角度；第二格更小更暗。
const TRAIL_LAG := [0.26, 0.46]
const TRAIL_PX := [2.0, 1.0]
## 上半部會隨火焰擺動的元素。
const SWAYING := [Elements.Type.FIRE, Elements.Type.STEAM, Elements.Type.LAVA, Elements.Type.PLASMA, Elements.Type.MIST]

var wisps: Array[MeshInstance3D] = []
var _trails: Array[MeshInstance3D] = []
var _elements: Array[int] = []
var _flash: Array[float] = []
var _count := 0
var _angle := 0.0
var _clock := 0.0


func _init(queue: ElementQueue) -> void:
	name = "ElementOrbit"
	for i in ElementQueue.CAPACITY:
		var wisp := _quad(TILE * PX)
		wisp.name = "Wisp%d" % i
		wisp.set_instance_shader_parameter("phase", float(i) * 0.37)
		wisps.append(wisp)
		_elements.append(-1)
		_flash.append(0.0)
		for k in TRAIL_LAG.size():
			var dot := _quad(TRAIL_PX[k] * PX)
			dot.name = "WispTrail%d_%d" % [i, k]
			_trails.append(dot)
	queue.changed.connect(_sync)
	_sync(queue.slots)


func _quad(size: float) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(size, size)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Mats.element_wisp()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


## 目前顯示中的元素，順序同佇列。
func visible_elements() -> Array[int]:
	var result: Array[int] = []
	for i in wisps.size():
		if wisps[i].visible:
			result.append(_elements[i])
	return result


func _sync(slots: Array[int]) -> void:
	_count = slots.size()
	for i in wisps.size():
		var wisp := wisps[i]
		var shown := i < _count
		var element: int = slots[i] if shown else -1
		# 新出現或換了元素才白閃一下；只是重新排位不閃。
		if shown and (not wisp.visible or _elements[i] != element):
			_flash[i] = FLASH_SECONDS
			wisp.set_instance_shader_parameter("cell", float(element))
			wisp.set_instance_shader_parameter("sway", 1.0 if SWAYING.has(element) else 0.0)
			for k in TRAIL_LAG.size():
				var tone := Elements.gradient_color(element, 0.5).darkened(0.12 + 0.22 * k)
				_trails[i * TRAIL_LAG.size() + k].set_instance_shader_parameter("solid", Color(tone, 1.0))
		_elements[i] = element
		wisp.visible = shown
		for k in TRAIL_LAG.size():
			_trails[i * TRAIL_LAG.size() + k].visible = shown
	set_process(_count > 0)
	_place()


func _process(delta: float) -> void:
	_clock += delta
	_angle = fmod(_angle + delta * SPEED, TAU)
	for i in _count:
		if _flash[i] > 0.0:
			_flash[i] = maxf(_flash[i] - delta, 0.0)
	_place()


func _place() -> void:
	for i in _count:
		var angle := _angle + TAU * i / _count
		wisps[i].position = _point(angle, i)
		wisps[i].set_instance_shader_parameter("flash", 1.0 if _flash[i] > 0.0 else 0.0)
		for k in TRAIL_LAG.size():
			_trails[i * TRAIL_LAG.size() + k].position = _point(angle - TRAIL_LAG[k], i)


## 水平圓軌道加上取整到像素的上下浮動，四隻的浮動相位錯開。
func _point(angle: float, index: int) -> Vector3:
	var bob := roundf(sin(_clock * 2.3 + index * 1.7 + angle * 0.5) * BOB_PX) * PX
	return Vector3(RADIUS * cos(angle), HEIGHT + bob, RADIUS * sin(angle))
