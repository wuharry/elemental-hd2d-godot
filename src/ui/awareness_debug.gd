extends Control
## 僅在 DEV 建立。V 顯示感知上限、最後目擊點與最近一次聲響。
const COLORS := [Color("#d9ecff"), Color("#9fffc4"), Color("#ffe36a"),
	Color("#ff7054"), Color("#ffbc63"), Color("#99c4ea")]
const STATES := ["待機", "巡邏", "起疑", "追擊", "搜索", "返回"]

var _runtime: SpellRuntime
var _noise: Vector3
var _radius := 0.0
var _remaining := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func watch(runtime: SpellRuntime) -> void:
	_runtime = runtime
	_remaining = 0.0
	runtime.noise_emitted.connect(_heard)


func _heard(at: Vector3, radius: float) -> void:
	if visible:
		_noise = at
		_radius = radius
		_remaining = 0.75


func _process(delta: float) -> void:
	if visible:
		_remaining = maxf(0.0, _remaining - delta)
		queue_redraw()


func _draw() -> void:
	if not is_instance_valid(_runtime):
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	if _remaining > 0.0:
		_arc(camera, _noise, Vector2.DOWN, PI, _radius, Color.CYAN)
	var labels: Array[Rect2] = []
	var bounds := get_viewport_rect().grow(-8.0)
	for enemy in _runtime.enemies:
		if not is_instance_valid(enemy) or not enemy.active() or not camera.is_position_in_frustum(enemy.position):
			continue
		var a := enemy.awareness
		var color: Color = COLORS[a.state]
		var origin := camera.unproject_position(enemy.position)
		_arc(camera, enemy.position, a.facing, EnemyAwareness.HALF_FOV, a.sight_range, color)
		if a.last_seen.is_finite():
			var at := camera.unproject_position(Vector3(a.last_seen.x, 0, a.last_seen.y))
			draw_dashed_line(origin, at, color, 2.0, 6.0)
			draw_circle(at, 5, color)
		var label := "Lv%d  視距%d階 %.1fm  %s %d" % [a.level, a.tier, a.sight_range, STATES[a.state], a.alert]
		var size := ThemeDB.fallback_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18) + Vector2(8, 6)
		var box := Rect2(origin + Vector2(-size.x * 0.5, 12), size)
		box.position = box.position.clamp(bounds.position, bounds.end - size)
		while labels.any(func(other: Rect2) -> bool: return box.intersects(other)):
			box.position.y -= size.y
		labels.append(box)
		draw_rect(box, Color(0.04, 0.04, 0.08, 0.72))
		var start := box.position + Vector2(4, 20)
		draw_string_outline(ThemeDB.fallback_font, start, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color.BLACK)
		draw_string(ThemeDB.fallback_font, start, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, color)


func _arc(camera: Camera3D, at: Vector3, facing: Vector2, angle: float, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 33:
		var v := facing.rotated(lerpf(-angle, angle, i / 32.0)) * radius
		points.append(camera.unproject_position(Vector3(at.x + v.x, 0.05, at.z + v.y)))
	if angle < PI:
		points.append(camera.unproject_position(at))
		points.append(points[0])
	draw_polyline(points, color, 2.0, true)
