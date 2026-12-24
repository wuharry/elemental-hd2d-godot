class_name CombatState
extends RefCounted
## 生命、已定元素狀態連鎖與元素護盾（純邏輯，不認識場景、佇列或呈現節點）。
## 已定規則涵蓋：
## - 土盾（石甲）雙條件維持（固定秒數＋不可回復之護甲血量，80% 減傷，遇水弱點快速消融並化為泥濘）
## - Helldivers 2 單槽分級燃燒（普通燃燒 burning vs 強燃燒 heavy_burning，高蓋低、同級只刷新時間不疊層）
## - 潮濕凍結、自然解凍同步清潮濕、受重土碎冰高傷（shattered）
## - 泥濘（mud：具潮濕導電判定＋緩速）遇火烤硬為石化（petrified：陶岩殼高減傷、重土破殼、遇水軟化、玩家連按掙扎）
## - 雷電麻痺（paralyzed：短硬直＋同目標防連控冷卻）

signal changed

const PROTOTYPE_BALANCE := {
	"wet_seconds": 4.0,
	"burning_seconds": 4.0,
	"burning_dps": 3.0,
	"heavy_burning_seconds": 4.5,
	"heavy_burning_dps": 6.0,
	"poisoned_seconds": 5.0,
	"poisoned_dps": 2.0,
	"frozen_seconds": 2.4,
	"mud_seconds": 4.5,
	"petrified_seconds": 5.0,
	"paralyzed_seconds": 0.55,
	"paralyze_cooldown": 1.8,
	"wet_lightning_multiplier": 1.5,
	"stone_armor_hp": 48.0,
	"stone_armor_damage_ratio": 0.20,
	"shatter_bonus": 18.0,
	"crust_shatter_bonus": 22.0,
}

const PROTOTYPE_SHIELD_CLEANSES := {
	Elements.Type.WATER: ["burning", "heavy_burning"],
	Elements.Type.FIRE: ["frozen"],
	Elements.Type.LIGHTNING: ["wet"],
	Elements.Type.ICE: ["burning", "heavy_burning"],
	Elements.Type.EARTH: [],
	Elements.Type.ARCANE: [],
	Elements.Type.LIFE: ["poisoned"],
}

var undead := false
var ignition_threshold := 1
var _heat_hits := 0
var _life_followups: Array[float] = []
var _regeneration := 0.0
var max_health := 100.0
var health := 100.0
var statuses: Dictionary = {}
var shield_element := -1
var shield_remaining := 0.0
var shield_duration := 5.0
## 土盾（石甲）專屬護盾血量；不可治療回復，只能重新開啟石甲重置（rules.md 第 4 節）。
var shield_hp := 0.0
var shield_max_hp := 0.0
var is_concealed := false:
	set(value):
		if is_concealed == value:
			return
		is_concealed = value
		changed.emit()

var _burning_element: int = Elements.Type.FIRE
var _paralyze_cd := 0.0
var _freeze_progress := 0.0
var _cryo_interval := 0.0
var _petrify_struggled := 0.0


func reset() -> void:
	health = max_health
	statuses.clear()
	_heat_hits = 0
	_life_followups.clear()
	_regeneration = 0.0
	shield_element = -1
	shield_remaining = 0.0
	shield_hp = 0.0
	shield_max_hp = 0.0
	_burning_element = Elements.Type.FIRE
	_paralyze_cd = 0.0
	_clear_frost()
	_petrify_struggled = 0.0
	is_concealed = false
	changed.emit()


func is_regenerating() -> bool:
	return _regeneration > 0.0


func has_status(status: String) -> bool:
	return _status_seconds(status) > 0.0


## 潮濕與泥濘皆視為帶水導電體（擴大雙圈連鎖並吃滿 1.5 倍雷傷）。
func is_wet_conductive() -> bool:
	return has_status("wet") or has_status("mud")


func is_immobilized() -> bool:
	return has_status("frozen") or has_status("rooted") or has_status("petrified") or has_status("paralyzed") or has_status("sleep")


func activate_shield(element: int) -> bool:
	if not Elements.INFO.has(element) or not Elements.is_base(element):
		return false
	if not is_finite(shield_duration) or shield_duration <= 0.0:
		return false
	var previous_statuses := statuses.duplicate(true)
	var previous_element := shield_element
	var previous_remaining := shield_remaining
	var previous_hp := shield_hp
	shield_element = element
	shield_remaining = shield_duration
	if element == Elements.Type.EARTH:
		shield_max_hp = float(PROTOTYPE_BALANCE["stone_armor_hp"])
		shield_hp = shield_max_hp
	else:
		shield_max_hp = 0.0
		shield_hp = 0.0
	if element == Elements.Type.FIRE and has_status("frozen"):
		statuses.erase("wet")
		_clear_frost()
	for status: String in PROTOTYPE_SHIELD_CLEANSES.get(element, []):
		statuses.erase(status)
	if previous_element != shield_element or previous_remaining != shield_remaining \
			or previous_hp != shield_hp or previous_statuses != statuses:
		changed.emit()
	return true


## 麻痺短硬直：同一目標具防連控短冷卻（spell_table.md S4）。
func try_paralyze(duration: float = -1.0) -> bool:
	if _paralyze_cd > 0.0 or _shield_blocks(Elements.Type.LIGHTNING) or has_status("petrified"):
		return false
	var sec := duration if duration > 0.0 else float(PROTOTYPE_BALANCE["paralyzed_seconds"])
	statuses["paralyzed"] = maxf(_status_seconds("paralyzed"), sec)
	statuses["slow"] = maxf(_status_seconds("slow"), sec + 0.6)
	_paralyze_cd = float(PROTOTYPE_BALANCE["paralyze_cooldown"])
	changed.emit()
	return true


## 強燃燒直接覆蓋普通燃燒；普通燃燒永不降級強燃燒（Helldivers 2 單一燃燒槽）。
func upgrade_burn(source_element: int = Elements.Type.FIRE) -> bool:
	if _shield_blocks(source_element) or is_wet_conductive() or has_status("frozen"):
		return false
	statuses.erase("burning")
	statuses["heavy_burning"] = float(PROTOTYPE_BALANCE["heavy_burning_seconds"])
	_burning_element = source_element
	changed.emit()
	return true


## 玩家被石化時連按掙扎，最多縮短約 1.4 秒（怪物不呼叫此函式，完整包覆 5 秒）。
func struggle_petrify(step: float = 0.14) -> bool:
	if not has_status("petrified") or _petrify_struggled >= 1.4:
		return false
	var shave := minf(step, 1.4 - _petrify_struggled)
	_petrify_struggled += shave
	var rem := _status_seconds("petrified") - shave
	if rem <= 0.0:
		statuses.erase("petrified")
	else:
		statuses["petrified"] = rem
	changed.emit()
	return true


## 破盾型攻擊（如 D14 碎石射線）對石甲造成額外削甲。
func damage_stone_armor(amount: float, from_water: bool = false) -> bool:
	if shield_element != Elements.Type.EARTH or shield_remaining <= 0.0 or shield_hp <= 0.0 or amount <= 0.0:
		return false
	shield_hp = maxf(0.0, shield_hp - amount)
	if shield_hp <= 0.0:
		shield_remaining = 0.0
		shield_element = -1
		shield_max_hp = 0.0
		if from_water:
			statuses["mud"] = float(PROTOTYPE_BALANCE["mud_seconds"])
			statuses["wet"] = float(PROTOTYPE_BALANCE["wet_seconds"])
		changed.emit()
		return true
	changed.emit()
	return false


## 生命射線每次命中保留第二段，額外回血只刷新一份，受到傷害即停。
func sustain_life_ray() -> void:
	if health > 0.0 and not undead:
		_life_followups.append(0.5)
		_regeneration = 2.0


func _tick_healing(delta: float) -> void:
	if _regeneration <= 0 and _life_followups.is_empty():
		return
	if health <= 0 or undead:
		_life_followups.clear()
		_regeneration = 0.0
		return
	var heal := minf(_regeneration, delta)
	_regeneration = maxf(0.0, _regeneration - delta)
	for i in range(_life_followups.size() - 1, -1, -1):
		_life_followups[i] -= delta
		if _life_followups[i] <= 0.000001:
			heal += 5.0
			_life_followups.remove_at(i)
	health = minf(max_health, health + heal)


func _clear_frost() -> void:
	_freeze_progress = 0.0
	_cryo_interval = 0.0


func _chill(elements: Array[int], reactions: PackedStringArray) -> void:
	if has_status("frozen"):
		return
	statuses["slow"] = maxf(2.5, _status_seconds("slow"))
	if not is_wet_conductive():
		_clear_frost()
		return
	# D07 每擊半條，D10 每秒最多半條。單冰及其餘冰傷一擊凍結。
	var hail := elements.size() == 2 and elements.has(Elements.Type.EARTH)
	var cryo := elements.size() == 2 and elements.has(Elements.Type.ARCANE)
	if cryo:
		if _cryo_interval > 0.000001:
			return
		_cryo_interval = 1.0
	_freeze_progress += 0.5 if hail or cryo else 1.0
	if _freeze_progress >= 1.0:
		_clear_frost()
		statuses["frozen"] = PROTOTYPE_BALANCE["frozen_seconds"]
		reactions.append("frozen")


func tick(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	_cryo_interval = maxf(0.0, _cryo_interval - delta)
	_paralyze_cd = maxf(0.0, _paralyze_cd - delta)
	var previous_statuses := statuses.duplicate(true)
	var previous_health := health
	var previous_element := shield_element
	var previous_remaining := shield_remaining
	if is_wet_conductive():
		statuses.erase("burning")
		statuses.erase("heavy_burning")
	# 單槽燃燒：強燃燒存在時只跳強燃燒，絕不雙重疊跳。
	var dot_damage := 0.0
	if has_status("heavy_burning"):
		statuses.erase("burning")
		var hburn_time := minf(delta, _status_seconds("heavy_burning"))
		if _shield_blocks(_burning_element):
			hburn_time = maxf(0.0, hburn_time - minf(delta, shield_remaining))
		dot_damage += hburn_time * float(PROTOTYPE_BALANCE["heavy_burning_dps"])
	else:
		var burning_time := minf(delta, _status_seconds("burning"))
		if _shield_blocks(_burning_element):
			burning_time = maxf(0.0, burning_time - minf(delta, shield_remaining))
		dot_damage += burning_time * float(PROTOTYPE_BALANCE["burning_dps"])
	var poison_time := minf(delta, _status_seconds("poisoned"))
	dot_damage += poison_time * float(PROTOTYPE_BALANCE["poisoned_dps"])
	dot_damage += minf(delta, _status_seconds("bleeding")) * 2.0
	if dot_damage > 0.0:
		_regeneration = 0.0
		statuses.erase("sleep")
	health = maxf(0.0, health - dot_damage)
	_tick_healing(delta)

	var was_frozen := has_status("frozen")
	for key: Variant in statuses.keys():
		var remaining := _status_seconds(key) - delta
		if remaining <= 0.0:
			statuses.erase(key)
		else:
			statuses[key] = remaining
	# 自然解凍時一併移除潮濕狀態，防止單冰無限連凍（spell_table.md S2）。
	if was_frozen and not has_status("frozen"):
		statuses.erase("wet")

	if not is_wet_conductive():
		_clear_frost()

	if is_finite(shield_remaining) and shield_remaining > 0.0:
		shield_remaining = maxf(0.0, shield_remaining - delta)
	else:
		shield_remaining = 0.0
	if shield_remaining == 0.0:
		shield_element = -1
		shield_hp = 0.0
		shield_max_hp = 0.0
	if previous_health != health or previous_statuses != statuses \
			or previous_element != shield_element or previous_remaining != shield_remaining:
		changed.emit()


func has_stone_armor() -> bool:
	return shield_element == Elements.Type.EARTH and shield_remaining > 0.0 and shield_hp > 0.0


## 物理傷害不帶元素，不會觸發重土碎冰、融甲或替法術增加熟練。
func apply_physical(damage: float) -> float:
	if health <= 0.0 or not is_finite(damage) or damage <= 0.0:
		return 0.0
	var dealt := _take_damage(damage, PackedStringArray())
	changed.emit()
	return dealt


func _take_damage(raw_damage: float, reactions: PackedStringArray) -> float:
	# 石化陶殼提供 60% 減傷（雙面刃硬控）。
	if has_status("petrified") and not reactions.has("crust_shattered"):
		raw_damage *= 0.40

	# 石甲在場時減免 80% 傷害並扣除護盾血量；護盾血量歸零即提前碎甲。
	if has_stone_armor() and raw_damage > 0.0:
		var absorbed := raw_damage * (1.0 - float(PROTOTYPE_BALANCE["stone_armor_damage_ratio"]))
		raw_damage *= float(PROTOTYPE_BALANCE["stone_armor_damage_ratio"])
		if damage_stone_armor(absorbed, false):
			reactions.append("armor_broken")

	var actual_damage := minf(maxf(health, 0.0), raw_damage)
	if actual_damage > 0:
		_regeneration = 0.0
	health = maxf(0.0, health - actual_damage)
	return actual_damage


## 傷害依顆數分攤；一顆融合元素仍是一顆，不還原成兩份原料。
func apply(elements: Array[int], damage: float, stone_bonus := 0.0) -> Dictionary:
	var result := {"damage": 0.0, "blocked": false, "reaction": "", "healed": 0.0}
	if elements.is_empty() or elements.size() > 4 or not is_finite(damage) or damage < 0.0 \
			or not is_finite(stone_bonus) or stone_bonus < 0.0 or stone_bonus > damage:
		result["reaction"] = "invalid"
		return result
	for element: int in elements:
		if not Elements.INFO.has(element):
			result["reaction"] = "invalid"
			return result

	var active: Dictionary = {}
	var active_count := 0
	for element: int in elements:
		if _shield_blocks(element):
			result["blocked"] = true
			continue
		active[element] = int(active.get(element, 0)) + 1
		active_count += 1
	var reactions := PackedStringArray()
	if result["blocked"]:
		reactions.append("blocked")
	if active.is_empty() and stone_bonus == 0.0:
		result["reaction"] = "+".join(reactions)
		return result

	var previous_statuses := statuses.duplicate(true)
	var previous_health := health
	var previous_burning_element := _burning_element
	var had_frozen := has_status("frozen")
	var had_mud := has_status("mud")
	var had_petrified := has_status("petrified")

	var has_water := active.has(Elements.Type.WATER)
	var has_ice := active.has(Elements.Type.ICE)
	var has_earth := active.has(Elements.Type.EARTH)
	var has_heat := active.has(Elements.Type.FIRE) or active.has(Elements.Type.LAVA)
	# 蓄力增傷屬於石塊物傷，元素盾只攔截對應的基礎份額。
	var portion := (damage - stone_bonus) / float(elements.size())

	# 石甲弱點：遇水迅速消融護甲血量，破甲瞬間坍塌成「泥濘」（rules.md 第 4 節）。
	if has_stone_armor() and has_water:
		var water_erosion := maxf(24.0, portion * float(active[Elements.Type.WATER]) * 2.4)
		if damage_stone_armor(water_erosion, true):
			had_mud = true
			reactions.append("armor_melted")

	var bonus_damage := stone_bonus

	# 脆冰受重土撞擊 → 碎冰高傷並立即解凍（rules.md 第 7 節）。
	if had_frozen and has_earth and not has_water:
		statuses.erase("frozen")
		statuses.erase("wet")
		had_frozen = false
		bonus_damage += float(PROTOTYPE_BALANCE["shatter_bonus"])
		reactions.append("shattered")

	# 石化陶岩殼：重土震碎高傷；遇水軟化縮短時間。
	if had_petrified:
		if has_earth and not has_water:
			statuses.erase("petrified")
			had_petrified = false
			bonus_damage += float(PROTOTYPE_BALANCE["crust_shatter_bonus"])
			reactions.append("crust_shattered")
		elif has_water:
			var rem := _status_seconds("petrified") - 2.2
			if rem <= 0.0:
				statuses.erase("petrified")
				had_petrified = false
			else:
				statuses["petrified"] = rem
			reactions.append("softened")

	# 先收完整成分，再按固定反應順序結算；交換輸入順序不改變結果。
	if has_water:
		statuses["wet"] = PROTOTYPE_BALANCE["wet_seconds"]
		reactions.append("wet")
		if has_earth:
			statuses["mud"] = PROTOTYPE_BALANCE["mud_seconds"]
			had_mud = true
			reactions.append("mud")
	if has_water or has_ice:
		_heat_hits = 0
		var put_out := statuses.erase("burning")
		put_out = statuses.erase("heavy_burning") or put_out
		if put_out:
			reactions.append("extinguished")
	var dried := has_heat and not has_water and (is_wet_conductive() or has_status("frozen"))
	if has_heat:
		_clear_frost()
		if statuses.erase("frozen"):
			reactions.append("melted")
		if dried:
			statuses.erase("wet")

	# 泥濘遇火 → 烤硬石化（陶岩殼 5 秒）。
	var petrified_now := false
	if has_heat and had_mud:
		statuses.erase("mud")
		statuses.erase("wet")
		statuses.erase("burning")
		statuses.erase("heavy_burning")
		statuses["petrified"] = PROTOTYPE_BALANCE["petrified_seconds"]
		_petrify_struggled = 0.0
		petrified_now = true
		reactions.append("petrified")

	if not petrified_now and has_ice and not has_heat:
		_chill(elements, reactions)
	if not petrified_now and has_heat and not has_water and not has_ice and not dried:
		_heat_hits += 1
		if _heat_hits >= ignition_threshold or has_status("burning") or has_status("heavy_burning"):
			_heat_hits = 0
			if has_status("heavy_burning"):
				statuses["heavy_burning"] = PROTOTYPE_BALANCE["heavy_burning_seconds"]
			else:
				statuses["burning"] = PROTOTYPE_BALANCE["burning_seconds"]
				_burning_element = Elements.Type.LAVA if active.has(Elements.Type.LAVA) else Elements.Type.FIRE
			reactions.append("burning")
	if active.has(Elements.Type.POISON):
		statuses["poisoned"] = PROTOTYPE_BALANCE["poisoned_seconds"]
		reactions.append("poisoned")

	var life_count: int = 0 if undead else active.get(Elements.Type.LIFE, 0)
	var raw_damage := portion * float(active_count - life_count) + bonus_damage
	if active.has(Elements.Type.LIGHTNING) and is_wet_conductive():
		raw_damage += portion * int(active[Elements.Type.LIGHTNING]) * (float(PROTOTYPE_BALANCE["wet_lightning_multiplier"]) - 1.0)
		reactions.append("electrified")

	var actual_damage := _take_damage(raw_damage, reactions)
	var healing := portion * float(life_count)
	if life_count > 0 and elements.size() == 2 and has_water:
		healing = 2.0
	var actual_healing := minf(maxf(0.0, max_health - health), healing) if health > 0 else 0.0
	health += actual_healing
	if actual_healing > 0.0:
		reactions.append("healed")
	result["damage"] = actual_damage
	result["healed"] = actual_healing
	result["reaction"] = "+".join(reactions)
	if previous_health != health or previous_statuses != statuses or previous_burning_element != _burning_element:
		changed.emit()
	return result


## runtime 只在真正受有效雨量曝露時呼叫；室內與晴天不可呼叫。
func rain_exposure(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0 or _shield_blocks(Elements.Type.WATER):
		return
	var previous_statuses := statuses.duplicate(true)
	_heat_hits = 0
	statuses["wet"] = PROTOTYPE_BALANCE["wet_seconds"]
	statuses.erase("burning")
	statuses.erase("heavy_burning")
	if shield_element == Elements.Type.EARTH and shield_remaining > 0.0 and shield_hp > 0.0:
		damage_stone_armor(delta * 10.0, true)
	if previous_statuses != statuses:
		changed.emit()


func _shield_blocks(element: int) -> bool:
	return is_finite(shield_remaining) and shield_remaining > 0.0 and shield_element == element


func _status_seconds(status: Variant) -> float:
	var value: Variant = statuses.get(status, 0.0)
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		return 0.0
	var seconds := float(value)
	return seconds if is_finite(seconds) and seconds > 0.0 else 0.0
