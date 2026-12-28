extends TownPieces
## 乾區用織毯，濕區鋪可拆的排水踏板，烤焙與煎藥用耐刷洗的花磚。
## 走道中線壓低花紋對比，讓施法方向與腳底陰影讀得清楚。


static func path(room: String) -> Node3D:
	match room:
		"dyeworks":
			return _duckboards()
		"bakery", "apothecary":
			return _tiles(room == "bakery")
		_:
			return _carpet(room == "tailor")


static func _duckboards() -> Node3D:
	var root := Node3D.new()
	var nail := Mats.metal(Color("#b19d63"))
	var slats := [_wood(Color("#998061")), _wood(Color("#877056")), _wood(Color("#af8e63"))]
	Build.box(root, Vector3(2.92, 0.014, 4.48), Vector3(0, 0.009, 0), _wood(TIMBER))
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.19, 0.029, 4.49), Vector3(1.44 * side, 0.034, 0), paint(Color("#1c5058")))
	for j in 16:
		var z := (j - 7.5) * 0.28
		Build.box(root, Vector3(2.7, 0.035, 0.252), Vector3(0, 0.034, z), slats[(j + j / 3) % 3])
		for side: int in [-1, 1]:
			Build.box(root, Vector3(0.053, 0.009, 0.053), Vector3(1.22 * side, 0.055, z), nail)
	return root


static func _tiles(bakery: bool) -> Node3D:
	var root := Node3D.new()
	var hues := [Color("#235556"), Color("#4d7570"), Color("#e0b675")] if bakery else [Color("#383553"), Color("#504564"), Color("#96b5a0")]
	var grout := paint(Color("#4a3b37") if bakery else Color("#292231"))
	var inlay := Mats.metal(Color("#c7974f"))
	var glazes: Array[Material] = []
	for tone: Color in hues:
		glazes.append(Mats.tri("snow", tone, 0.41, 0.35))
	Build.box(root, Vector3(3.36, 0.02, 4.32), Vector3(0, 0.012, 0), grout)
	for i in range(-3, 4):
		for j in range(-4, 5):
			var p := Vector3(i * 0.48, 0.026, j * 0.48)
			var edge := absi(i) == 3 or absi(j) == 4
			var tone := 0 if edge else (i + j) & 1
			Build.box(root, Vector3(0.457, 0.014, 0.457), p, glazes[tone])
			if edge:
				var corner := absi(i) + absi(j) == 7
				var size := 0.215 if corner else 0.115
				Build.box(root, Vector3(size, 0.006, size), p + Vector3.UP * 0.01, glazes[2] if (i + j) & 1 else inlay, Vector3(0, 45, 0))
	# 兩頭以手砌的麥穗、對生葉提示工作區方向。
	for end: int in [-1, 1]:
		var z := end * 1.16
		Build.box(root, Vector3(0.039, 0.009, 0.62), Vector3(0, 0.04, z), inlay)
		for i in 3:
			for s: int in [-1, 1]:
				var pos := Vector3(s * 0.112, 0.04, z + (i - 1) * 0.17)
				Build.box(root, Vector3(0.24, 0.01, 0.09), pos, glazes[2], Vector3(0, s * end * 31, 0))
	return root


static func _carpet(tailor: bool) -> Node3D:
	var root := inn_runner(Color("#562d67") if tailor else Color("#802d36"))
	var stitch := paint(Color("#febd7b") if tailor else Color("#dc9865"))
	var inner := paint(Color("#935884") if tailor else Color("#ad4640"))
	var dark := paint(Color("#3c264b") if tailor else Color("#54253a"))
	for end: int in [-1, 1]:
		for i in range(-10, 11):
			var width := 0.10 if i % 3 else 0.16
			Build.box(root, Vector3(0.068, 0.01, width), Vector3(i * 0.15, 0.03, end * (2.69 + width / 2)), stitch)
		for s: int in [-1, 1]:
			for i in 5:
				var p := Vector3(s * (1.18 - i * 0.14), 0.047, end * (1.69 - i * 0.115))
				Build.box(root, Vector3(0.119, 0.01, 0.119), p, inner if i % 2 else stitch, Vector3(0, 45, 0))
			for i in 4:
				var p := Vector3(s * 1.16, 0.047, end * (0.18 + i * 0.34))
				Build.box(root, Vector3(0.181, 0.01, 0.181), p, dark, Vector3(0, 45, 0))
				Build.box(root, Vector3(0.078, 0.01, 0.078), p + Vector3.UP * 0.01, inner, Vector3(0, 45, 0))
		# 以像素剪影織出裁縫坊的月牙，或旅店的爐焰。
		var emblem := ["..xxx..",".xx....","xxx....","xxx....","xxx...x",".xxxxx.","..xxx.."] if tailor else ["...x...","...xx..",".x.xx..",".xxxx.x","xxxxxxx",".xx.xx.","..xxx.."]
		for row in emblem.size():
			var line: String = emblem[row]
			for col in line.length():
				if line[col] == "x":
					Build.box(root, Vector3(0.086, 0.007, 0.086), Vector3((col - 3) * 0.086, 0.043, end * (1.38 - (row - 3) * 0.086)), stitch)
	return root
