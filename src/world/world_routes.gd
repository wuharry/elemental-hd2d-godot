class_name WorldRoutes
extends RefCounted
## 每個存檔一份：保存《黑魂 1》式從深處單向開通的跨區立體捷徑，以及《惡魔靈魂》式星環主殿拱心石碑共鳴進度。
const SLUICE := "sluice"
const LIFT := "lift"
const GORGE_WINCH := "gorge_winch"
const CRYPT_GRATE := "crypt_grate"
const ABYSS_LIFT := "abyss_lift"

const ARCH_FOREST := "arch_forest"
const ARCH_BELFRY := "arch_belfry"
const ARCH_CRYPT := "arch_crypt"
const ARCH_FOUNDRY := "arch_foundry"

## 第一站為深處解鎖端，第二站只能在開通後雙向通行。
const LINKS := {
	SLUICE: ["cavern_entry", "falls"],
	LIFT: ["dungeon", "plaza"],
	GORGE_WINCH: ["frost_belfry", "wind_gorge"],
	CRYPT_GRATE: ["sunken_crypt", "root_hollow"],
	ABYSS_LIFT: ["ash_foundry", "astral_nexus"],
}
const HOISTS := [LIFT, GORGE_WINCH, ABYSS_LIFT]
const UPPER_ENDS := ["plaza", "cavern_entry", "frost_belfry", "root_hollow", "astral_nexus"]

## 主殿四座元素拱心石碑（Archstones）→ 對應遠征領域界碑所在場景。
const ARCHSTONES := {
	ARCH_FOREST: "forest",
	ARCH_BELFRY: "frost_belfry",
	ARCH_CRYPT: "sunken_crypt",
	ARCH_FOUNDRY: "ash_foundry",
}
const ARCH_CLUES := {
	ARCH_FOREST: "碑文微鳴：翠林祭壇北側的星門古道有水霧共鳴",
	ARCH_BELFRY: "碑文沉睡於霜林北崖之上的斷鐘高塔",
	ARCH_CRYPT: "碑文沉睡於地下聖堂西翼深處的沉水根墓",
	ARCH_FOUNDRY: "碑文沉睡於熔岩礦坑紅符文門後的灰燼熔爐",
}

var _open: Dictionary[String, bool] = {}


func is_open(key: String) -> bool:
	return _open.has(key)


func unlock(key: String, scene: String) -> bool:
	if not LINKS.has(key) or LINKS[key][0] != scene or is_open(key):
		return false
	_open[key] = true
	return true


func attune(key: String, scene: String) -> bool:
	if not ARCHSTONES.has(key) or ARCHSTONES[key] != scene or is_open(key):
		return false
	_open[key] = true
	return true


static func arch_for_scene(scene_id: String) -> String:
	for key: String in ARCHSTONES:
		if ARCHSTONES[key] == scene_id:
			return key
	return ""


func export_data() -> Dictionary:
	return _open.duplicate()


func restore(data: Variant) -> void:
	_open.clear()
	if data is Dictionary:
		for key: String in LINKS:
			if data.get(key) is bool and data[key]:
				_open[key] = true
		for key: String in ARCHSTONES:
			if data.get(key) is bool and data[key]:
				_open[key] = true
