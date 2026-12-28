extends SceneTree
## 主角被擋住時的輪廓。要真的算繪才看得到深度比對，不能加 --headless。
## 每個情況各拍「有輪廓」與「沒輪廓」一張，只數兩張不同的像素。

var failures := 0
var player: Player
var blocker: MeshInstance3D
var stage := Node3D.new()


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(960, 540)
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color("#5a6a58")
	root.add_child(sky)
	root.add_child(stage)
	Build.box(stage, Vector3(40, 1, 40), Vector3(0, -0.5, 0), Mats.flat(Color("#6c7a5c")))
	player = Player.new()
	root.add_child(player)
	player.set_process(false)
	player.set_physics_process(false)
	var rig := CameraRig.new()
	rig.target = player
	root.add_child(rig)
	await _frames(4)

	var open := await _outline_pixels(Vector3.ZERO, Vector3.ZERO)
	var wall := await _outline_pixels(Vector3(6, 5, 0.6), Vector3(0, 2.5, 2.0))
	var near_wall := await _outline_pixels(Vector3(6, 5, 0.4), Vector3(0, 2.5, 0.6))
	var post := await _outline_pixels(Vector3(0.25, 5, 0.25), Vector3(0, 2.5, 1.2))
	var grass := await _outline_pixels(Vector3(6, 0.4, 0.5), Vector3(0, 0.2, 0.7))
	var behind := await _outline_pixels(Vector3(6, 5, 0.6), Vector3(0, 2.5, -2.0))
	print("outline pixels: open=%d wall=%d near_wall=%d post=%d grass=%d behind=%d" % [open, wall, near_wall, post, grass, behind])
	_check(open == 0, "空地上不描邊")
	_check(wall > 800, "整個人在牆後時畫出輪廓")
	_check(near_wall > 800, "貼著牆背面也畫出輪廓")
	_check(post == 0, "只被細柱擋到中線時不描邊")
	_check(grass == 0, "腳邊的矮草不觸發")
	_check(behind == 0, "牆在主角後面時不描邊")
	print("occluded outline: %d failures" % failures)
	quit(1 if failures else 0)


## 遮擋物用鏡頭方向擺放：z 是往鏡頭靠近幾公尺。size 為零代表沒有遮擋物。
func _outline_pixels(size: Vector3, offset: Vector3) -> int:
	if blocker != null:
		blocker.free()
		blocker = null
	if size != Vector3.ZERO:
		blocker = Build.box(stage, size, offset.rotated(Vector3.UP, deg_to_rad(22.0)), Mats.flat(Color("#7a5a48")))
		blocker.rotation.y = deg_to_rad(22.0)
	var body := player.sprite.material_override as ShaderMaterial
	var outline := body.next_pass
	var with_outline := await _shot()
	body.next_pass = null
	var without := await _shot()
	body.next_pass = outline
	var count := 0
	for y in range(100, 440):
		for x in range(300, 660):
			var a := with_outline.get_pixel(x, y)
			var b := without.get_pixel(x, y)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.06:
				count += 1
	return count


func _shot() -> Image:
	await _frames(3)
	RenderingServer.force_sync()
	RenderingServer.force_draw(false)
	return root.get_texture().get_image()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		return
	failures += 1
	printerr("FAIL: " + what)
