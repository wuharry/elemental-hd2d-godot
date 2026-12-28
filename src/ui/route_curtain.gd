extends CanvasLayer
## 僅供室內門、傳送與機關。普通步行路口完全不建立遮幕。
const WIPE := preload("res://shaders/route_curtain.gdshader")
var shade := ColorRect.new()
var _wipe: ShaderMaterial


func _init(door: bool) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 0 if door else 90
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.color = Color("#21151b") if door else Color("#100f1c")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if door:
		_wipe = ShaderMaterial.new()
		_wipe.shader = WIPE
		_wipe.set_shader_parameter("cover", 0.0)
		shade.material = _wipe
	else:
		shade.modulate.a = 0.0


func _fade(rig: CameraRig, closing: bool) -> Tween:
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var duration := 0.15 if closing else 0.21
	var amount := 1.0 if closing else 0.0
	if _wipe:
		var center := rig.camera.unproject_position(rig.target.global_position + Vector3.UP * 0.72)
		_wipe.set_shader_parameter("focus", center / get_viewport().get_visible_rect().size)
		tween.tween_property(_wipe, "shader_parameter/cover", amount, duration)
	else:
		tween.tween_property(shade, "modulate:a", amount, duration).set_trans(Tween.TRANS_SINE)
	return tween


func depart(rig: CameraRig) -> Tween:
	return _fade(rig, true)


## 從入口走完最後一小段。阻擋物、橋欄與窄迴廊優先，物理恢復前回到既定安全落點。
func arrive(rig: CameraRig, player: Player, inward: Vector2, upstairs: bool) -> Tween:
	var end := player.position
	var step := Vector3(inward.x, 0, inward.y) * (0.19 if upstairs else 0.88)
	if not step.is_zero_approx():
		var start := player.global_transform.translated(Vector3.UP * 0.015)
		if player.test_move(start, -step):
			step = Vector3.ZERO
		player.aim_dir = Vector3(inward.x, 0, inward.y)
		player.position -= step
		rig.global_position = rig.follow_point()
	var tween := _fade(rig, false)
	if not step.is_zero_approx():
		var advance := func(at: Vector3) -> void:
			player.travel_step(at)
			rig.global_position = rig.follow_point()
		tween.parallel().tween_method(advance, player.position, end, 0.21)
	return tween
