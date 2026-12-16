class_name MageProfile
extends RefCounted
## 儲存法術知識、工坊綁定、輸入設定、外觀 ID 與捷徑；測試及截圖不使用玩家存檔。

const PATH := "user://mage_profile.json"
const VERSION := 3
const MAX_BYTES := 131072


static func restore(player: Player, path: String = PATH) -> bool:
	if not FileAccess.file_exists(path):
		return true
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		return false
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return false
	var data: Variant = parser.data
	# JSON 數字會以 float 載入。Array.has 嚴格比對型別，這裡用數值比較。
	if not data is Dictionary or (data.get("version") != 1 and data.get("version") != 2 and data.get("version") != VERSION):
		return false
	var knowledge: Variant = data.get("knowledge", {})
	if not knowledge is Dictionary or not player.knowledge.import_data(knowledge):
		return false
	var hold: Variant = data.get("shield_hold_seconds", 1.5)
	if hold is float or hold is int:
		player.shield_hold_seconds = float(hold)
	# 舊檔沿用 B 版。未知的部位 ID 只回退該格，不捨棄已學法術。
	player.routes.restore(data.get("routes") if data.version == VERSION else null)
	var outfit: Variant = data.get("outfit") if data.version != 1 else null
	return player.equip_outfit(outfit if outfit is Dictionary else {})


static func save(player: Player, path: String = PATH) -> Error:
	var data := {"version": VERSION, "routes": player.routes.export_data(), "outfit": player.outfit, "shield_hold_seconds": player.shield_hold_seconds,
		"knowledge": player.knowledge.export_data()}
	var encoded := JSON.stringify(data, "\t")
	if encoded.to_utf8_buffer().size() > MAX_BYTES:
		return ERR_OUT_OF_MEMORY
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(encoded)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))
