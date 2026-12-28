extends TownPieces
## 東街的果商。兩端各自保留能走到的攤位，越過街門能先看見另一攤的條紋棚。

const JADE := Color("#278881")
const VILLAGE_STALL := Vector2(-9.8, -3.6)
const MARKET_STALL := Vector2(5.6, 3.8)


## 界外只留造型，近側本來就有的門燈與攤位碰撞不用動。
static func _scenery(root: Node3D) -> void:
	for child in root.get_children():
		if child is StaticBody3D or child is Light3D:
			child.free()


## 以草坡外緣為界，把對街第一戶退到坡後。門窗、屋瓦與旗色沿用實際店面。
static func opposite_shop(w: GameWorld, gate: Vector2, village: bool) -> void:
	var center := gate + (Vector2(-8.25, -6.48) if village else Vector2(7.65, -6.6))
	var cfg := townhouse(center, 15, Color("#f4ead2"), Color("#3f7f86"), 1, -14) if village else (
			townhouse(center, 31, Color("#e6ccf2"), SceneDef.ROOF_SLATE))
	if village:
		cfg["w"] = 4.4
		cfg["cols"] = 2
		cfg["base_h"] = 1.7
		cfg["roof_h"] = 2.0
	if w.def.season == "winter":
		cfg["roof_tint"] = SceneDef.ROOF_SNOW
		cfg["snow"] = true
	var house := HouseBuilder.build(cfg)
	_scenery(house)
	if not village:
		var shade := awning(3.7, FESTIVE[0], CREAM)
		shade.position = Vector3(0, 1.98, 2)
		house.add_child(shade)
	var pennant := hanging_banner(JADE, 0.82, 0.53)
	pennant.position = Vector3(-1.21, 1.81, 2.07) if village else Vector3(-1.16, 1.68, 2.8)
	house.add_child(pennant)
	w.place(house, center, cfg["rot"])


static func fruit_stall(village: bool, preview := false) -> Node3D:
	var root := market_stall(FESTIVE[0], CREAM, 3 if village else 0)
	if preview:
		_scenery(root)
	var pennant := hanging_banner(JADE, 0.63, 0.41)
	pennant.position = Vector3(-1.15, 1.82, 0.555)
	root.add_child(pennant)
	var tray := fruit_tray()
	tray.position = Vector3(-1.6, 0.5, 0.1)
	tray.rotation_degrees.y = 18
	root.add_child(tray)
	return root


## 薄木盤的兩道青漆箍與攤旗同色，放在攤側的貨箱上。
static func fruit_tray() -> Node3D:
	var root := Node3D.new()
	var oak := _wood(Color("#cb9650"))
	Build.box(root, Vector3(0.53, 0.065, 0.43), Vector3(0, 0.0325, 0), oak)
	for side: int in [-1, 1]:
		Build.box(root, Vector3(0.53, 0.083, 0.032), Vector3(0, 0.104, side * 0.201), oak)
		Build.box(root, Vector3(0.035, 0.112, 0.38), Vector3(side * 0.25, 0.118, 0), oak)
		Build.box(root, Vector3(0.042, 0.145, 0.44), Vector3(side * 0.169, 0.075, 0), paint(JADE))
	for i in 6:
		var p := Vector3((i % 3 - 1) * 0.151, 0.144, -0.081 if i < 3 else 0.081)
		Build.box(root, Vector3(0.135, 0.155, 0.14), p, paint(FESTIVE[0 if i % 3 else 1]))
		Build.box(root, Vector3(0.067, 0.037, 0.053), p + Vector3(0.026, 0.088, 0), paint(Color("#80aa42")), Vector3(0, 0, 21))
	return root
