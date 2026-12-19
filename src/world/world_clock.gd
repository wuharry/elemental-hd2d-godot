extends RefCounted
## 全世界共用遊玩秒數。正午出發，滿三個完整日夜才換季。
## 時間只由遊戲推進，不讀系統日期，也不使用戰鬥或場景的亂數序列。

const DAY_SECONDS := 48.0 * 60.0
const SEASON_SECONDS := DAY_SECONDS * 3.0
const SEASONS := ["summer", "autumn", "winter", "spring"]
const MIN_WEATHER_SECONDS := 240
const MAX_WEATHER_SECONDS := 480
const RAIN_CHANCE := {"spring": 0.52, "summer": 0.32, "autumn": 0.18, "winter": 0.42}

var elapsed := 0.0
var rain_remaining := 0.0
var natural_weather: String:
	get: return "rain" if _strength > 0.0 else "clear"
var weather: String:
	get: return "rain" if rain_remaining > 0.0 else natural_weather
var strength: float:
	get: return 1.0 if rain_remaining > 0.0 else _strength

var _seed: int
var _period := 0
var _next_change := 0.0
var _strength := 0.0
var _wet_periods := 0


func _init(world_seed := -1) -> void:
	if world_seed < 0:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		world_seed = rng.randi()
	_seed = world_seed
	_next_change = _weather_rng().randi_range(MIN_WEATHER_SECONDS, MAX_WEATHER_SECONDS)


func hour() -> float:
	return fposmod(12.0 + elapsed * 24.0 / DAY_SECONDS, 24.0)


func season() -> String:
	return SEASONS[floori(elapsed / SEASON_SECONDS) % SEASONS.size()]


func season_progress() -> float:
	return fposmod(elapsed, SEASON_SECONDS) / SEASON_SECONDS


func cast_rain() -> void:
	# 再次施放刷新剩餘時間，不延後自然天氣的下一個變化點。
	rain_remaining = SpellRules.NAMED["rain"]["duration"]


func advance(seconds: float, run_calendar := true) -> void:
	if seconds <= 0.0 or not is_finite(seconds):
		return
	rain_remaining = maxf(0.0, rain_remaining - seconds)
	if rain_remaining < 0.000001:
		rain_remaining = 0.0
	if not run_calendar:
		return
	var end := elapsed + seconds
	while _next_change <= end:
		elapsed = _next_change
		_roll_weather()
	elapsed = end


func _weather_rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed, _period])
	return rng


func _roll_weather() -> void:
	_period += 1
	var rng := _weather_rng()
	_next_change += rng.randi_range(MIN_WEATHER_SECONDS, MAX_WEATHER_SECONDS)
	var season_name := season()
	# 連續兩段降水後留出晴間。春雨較細，夏雨較強。
	if _wet_periods >= 2 or rng.randf() >= RAIN_CHANCE[season_name]:
		_wet_periods = 0
		_strength = 0.0
		return
	_wet_periods += 1
	match season_name:
		"spring": _strength = rng.randf_range(0.45, 0.65)
		"summer": _strength = rng.randf_range(0.85, 1.0)
		_: _strength = rng.randf_range(0.55, 0.9)


func export_data() -> Dictionary:
	return {
		"elapsed": elapsed, "seed": _seed, "period": _period, "next_change": _next_change,
		"strength": _strength, "wet_periods": _wet_periods, "rain_remaining": rain_remaining,
	}


## JSON 中的整數會讀成 float，亂數種子只使用 32 位元。
func restore(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	for key: String in export_data():
		var value: Variant = data.get(key)
		if not (value is float or value is int) or not is_finite(value) or value < 0:
			return false
	for key: String in ["seed", "period", "wet_periods", "next_change"]:
		if data[key] != floorf(data[key]):
			return false
	if data.seed > 0xffffffff or data.period > 0xffffffff or data.wet_periods > 2 \
			or data.strength > 1.0 or (data.strength > 0.0) != (data.wet_periods > 0) \
			or data.rain_remaining > SpellRules.NAMED["rain"]["duration"]:
		return false
	if data.next_change <= data.elapsed or data.next_change - data.elapsed > MAX_WEATHER_SECONDS \
			or data.next_change < (data.period + 1) * MIN_WEATHER_SECONDS \
			or data.next_change > (data.period + 1) * MAX_WEATHER_SECONDS:
		return false
	elapsed = data.elapsed
	_seed = int(data.seed)
	_period = int(data.period)
	_next_change = data.next_change
	_strength = data.strength
	_wet_periods = int(data.wet_periods)
	rain_remaining = data.rain_remaining
	return true
