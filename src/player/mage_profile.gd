class_name MageProfile
extends RefCounted
## 角色和世界時鐘一起寫入。舊版第 4 版存檔沒有時鐘欄位，沿用夏季晴天正午。

const WorldClock := preload("res://src/world/world_clock.gd")
const PATH := "user://mage_profile.json"
const VERSION := 4
const MAGE := "mage"
const SHADOW := "shadow"
const MAX_BYTES := 131072


static func restore(player: Player, path: String = PATH, clock: WorldClock = null) -> bool:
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
	if not data is Dictionary:
		return false
	var version: Variant = data.get("version")
	if not (version is int or version is float):
		return false
	if version != 1 and version != 2 and version != 3 and version != VERSION:
		return false
	# 第 4 版必有已確認的職業，缺漏或未知值不可當成新角色覆寫。
	var job: Variant = data.get("job") if version == VERSION else null
	if version == VERSION and (not job is String or job not in [MAGE, SHADOW]):
		return false
	var knowledge: Variant = data.get("knowledge", {})
	if not knowledge is Dictionary or not player.knowledge.import_data(knowledge):
		return false
	var hold: Variant = data.get("shield_hold_seconds", 1.5)
	if hold is float or hold is int:
		player.shield_hold_seconds = float(hold)
	# 舊檔沿用 B 版。未知的部位 ID 只回退該格，不捨棄已學法術。
	player.routes.restore(data.get("routes") if version >= 3 else null)
	var outfit: Variant = data.get("outfit") if version >= 2 else null
	if not player.equip_outfit(outfit if outfit is Dictionary else {}):
		return false
	player.restore_job(version == VERSION and job == SHADOW, version == VERSION)
	player.kit.restore(data.get("belt") if player.physical_enabled else null)
	if clock and data.has("world_clock") and not clock.restore(data.world_clock):
		return false
	return true


## 影武者的新手裝只給全新角色。舊版玩家即使穿著初始法袍也保留自己的穿搭。
static func shadow_outfit(player: Player, path: String) -> Dictionary:
	return player.outfit if FileAccess.file_exists(path) else Player.PaperDoll.SHADOW_DEFAULT


static func choose_job(player: Player, physical: bool, path: String = PATH, clock: WorldClock = null) -> Error:
	if player.job_locked:
		return ERR_ALREADY_IN_USE
	var outfit := shadow_outfit(player, path) if physical else player.outfit
	if Player.WARDROBE.textures(outfit).is_empty():
		return ERR_INVALID_DATA
	var error := _write(player, path, physical, outfit, clock)
	if error == OK:
		player.equip_outfit(outfit)
		player.restore_job(physical, true)
	return error


static func save(player: Player, path: String = PATH, clock: WorldClock = null) -> Error:
	return _write(player, path, player.physical_enabled, player.outfit, clock)


static func _write(player: Player, path: String, physical: bool, outfit: Dictionary, clock: WorldClock) -> Error:
	var data := {
		"version": VERSION, "job": SHADOW if physical else MAGE,
		"routes": player.routes.export_data(), "outfit": outfit,
		"shield_hold_seconds": player.shield_hold_seconds, "knowledge": player.knowledge.export_data(),
	}
	if physical:
		data["belt"] = player.kit.export_data()
	if clock:
		data["world_clock"] = clock.export_data()
	var encoded := JSON.stringify(data, "\t", true, true)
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
