class_name SpellRules
extends RefCounted
## 法術身分以原子元素及數量決定；融合產物永不在此展開成材料。
## 涵蓋 19 種原子元素型態、已定 D01–D21 雙元素普通組合、T01–T06 三元素組合及秘法「射線優先」（S6）。

const CAPACITY := 4
const ORDINARY_PREFIX := "ordinary:"
const PROTOTYPE := {"damage_per_token": 12.0, "radius": 0.55, "duration": 4.0}
## 同一種元素的第 1–4 顆各算幾成威力。疊單一元素仍有用，但不再勝過混搭與連鎖（試玩值）。
const REPEAT_POWER: Array[float] = [1.0, 1.0, 0.7, 0.5]
const NAMED := {
	"rain": {"name": "降雨", "recipe": [Elements.Type.MIST, Elements.Type.WATER, Elements.Type.WATER],
		"kind": "rain", "damage": 0.0, "range": 0.0, "radius": 10.0, "duration": 30.0},
}

# 從施法者量到首次命中或落點。作用半徑、導電雙圈和召喚物自身的索敵距離獨立。
const SELF := 0.0
const CONE_HALF_ANGLE := 0.38
const NEAR := 5.0
const MID := 8.0
const FAR := 12.0
const REACH := {
	"cone": NEAR, "mines": MID, "pulse": NEAR, "structure": NEAR, "turret_summon": NEAR,
	"beam": MID, "zone": MID, "geyser_bolt": MID, "projectile": FAR, "burst": FAR,
}
const ATOMIC_CASTS := {
	Elements.Type.WATER: {"cast_type": "cone", "radius": 0.55, "duration": 4.0},
	Elements.Type.FIRE: {"cast_type": "cone", "radius": 0.55, "duration": 4.0},
	Elements.Type.LIGHTNING: {"cast_type": "beam", "radius": 0.55, "duration": 4.0},
	Elements.Type.ICE: {"cast_type": "projectile", "radius": 0.55, "duration": 4.0},
	Elements.Type.EARTH: {"cast_type": "projectile", "radius": 0.55, "duration": 4.0},
	Elements.Type.ARCANE: {"cast_type": "beam", "radius": 0.55, "duration": 4.0},
	Elements.Type.LIFE: {"cast_type": "beam", "radius": 1.35, "duration": 4.0},
	Elements.Type.STEAM: {"cast_type": "cone", "radius": 0.55, "duration": 4.0},
	Elements.Type.MIST: {"cast_type": "zone", "radius": 2.4, "duration": 6.0},
	Elements.Type.WOOD: {"cast_type": "structure", "radius": 1.8, "duration": 12.0},
	Elements.Type.POISON: {"cast_type": "zone", "radius": 1.5, "duration": 5.5},
	Elements.Type.LAVA: {"cast_type": "zone", "radius": 1.5, "duration": 6.0},
	Elements.Type.PLASMA: {"cast_type": "beam", "radius": 0.55, "duration": 4.0},
	Elements.Type.CRYSTAL: {"cast_type": "structure", "radius": 1.8, "duration": 12.0},
	Elements.Type.SUPERCONDUCT: {"cast_type": "zone", "radius": 1.8, "duration": 5.5},
	Elements.Type.METAL: {"cast_type": "structure", "radius": 1.8, "duration": 12.0},
	Elements.Type.LIGHT: {"cast_type": "beam", "radius": 0.55, "duration": 4.0},
	Elements.Type.MAGNETISM: {"cast_type": "pulse", "radius": 3.5, "duration": 4.0},
	Elements.Type.MAGIC_CRYSTAL: {"cast_type": "structure", "radius": 1.8, "duration": 12.0},
}

## 已定雙元素（D01–D21）與 Harvey 填定三元素（T01–T06）普通組招表（鍵為排序去重之基礎元素 ID）。
## WATER=0, FIRE=1, LIGHTNING=2, ICE=3, EARTH=5, ARCANE=6, LIFE=7
const ORDINARY_COMBOS := {
	"0:3": {"name": "連射冰錐", "cast_type": "burst", "combo_style": "ice_trail", "dominant": Elements.Type.ICE},
	"0:5": {"name": "泥漿噴射", "cast_type": "cone", "combo_style": "mud_spray", "dominant": Elements.Type.EARTH},
	"0:2": {"name": "靜電水球", "cast_type": "projectile", "combo_style": "voltaic_orb", "dominant": Elements.Type.LIGHTNING, "damage_mult": 1.35},
	"0:1": {"name": "溫差雙連彈", "cast_type": "burst", "combo_style": "thermal_volley", "dominant": Elements.Type.FIRE},
	"0:6": {"name": "高壓水束", "cast_type": "beam", "combo_style": "hydro_beam", "dominant": Elements.Type.WATER},
	"0:7": {"name": "活水療束", "cast_type": "beam", "combo_style": "vitality_jet", "dominant": Elements.Type.WATER},
	"3:5": {"name": "冰雹", "cast_type": "projectile", "combo_style": "hail_boulder", "dominant": Elements.Type.ICE, "damage_mult": 1.25},
	"2:3": {"name": "雷霜領域", "cast_type": "zone", "combo_style": "voltaic_frost", "dominant": Elements.Type.ICE, "radius": 1.75, "duration": 5.0},
	"1:3": {"name": "白焰霜箭", "cast_type": "projectile", "combo_style": "frostburn_arrow", "dominant": Elements.Type.ICE},
	"3:6": {"name": "極寒光束", "cast_type": "beam", "combo_style": "cryo_beam", "dominant": Elements.Type.ICE},
	"3:7": {"name": "凝霜療束", "cast_type": "beam", "combo_style": "cryo_mend", "dominant": Elements.Type.ICE},
	"2:5": {"name": "雷弧地雷", "cast_type": "mines", "combo_style": "arc_mines", "dominant": Elements.Type.LIGHTNING},
	"1:5": {"name": "熾焰地雷", "cast_type": "mines", "combo_style": "flare_mines", "dominant": Elements.Type.FIRE},
	"5:6": {"name": "碎石射線", "cast_type": "beam", "combo_style": "gravel_beam", "dominant": Elements.Type.EARTH},
	"5:7": {"name": "治癒地雷", "cast_type": "mines", "combo_style": "mending_mines", "dominant": Elements.Type.LIFE},
	"1:2": {"name": "熾雷弧", "cast_type": "beam", "combo_style": "scorching_arc", "dominant": Elements.Type.LIGHTNING, "damage_mult": 1.3},
	"2:6": {"name": "電弧射線", "cast_type": "beam", "combo_style": "arc_beam", "dominant": Elements.Type.LIGHTNING},
	"2:7": {"name": "電擊療束", "cast_type": "beam", "combo_style": "voltaic_mend", "dominant": Elements.Type.LIGHTNING},
	"1:6": {"name": "烈焰射線", "cast_type": "beam", "combo_style": "sear_beam", "dominant": Elements.Type.FIRE},
	"1:7": {"name": "灼癒光束", "cast_type": "beam", "combo_style": "cauterize_beam", "dominant": Elements.Type.FIRE},
	"6:7": {"name": "混沌射線", "cast_type": "beam", "combo_style": "chaos_beam", "dominant": Elements.Type.ARCANE},
	# T01–T06（Harvey 已填三元素組合）
	"0:1:5": {"name": "窯燒泥流", "cast_type": "cone", "combo_style": "kiln_spray", "dominant": Elements.Type.EARTH},
	"0:1:2": {"name": "湧泉天雷", "cast_type": "geyser_bolt", "combo_style": "geyser_thunder", "dominant": Elements.Type.LIGHTNING, "radius": 1.65},
	"0:1:3": {"name": "相變三連", "cast_type": "burst", "combo_style": "phase_trinity", "dominant": Elements.Type.ICE},
	"0:1:6": {"name": "蒸氣熱壓束", "cast_type": "beam", "combo_style": "steam_press_beam", "dominant": Elements.Type.WATER},
	"1:2:5": {"name": "元素自動炮台", "cast_type": "turret_summon", "combo_style": "auto_turret", "dominant": Elements.Type.FIRE, "duration": 18.0},
	"1:3:5": {"name": "冰火岩投射", "cast_type": "projectile", "combo_style": "thermal_boulder", "dominant": Elements.Type.EARTH, "damage_mult": 1.3},
}


static func chargeable(spell: Dictionary) -> bool:
	return spell.get("cast_type") == "projectile" and (spell.combo_style == "hail_boulder" \
		or spell.elements.count(Elements.Type.EARTH) == spell.elements.size())


static func shortcut_seconds(spell: Dictionary) -> float:
	if spell.kind != "ordinary":
		return 10.0
	for element: int in spell.elements:
		if not Elements.is_base(element):
			return 5.0
	return 3.0


static func recipe_key(elements: Array[int]) -> String:
	if elements.is_empty() or elements.size() > CAPACITY:
		return ""
	var sorted := elements.duplicate()
	sorted.sort()
	var parts := PackedStringArray()
	for element in sorted:
		if not Elements.INFO.has(element):
			return ""
		parts.append(str(element))
	return ":".join(parts)


static func _base_set_key(sorted: Array[int]) -> String:
	var uniq := PackedStringArray()
	var prev := -1
	for element in sorted:
		if not Elements.is_base(element):
			return ""
		if element != prev:
			uniq.append(str(element))
			prev = element
	return ":".join(uniq)


static func resolve(elements: Array[int], named_id: String = "", catalog: Dictionary = NAMED) -> Dictionary:
	var key := recipe_key(elements)
	if key.is_empty():
		return {}
	var sorted := elements.duplicate()
	sorted.sort()
	var dominant := _dominant(sorted)
	var profile: Dictionary = ATOMIC_CASTS.get(dominant, {})
	if not named_id.is_empty():
		if not catalog.has(named_id) or not catalog[named_id] is Dictionary:
			return {}
		var entry: Dictionary = catalog[named_id]
		var recipe := read_elements(entry.get("recipe"))
		if recipe_key(recipe) != key or not entry.get("name") is String or not entry.get("kind") is String:
			return {}
		for field: String in ["damage", "range", "radius", "duration"]:
			var value: Variant = entry.get(field)
			if not (value is float or value is int) or not is_finite(float(value)) or float(value) < 0.0:
				return {}
		return {"id": named_id, "name": entry["name"], "kind": entry["kind"],
			"cast_type": str(entry.get("kind", "named")), "combo_style": "",
			"elements": sorted, "dominant": dominant, "damage": float(entry["damage"]),
			"range": float(entry["range"]), "radius": float(entry["radius"]), "duration": float(entry["duration"])}

	var labels := PackedStringArray()
	for element in sorted:
		labels.append(Elements.display_name(element))
	var spell_name := "＋".join(labels)
	var cast_type := str(profile.get("cast_type", "projectile"))
	var combo_style := ""
	var dmg := float(PROTOTYPE["damage_per_token"]) * _power(sorted)
	var rad := 2.4 if dominant == Elements.Type.MIST else float(profile.get("radius", PROTOTYPE["radius"]))
	var dur := 6.0 if dominant == Elements.Type.MIST else float(profile.get("duration", PROTOTYPE["duration"]))

	var set_key := _base_set_key(sorted)
	if ORDINARY_COMBOS.has(set_key):
		var c: Dictionary = ORDINARY_COMBOS[set_key]
		spell_name = str(c["name"])
		cast_type = str(c["cast_type"])
		combo_style = str(c["combo_style"])
		dominant = int(c.get("dominant", dominant))
		rad = float(c.get("radius", rad))
		dur = float(c.get("duration", dur))
		dmg *= float(c.get("damage_mult", 1.0))
	elif not set_key.is_empty() and sorted.has(Elements.Type.ARCANE) and sorted.size() >= 2:
		# S6：未融合多元素組合含「秘法」時一律採「射線優先」。
		cast_type = "beam"
		combo_style = "arcane_ray"

	var rng: float = SELF if dominant == Elements.Type.MIST and sorted.size() == 1 else REACH[cast_type]
	return {"id": ORDINARY_PREFIX + key, "name": spell_name, "kind": "ordinary",
		"cast_type": cast_type, "combo_style": combo_style,
		"elements": sorted, "dominant": dominant,
		"damage": dmg, "range": rng, "radius": rad, "duration": dur}


## 佇列的總威力，以「顆」計。融合元素自成一種，不還原成材料。
static func _power(elements: Array[int]) -> float:
	var counts: Dictionary = {}
	var total := 0.0
	for element in elements:
		var nth: int = counts.get(element, 0)
		total += REPEAT_POWER[nth]
		counts[element] = nth + 1
	return total


static func _dominant(elements: Array[int]) -> int:
	var counts: Dictionary = {}
	for element in elements:
		counts[element] = int(counts.get(element, 0)) + 1
	var best := elements[0]
	var score := -1
	for element: int in counts:
		var candidate: int = counts[element] + (0 if Elements.is_base(element) else CAPACITY)
		if candidate > score or (candidate == score and element < best):
			best = element
			score = candidate
	return best


static func read_elements(value: Variant) -> Array[int]:
	var result: Array[int] = []
	if not value is Array or value.is_empty() or value.size() > CAPACITY:
		return result
	for item: Variant in value:
		var element := read_nonnegative_integer(item, 2147483647)
		if not Elements.INFO.has(element):
			return []
		result.append(element)
	return result


static func read_nonnegative_integer(value: Variant, maximum: int) -> int:
	if value is int:
		return value if value >= 0 and value <= maximum else -1
	if value is float and is_finite(value) and value >= 0.0 and value <= float(maximum) and value == floorf(value):
		return int(value)
	return -1


static func elements_from_ordinary_id(id: String) -> Array[int]:
	var result: Array[int] = []
	if not id.begins_with(ORDINARY_PREFIX):
		return result
	var key := id.trim_prefix(ORDINARY_PREFIX)
	for token in key.split(":"):
		if not token.is_valid_int():
			return []
		result.append(token.to_int())
	if recipe_key(result) != key:
		return []
	return result


static func hand_reachable(elements: Array[int]) -> bool:
	if recipe_key(elements).is_empty():
		return false
	var fused := 0
	for element in elements:
		if not Elements.is_base(element):
			fused += 1
	return fused < CAPACITY
