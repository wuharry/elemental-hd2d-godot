extends Node3D
## 只在對應職業的地圖實例建造。石環與水閘原本就存在，顯形的物件沒有碰撞。
const OUTER := 5.2
const INNER := 2.6

var _player: Player
var _point: Vector2
var _mark: Node3D
var _panels: Array[Node3D] = []


func setup(player: Player, point: Vector2) -> void:
	_player = player
	_point = point
	position = Vector3(point.x, 0, point.y - 1.42)
	if player.physical_enabled:
		name = "HiddenSluice"
		_make_sluice()
	else:
		name = "ForestWard"
		rotation_degrees.y = 12
		_mark = SetPieces.ward()
		add_child(_mark)
	_process(0)


func _process(_delta: float) -> void:
	var distance := _point.distance_to(Vector2(_player.position.x, _player.position.z))
	visible = distance < OUTER
	if not visible:
		return
	var reveal := 1.0 - smoothstep(INNER, OUTER, distance)
	if _mark:
		_mark.position.y = (reveal - 1.0) * 3.4
	else:
		for panel in _panels:
			panel.position.x = signf(panel.position.x) * (0.56 + 0.95 * reveal)


func _make_sluice() -> void:
	var recess := Mats.flat(Color("#100f21"))
	var copper := Mats.metal(Color("#c48d4d"))
	var rune := Mats.emissive(Color("#f04c35"), 1.8)
	Build.box(self, Vector3(2.22, 2.71, 0.14), Vector3(0, 1.35, -0.25), recess)
	for side: int in [-1, 1]:
		var panel := Node3D.new()
		add_child(panel)
		_panels.append(panel)
		panel.position.x = side * 0.56
		Build.box(panel, Vector3(1.12, 2.7, 0.22), Vector3(0, 1.35, 0), Mats.tri("brick", Color("#867d7d")))
		for x: float in [-0.46, 0.46]:
			Build.box(panel, Vector3(0.07, 2.68, 0.08), Vector3(x, 1.34, 0.12), copper)
		for y: float in [0.21, 2.49]:
			Build.box(panel, Vector3(1.16, 0.11, 0.09), Vector3(0, y, 0.16), copper)
		Build.box(panel, Vector3(0.14, 0.96, 0.09), Vector3(0, 1.64, 0.15), rune, Vector3(0, 0, -side * 33))
		Build.box(panel, Vector3(0.21, 0.21, 0.11), Vector3(-side * 0.36, 1.04, 0.16), copper, Vector3(0, 0, 45))
	for i in 3:
		Build.box(self, Vector3(1.84, 0.04, 0.08), Vector3(0, 0.026, 0.16 + i * 0.29), copper)
