extends Control
## 星空、杖尖與水面的位置依原圖座標。橫向手機取景以石環和法師的腳底為界。
const OVERLOOK := preload("res://assets/ui/title/overlook.png")
const ATLAS := preload("res://assets/ui/hud_atlas.png")
const STAR := Rect2(8 * 19, 0, 19, 19)
const SPARKS := [Vector2(1095, 217), Vector2(1320, 551), Vector2(862, 128),
	Vector2(1004, 656), Vector2(986, 710)]

var _clock := 0.0
var _lights := Control.new()
var _zoom := 1.0
var _edge := Vector2.ZERO


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_lights.mouse_filter = MOUSE_FILTER_IGNORE
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lights.material = additive
	add_child(_lights)
	_lights.draw.connect(_draw_lights)
	resized.connect(queue_redraw)


func _process(delta: float) -> void:
	_clock += delta
	_lights.queue_redraw()


func _draw() -> void:
	var ratio := size / OVERLOOK.get_size()
	_zoom = maxf(ratio.x, ratio.y)
	var extent := OVERLOOK.get_size() * _zoom
	_edge = ((size - extent) * Vector2(0.4, 0.37)).round()
	_edge.y = minf(_edge.y, floorf(size.y - extent.y * 0.875))
	draw_texture_rect(OVERLOOK, Rect2(_edge, extent.ceil()), false)


func _draw_lights() -> void:
	for i in SPARKS.size():
		var strength := pow(0.5 + 0.5 * sin(_clock * 2.4 + 4.0 * i), 4.0)
		var radius := (26.0 if i < 2 else 9.0) * _zoom * (0.5 + strength)
		_glint(_edge + SPARKS[i] * _zoom, radius, strength * 0.62)
	# 漂過林緣的暖色螢火，中央選單留白。
	for i in 14:
		var phase := _clock * (0.045 + (i % 5) * 0.007) + i * 0.761
		var at := Vector2(fposmod(i * 0.618, 1.0), 1.0 - fposmod(phase, 1.0)) * size
		at.x += 32.0 * sin(phase * 11.0 + i)
		if at.x < size.x * 0.34 and at.x > size.x * 0.085:
			continue
		_glint(at, 4 + i % 6, sin(phase * PI) ** 2 * 0.65)


func _glint(at: Vector2, radius: float, alpha: float) -> void:
	var half := Vector2.ONE * roundf(radius)
	_lights.draw_texture_rect_region(ATLAS, Rect2(at.round() - half, half * 2), STAR, Color(1, 0.9, 0.65, alpha))
