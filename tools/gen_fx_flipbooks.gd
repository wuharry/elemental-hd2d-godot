extends SceneTree
## godot --headless --path . --script res://tools/gen_fx_flipbooks.gd
## 產出 res://assets/fx/flipbooks.png：法術粒子的像素序列幀，8 種 × 8 格，每格 48×48。
## 圖裡不放顏色，只放「亮度階」：R = 1/4 暗色描邊、2/4 本體、3/4 亮部、4/4 白熱芯，A 只有 0 或 1。
## 顏色由 fx_particle.gdshader 依粒子的元素色套上，所以同一張火焰可以給火、熔岩、電漿共用。

const OUT := "res://assets/fx/flipbooks.png"
const CELL := 48
const FRAMES := 8
enum Kind { FIRE, SMOKE, SPLASH, FROST, SPARK, SWIRL, BLAST, BLOOM }

var _noise := FastNoiseLite.new()


func _init() -> void:
	_noise.seed = 20261130
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0
	_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_noise.fractal_octaves = 3
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var atlas := Image.create_empty(CELL * FRAMES, CELL * Kind.size(), false, Image.FORMAT_RGBA8)
	for kind in Kind.size():
		for frame in FRAMES:
			var density := _spark(frame) if kind == Kind.SPARK else _field(kind, float(frame) / float(FRAMES - 1))
			_write(atlas, density, frame * CELL, kind * CELL)
	var err := atlas.save_png(OUT)
	if err == OK:
		err = _physical_atlas().save_png("res://assets/fx/physical.png")
	if err != OK:
		printerr("無法寫入 ", OUT, "：", error_string(err))
	quit(0 if err == OK else 1)


func _n(x: float, y: float, z: float) -> float:
	return _noise.get_noise_3d(x, y, z)


func _field(kind: int, f: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(CELL * CELL)
	for py in CELL:
		for px in CELL:
			var u := (float(px) + 0.5) / CELL * 2.0 - 1.0
			var v := 1.0 - (float(py) + 0.5) / CELL * 2.0
			out[py * CELL + px] = _density(kind, u, v, f)
	return out


func _density(kind: int, u: float, v: float, f: float) -> float:
	var dist := sqrt(u * u + v * v)
	var a := atan2(v, u)
	match kind:
		Kind.FIRE:
			# 往上竄的火團：下圓上尖，雜訊往上捲，後段碎成火絲。
			var grow := 0.55 + 0.45 * minf(f * 3.0, 1.0)
			var vv := v + 0.18
			var uu := u * (1.0 + 0.75 * maxf(vv, 0.0))
			var shape := sqrt(uu * uu + vv * vv * 0.64)
			return (1.0 - shape / (0.8 * grow) + 0.55 * _n(u * 1.8, v * 1.8 - f * 2.2, f * 1.5 + 3.0) - f * f * 1.1) * 1.3
		Kind.SMOKE:
			# 翻滾的煙團：越晚越大越散；左上受光、右下偏暗，只用本體與亮部兩階。
			var rad := 0.42 + 0.5 * f
			var d := (1.0 - dist / rad) * 1.2 + (0.5 + 0.7 * f) * _n(u * 1.9 + 5.0, v * 1.9 - f, f * 1.2) - f * f * 1.25
			return minf(d, 0.2) + (0.3 if d > 0.2 and v - u > 0.15 + 0.3 * _n(u * 3.0, v * 3.0, f) else 0.0) if d > 0.0 else d
		Kind.SPLASH:
			# 水冠：中心一團，接著一圈水柱往外、斷成水珠。
			var vv := v - f * 0.12
			var dd := sqrt(u * u + vv * vv)
			var ring := 0.2 + 0.62 * f
			var width := 0.3 * (1.0 - f * 0.6)
			var lobes := 0.5 + 0.5 * cos(a * 7.0 + 1.3)
			var crown := (1.0 - absf(dd - ring) / width) * lobes * 1.5 - f * 0.4
			var core := (1.0 - dd / 0.4) * 1.6 if f < 0.3 else -1.0
			return maxf(crown, core)
		Kind.FROST:
			# 六角冰晶：尖刺先長出來，後段從邊緣碎成雪片。
			var spikes := pow(absf(cos(a * 3.0)), 6.0)
			var edge := (0.25 + 0.65 * minf(f * 2.5, 1.0)) * (0.3 + 0.7 * spikes)
			return (1.0 - dist / edge) * 1.5 - maxf(f - 0.45, 0.0) * 2.4 * (0.5 + 0.5 * _n(u * 4.0, v * 4.0, f * 3.0))
		Kind.SWIRL:
			# 三臂漩渦：邊轉邊擴，中心一顆亮核。
			var rad := 0.92 * (0.45 + 0.55 * minf(f * 2.0, 1.0))
			var arm := cos(a * 3.0 - dist * 6.0 + f * 6.0) * 0.5 + 0.5
			var d := arm * 1.5 * (1.0 - dist / rad) - f * f * 0.85
			return maxf(d, (1.0 - dist / (0.24 * (1.0 - f) + 0.001)) * 1.5)
		Kind.BLAST:
			# 爆炸：先一顆實心白熱球，再變成往外推的破碎火環。
			if f < 0.25:
				return (1.0 - dist / (0.35 + 1.8 * f)) * 2.2
			var ring := (0.45 + 0.5 * f) * 0.8
			var width := 0.44 * (1.15 - f)
			return (1.0 - absf(dist - ring) / width) * 1.3 + 0.6 * _n(u * 2.2, v * 2.2, f * 2.0 + 9.0) - (f - 0.25) * 1.5
		_:
			# 生命綻放：四瓣張開後淡去。
			var petals := absf(cos(a * 2.0))
			var edge := (0.2 + 0.7 * minf(f * 2.0, 1.0)) * (0.25 + 0.75 * petals)
			return (1.0 - dist / edge) * 1.4 - maxf(f - 0.5, 0.0) * 2.0


## 電弧團：每格重畫幾條折線，所以播起來會閃。
func _spark(frame: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(CELL * CELL)
	out.fill(-1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + frame * 37
	var f := float(frame) / float(FRAMES - 1)
	var arms := 7 - int(f * 4.0)
	var center := Vector2(CELL, CELL) * 0.5
	for arm in arms:
		var angle := TAU * float(arm) / float(arms) + rng.randf_range(-0.5, 0.5)
		var at := center
		for step in 5:
			angle += rng.randf_range(-0.9, 0.9)
			var to := at + Vector2(cos(angle), sin(angle)) * rng.randf_range(3.0, 5.5) * (0.6 + 0.6 * f + 0.2 * step)
			_stroke(out, at, to)
			at = to
	var blob := 5.0 * (1.0 - f)
	for py in CELL:
		for px in CELL:
			if Vector2(px + 0.5, py + 0.5).distance_to(center) < blob:
				out[py * CELL + px] = 1.0
	return out


func _stroke(out: PackedFloat32Array, a: Vector2, b: Vector2) -> void:
	var steps := int(a.distance_to(b) * 2.0) + 1
	for i in steps + 1:
		var p := a.lerp(b, float(i) / float(steps))
		var x := int(p.x)
		var y := int(p.y)
		if x < 1 or y < 1 or x >= CELL - 1 or y >= CELL - 1:
			continue
		out[y * CELL + x] = 1.0
		for offset: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var j := (y + offset.y) * CELL + x + offset.x
			out[j] = maxf(out[j], 0.45)


func _write(atlas: Image, density: PackedFloat32Array, ox: int, oy: int) -> void:
	for py in CELL:
		for px in CELL:
			var d := density[py * CELL + px]
			var band := 0
			if d > 0.62:
				band = 4
			elif d > 0.3:
				band = 3
			elif d > 0.0:
				band = 2
			elif px > 0 and py > 0 and px < CELL - 1 and py < CELL - 1 and (
					density[py * CELL + px - 1] > 0.0 or density[py * CELL + px + 1] > 0.0
					or density[(py - 1) * CELL + px] > 0.0 or density[(py + 1) * CELL + px] > 0.0):
				band = 1
			# 貼到格子邊界的像素一律清空，相鄰格之間不會互相滲色。
			if px == 0 or py == 0 or px == CELL - 1 or py == CELL - 1:
				band = 0
			if band > 0:
				atlas.set_pixel(ox + px, oy + py, Color(band / 4.0, band / 4.0, band / 4.0, 1.0))


# 以世界 XZ 平面、角色面向 +Z 製作。每公尺 32 格，亮刃先到，尾端逐格收窄。
const SLASH_SIZE := 144
const Action := PhysicalCombat.Action
const TRAILS := ["#ffd975", "#73f0fd", "#ca9bff", "#ff9247", "#99dbf9", "#ff5363"]


func _physical_atlas() -> Image:
	var atlas := Image.create_empty(SLASH_SIZE * FRAMES, SLASH_SIZE * TRAILS.size(), false, Image.FORMAT_RGBA8)
	for kind in TRAILS.size():
		var color := Color(TRAILS[kind])
		for frame in FRAMES:
			var t := float(frame + 1) / FRAMES
			var center := Vector2i(frame, kind) * SLASH_SIZE + Vector2i.ONE * (SLASH_SIZE / 2)
			match kind:
				Action.ATTACK:
					_crescent(atlas, center, color, t, 49.0, 1.16, 0.0)
				Action.SPIN:
					for offset in [0.0, PI]:
						_crescent(atlas, center, color, t, 64.0, 1.9, offset)
				Action.DODGE, Action.RUSH:
					for i in [-2, -1, 1, 2]:
						var z := -43.0 + 20.0 * absf(i) if kind == Action.DODGE else 32.0
						var tip := Vector2(i * 9, z + t * 20.0)
						_streak(atlas, center, color, tip, Vector2(i * 4, -53), t)
					if kind == Action.RUSH:
						_crescent(atlas, center, color, t, 51.0, 0.87, 0.0)
				Action.HEAVY:
					var tip := Vector2(0, 52)
					_streak(atlas, center, color, tip, Vector2(0, -48), t, 6)
					for i in [-1, 1]:
						_streak(atlas, center, color, tip + Vector2(i * 21, 8) * t, Vector2(i * 18, -14), t)
						_streak(atlas, center, color, tip, Vector2(i * 14, -32), t)
				Action.EXECUTE:
					for i in [-1, 1]:
						_streak(atlas, center, color, Vector2(i * 27, 27), Vector2(-i * 54, -54), t, 5)
	return atlas


func _crescent(img: Image, center: Vector2i, color: Color, t: float, radius: float, half_angle: float, offset: float) -> void:
	var start := -half_angle + maxf(0.0, t - 0.40) * 2.9 * half_angle
	var finish := -half_angle + minf(1.0, t * 2.2) * 2.0 * half_angle
	for i in 301:
		var u := i / 300.0
		var a := lerpf(start, finish, u)
		var ray := Vector2(sin(a + offset), cos(a + offset))
		var edge := radius + sin(u * PI) * 3.0 - absf(a) * 2.0
		var thick := int(sin(u * PI) * 5.8 * (1.0 - t * 0.55))
		for j in thick + 1:
			img.set_pixelv(center + Vector2i((ray * (edge - j)).round()), Color("#fff8de") if j < 2 else color)
		if u > 0.16 and u < 0.75:
			img.set_pixelv(center + Vector2i((ray * (edge - 9.0)).round()), color.darkened(0.24))


func _streak(img: Image, center: Vector2i, color: Color, tip: Vector2, tail: Vector2, t: float, width := 3) -> void:
	var side := tail.orthogonal().normalized()
	for i in 100:
		var u := i / 100.0
		var p := tip + tail * lerpf(u, 0.2, t * t)
		var w := int(width * sin(u * PI) * (1.1 - t * 0.8))
		for d in range(-w, w + 1):
			img.set_pixelv(center + Vector2i((p + side * d).round()), Color("#fff8de") if abs(d) < w * 0.48 else color)
