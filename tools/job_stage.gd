extends RefCounted
## 由 gen_ui_atlas.gd 產生選角背景與木牌。畫布中央 480 × 270，外側留給寬螢幕與平板。
const PAD := Vector2i(112, 60)
const WOODS := [0x103143, 0x16464a, 0x256156, 0x398057, 0x64a64d, 0xa6cb58, 0xe2ed80]
var _rng := RandomNumberGenerator.new()
var _img: Image


func _rand(a: int, b: int) -> int:
	return _rng.randi_range(a, b)


func _rect(x: int, y: int, w: int, h: int, rgb: int) -> void:
	_img.fill_rect(Rect2i(Vector2i(x, y) + PAD, Vector2i(w, h)), Color.hex((rgb << 8) | 255))


func _oval(x: int, y: int, w: int, h: int, rgb: int) -> void:
	for j in range(-h, h + 1):
		var r := roundi(w * sqrt(1.0 - pow(float(j) / h, 2)))
		_rect(x - r, y + j, r * 2 + 1, 1, rgb)


func _leaves(x: int, y: int, size: int, shade: int) -> void:
	_oval(x, y, size, size * 2 / 3, WOODS[shade])
	for i in 30:
		var dx := _rand(-size, size)
		var dy := _rand(-size / 2, size / 2)
		var r := _rand(2, size / 3)
		var tone := clampi(shade + (1 if dy < 0 else 0) + _rand(-1, 1), 0, 5)
		_oval(x + dx, y + dy, r, maxi(1, r / 2), WOODS[tone])
		_rect(x + dx, y + dy - r / 2, _rand(1, 4), 1, WOODS[tone + 1])


func _vine(x: int, y: int, n: int) -> void:
	for i in n:
		x += _rand(-1, 1)
		_rect(x, y + i, 1, 2, WOODS[2])
		if i % 4 == 0:
			_rect(x - (3 if i % 8 else 0), y + i, 4, 2, WOODS[4])
			_rect(x - (3 if i % 8 else 0), y + i, 2, 1, WOODS[5])


func _valley() -> void:
	for y in range(-60, 180):
		var t := snappedf(clampf((y + 28.0) / 154, 0.0, 1.0), 0.04)
		var sky := Color("#4eb7d5").lerp(Color("#ffface"), t)
		_img.fill_rect(Rect2i(0, y + PAD.y, _img.get_width(), 1), sky)
	for i in 55:
		var x := _rand(-90, 570)
		var y := _rand(3, 91)
		_oval(x, y, _rand(10, 50), _rand(1, 6), 0xe9f9d9)
		_oval(x + 4, y - 3, _rand(5, 23), 4, 0xfaffdf)
	for layer in 3:
		for x in range(-112, 592):
			var y := 93 + layer * 21 + roundi(sin(x * 0.034 + layer) * 16 + cos(x * 0.072) * 3)
			var color: int = [0x99ced0, 0x68b7b2, 0x438f8c][layer]
			_rect(x, y, 1, 168 - y, color)
			if layer and x % 8 == 0:
				var h := _rand(5, 20)
				for k in h:
					var w := k / 4
					_rect(x - w, y - h + k, 1 + w * 2, 1, color)
	# 兩岸引水崖，沿著中間的水霧留一條亮帶。
	for side in [-1, 1]:
		for k in 14:
			var x: int = 240 + side * (34 + k * 13)
			var y := 103 - k * 3 + _rand(-4, 4)
			_rect(x - 10, y, 19, 67 + k * 3, 0x528e83)
			_rect(x - 6, y, 10, 65 + k * 3, 0x76ab8d)
			_oval(x, y, 13, 6, 0x91c26a)
			if k in [1, 2, 8]:
				for j in 14:
					_rect(x + j - 7, y - 2, 1, 76, [0xc8f6de, 0x94e6e3, 0xb2f2eb][_rand(0, 2)])
				_rect(x - 7, y - 4, 14, 3, 0xe6ffe7)
	for y in range(144, 189):
		_rect(-112, y, 704, 1, 0x5fb3b5)
		for i in 26:
			_rect(_rand(-112, 592), y, _rand(2, 14), 1, 0xa3e1cf)
	for i in 26:
		_oval(_rand(149, 331), _rand(138, 146), _rand(6, 15), _rand(2, 6), 0xc1efe0)


func _woods() -> void:
	for side in [-1, 1]:
		var root_x: int = 240 + side * 213
		for i in 82:
			_leaves(240 + side * _rand(107, 346), _rand(65, 159), _rand(10, 24), _rand(1, 3))
		for j in range(-49, 184):
			var center := root_x + roundi(13 * sin(j * 0.025))
			var w := 22 + maxi(0, j - 139) / 2
			_rect(center - w, j, w * 2, 1, 0x392c38)
			for dx in 9:
				var x: int = center - side * (w - 1 - dx * 4 + roundi(sin(j * 0.076 + dx)))
				_rect(x, j, 3, 1, [0xb58249, 0x865241, 0x774339, 0x663c36][mini(dx, 3)])
		for i in 121:
			var x: int = root_x - side * i
			var y := 107 - i * 2 / 3 + roundi(7 * sin(i * 0.066))
			var w := 19 - i / 7
			_rect(x, y - w, 2, 2 * w, 0x443033)
			_rect(x, y - w, 2, w, 0x8b5640)
		for i in 76:
			var x: int = 240 + side * _rand(70, 345)
			var y := _rand(-55, 32) + maxi(0, absi(x - 240) - 100) / 4
			_leaves(x, y, _rand(10, 34), _rand(2, 4))
		for i in 11:
			var x: int = 240 + side * _rand(88, 202)
			_vine(x, _rand(7, 40), _rand(14, 55))
		for i in 34:
			_leaves(240 + side * _rand(133, 343), _rand(148, 187), _rand(10, 25), _rand(1, 4))
		# 懸在枝下的銅框暖燈。
		var lx: int = 240 + side * 169
		_rect(lx - 1, 41, 2, 59, 0x594231)
		_rect(lx - 8, 99, 17, 20, 0x513848)
		_rect(lx - 6, 102, 13, 14, 0xffb53e)
		_rect(lx - 4, 104, 9, 11, 0xffef9b)
		for k in 6:
			_rect(lx - k * 2, 94 + k, 4 * k + 1, 2, 0x30283c if k < 5 else 0xe5aa46)
		_rect(lx - 9, 117, 19, 2, 0xd29444)
		_rect(lx - 1, 119, 3, 5, 0xffd66e)


func _terrace() -> void:
	_rect(-112, 186, 704, 144, 0x10263b)
	for row in 4:
		for column in range(-5, 6):
			var x := 240 + column * 40 - 20 + (row % 2) * 18
			var y := 165 + row * 16
			_rect(x, y, 39, 15, 0x253951)
			_rect(x + 1, y, 37, 11, 0x36475b)
			_rect(x, y, 38, 2, 0x607073)
	for j in range(-19, 20):
		var w := 181 - j * j / 7
		var tone: int = 0x9d9a83 if j % 9 else 0x706860
		_rect(240 - w, 152 + j, w * 2, 1, tone)
		for i in 14:
			_rect(240 + _rand(-w, w - 14), 152 + j, _rand(2, 12), 1, 0xb6b295)
		for k in range(-4, 5):
			var x := k * (39 + j / 3)
			if absi(x) < w:
				_rect(240 + x, 152 + j, 2, 1, 0x777169)
	_rect(107, 171, 266, 3, 0xf1d591)
	_rect(107, 174, 266, 3, 0x756453)
	for i in 30:
		_vine(_rand(66, 414), 172, _rand(4, 24))
	for side in [-1, 1]:
		for i in 105:
			var x: int = 240 + side * _rand(101, 350)
			var y: int = _rand(0, 106) + 169 + maxi(0, 162 - absi(x - 240))
			_leaves(x, y, _rand(9, 30), _rand(0, 2) if y < 245 else 0)
		for i in 38:
			var x: int = 240 + side * _rand(141, 233)
			var y: int = _rand(151, 212)
			var flower: int = [0xff9e93, 0xffdfa3, 0xfefbd8, 0x97dffa][_rand(0, 3)]
			_rect(x, y, 1, 6, 0xa7cb62)
			_rect(x - 2, y, 5, 2, flower)
			_rect(x - 1, y - 1, 3, 4, flower)
			_rect(x, y, 1, 1, 0xffad42)
	for x in [202, 277]:
		_rect(x, -60, 3, 80, 0x6e4235)
		_rect(x, -60, 1, 80, 0xd8a757)


func generate() -> Error:
	_rng.seed = 80423
	_img = Image.create_empty(704, 390, false, Image.FORMAT_RGBA8)
	_valley()
	_woods()
	_terrace()
	var error := _img.save_png("res://assets/ui/job_views.png")
	if error != OK:
		return error
	# 牌面、磨邊木紋和銅鉚釘。
	_img = Image.create_empty(142, 30, false, Image.FORMAT_RGBA8)
	for y in 30:
		var pad := maxi(0, 4 - mini(y, 29 - y))
		var tone: int = [0x311926, 0x76402e, 0xffda80, 0xd6893a, 0xae561e, 0x814025][mini(mini(y, 29 - y), 5)]
		_img.fill_rect(Rect2i(pad, y, 142 - pad * 2, 1), Color.hex((tone << 8) | 255))
		for x in range(pad, pad + 5):
			var edge: int = [0x311926, 0x804733, 0xebaf57, 0xa35623, 0x60291d][x - pad]
			_img.set_pixel(x, y, Color.hex((edge << 8) | 255))
			_img.set_pixel(141 - x, y, Color.hex((edge << 8) | 255))
	for i in 30:
		_img.fill_rect(Rect2i(_rand(8, 116), _rand(5, 24), _rand(3, 18), 1), Color("#934922"))
	for x in [10, 131]:
		_img.fill_rect(Rect2i(x - 2, 13, 5, 5), Color("#472323"))
		_img.fill_rect(Rect2i(x - 1, 13, 3, 3), Color("#edb047"))
		_img.set_pixel(x, 13, Color("#ffefaa"))
	return _img.save_png("res://assets/ui/job_plank.png")
