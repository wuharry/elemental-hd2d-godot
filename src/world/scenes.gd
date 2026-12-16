class_name Scenes
extends RefCounted
## 場景清單。新增場景：在 src/world/scenes/ 加一個 <id>_scene.gd（繼承 SceneDef），再把 id 加進 LIST。
## 加完照 BLUEPRINT 第 8 節做，並跑 tests/style_test.gd：它會把 LIST 裡每個場景建出來，逐條檢查美術硬規則。

## 前七個是冒險主線，後面是沿河環線。
const LIST := ["village", "forest", "frost_pass", "snow", "cavern_entry", "dungeon", "lava_mine", "market", "plaza", "falls"]


static func make(id: String, season: String = "summer", routes: WorldRoutes = null) -> SceneDef:
	var script: Script = load("res://src/world/scenes/%s_scene.gd" % id)
	var def: SceneDef = script.new()
	if def.supports_seasons and SceneDef.SEASONS.has(season):
		def.apply_season(season)
	def.apply_routes(routes)
	return def


static func next_id(id: String) -> String:
	return LIST[(LIST.find(id) + 1) % LIST.size()]
