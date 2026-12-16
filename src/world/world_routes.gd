class_name WorldRoutes
extends RefCounted
## 每個存檔一份。第一站有機關，第二站只能在開通後使用。
const SLUICE := "sluice"
const LIFT := "lift"
const LINKS := {SLUICE: ["cavern_entry", "falls"], LIFT: ["dungeon", "plaza"]}

var _open: Dictionary[String, bool] = {}


func is_open(key: String) -> bool:
	return _open.has(key)


func unlock(key: String, scene: String) -> bool:
	if not LINKS.has(key) or LINKS[key][0] != scene or is_open(key):
		return false
	_open[key] = true
	return true


func export_data() -> Dictionary:
	return _open.duplicate()


func restore(data: Variant) -> void:
	_open.clear()
	if data is Dictionary:
		for key: String in LINKS:
			if data.get(key) is bool and data[key]:
				_open[key] = true
