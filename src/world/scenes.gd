class_name Scenes
extends RefCounted
## 場景清單。新增場景：在 src/world/scenes/ 加一個 <id>_scene.gd（繼承 SceneDef），再把 id 加進 LIST。
## 加完照 BLUEPRINT 第 8 節做，並跑 tests/style_test.gd：它會把 LIST 裡每個場景建出來，逐條檢查美術硬規則。

## 前七個是冒險主線，接著是星環楔石主殿與三張跨區閉環戰區，後面是環線、鎮內支線與職業據點。
const LIST := [
	"village", "forest", "frost_pass", "snow", "cavern_entry", "dungeon", "lava_mine",
	"astral_nexus", "frost_belfry", "sunken_crypt", "ash_foundry",
	"market", "plaza", "falls", "sewer", "workshop", "shadow_court",
	"dye_quay", "wind_gorge", "root_hollow",
	"storm_terrace", "prism_vault",
	"tavern", "tailor", "apothecary", "bakery", "dyeworks", "clocktower",
] + SceneDef.GUEST_ROOMS


## 提示、場景載入和入口造景共用同一個職業判斷。
static func hideout(physical: bool) -> String:
	return "shadow_court" if physical else "workshop"


static func can_enter(id: String, physical: bool) -> bool:
	return id in LIST and id != hideout(not physical)


static func make(id: String, season: String = "summer", routes: WorldRoutes = null) -> SceneDef:
	var script: Script = load("res://src/world/scenes/%s_scene.gd" % id)
	var def: SceneDef = script.new()
	def.world_season = season if season in SceneDef.SEASONS else "summer"
	if def.supports_seasons and SceneDef.SEASONS.has(season):
		def.apply_season(season)
	def.apply_routes(routes)
	def.prepare_terrain()
	return def


static func next_id(id: String) -> String:
	return LIST[(LIST.find(id) + 1) % LIST.size()]
