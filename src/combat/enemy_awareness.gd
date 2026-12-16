class_name EnemyAwareness
extends RefCounted
## XZ 平面上的個體記憶。世界層只傳入確實看見的座標，失去視線後只讀舊線索。

enum State { IDLE, PATROL, SUSPICIOUS, CHASE, SEARCH, RETURN }

# 試玩參數，等級只調視距，不連帶放大聽力、攻擊距離或離崗範圍。
const SIGHT_RANGES := [5.5, 7.0, 8.5, 10.0, 11.5]
const BASE_TIER := {"mire_slime": 1, "stone_golem": 2, "frost_sentinel": 3, "ember_sentinel": 3}
const LEVELS_PER_TIER := 5
const HALF_FOV := deg_to_rad(50.0)
const LEASH := 11.5
const SEARCH_SECONDS := 5.0
const ARRIVAL := 0.30
const HEARING := {"run": 2.0, "land": 2.0, "decoy": 4.0, "blast": 6.0}
const CONFIRMED := 100.0

var level: int
var tier: int
var sight_range: float
var home: Vector2
var facing: Vector2
var state := State.IDLE
var alert := 0.0
var last_seen := Vector2.INF
var last_seen_at := -INF
var clue := Vector2.INF
var clue_at := -INF
var goal := Vector2.INF
var group_id := ""
var social := "solo"
var role := ""
var report_range := 0.0
var last_report := 0
var patrol := PackedVector2Array()
var waypoint := 0
var pause := 0.0
var search_step := 0
var _rest_facing: Vector2
var _dwell := 0.0
var _search_axis := Vector2.DOWN
var _search_time := 0.0
var _interest := 0.0
var _glimpse := false


static func tier_for(kind: String, monster_level: int) -> int:
	var bonus := floori(float(maxi(monster_level, 1) - 1) / LEVELS_PER_TIER)
	return clampi(int(BASE_TIER.get(kind, 3)) + bonus, 1, SIGHT_RANGES.size())


func _init(kind: String, spawn: Vector2, spec: Dictionary = {}) -> void:
	home = spawn
	level = maxi(1, int(spec.get("level", 1)))
	tier = tier_for(kind, level)
	sight_range = SIGHT_RANGES[tier - 1]
	facing = (spec.get("facing", Vector2.DOWN) as Vector2).normalized()
	if not facing.is_finite() or facing.is_zero_approx():
		facing = Vector2.DOWN
	_rest_facing = facing
	group_id = spec.get("group_id", "")
	if group_id.is_empty() or spec.get("social") not in ["pack", "squad"]:
		return
	social = spec.social
	role = spec.get("role", "") if social == "squad" else ""
	report_range = maxf(0.0, spec.get("report_range", 5.0))
	if role != "guard":
		for point: Vector2 in spec.get("patrol", []):
			if point.is_finite() and point.distance_to(home) <= LEASH:
				patrol.append(point)
	if not patrol.is_empty():
		_dwell = maxf(0.0, spec.get("dwell", 0.8))
		state = State.PATROL


func in_cone(here: Vector2, point: Vector2) -> bool:
	var offset := point - here
	return state != State.RETURN and offset.length_squared() <= sight_range * sight_range \
		and facing.dot(offset.normalized()) >= cos(HALF_FOV)


func resting() -> bool:
	return state in [State.IDLE, State.PATROL]


## 聲響、受擊與通報最多讓怪物調查。不得由通報再產生通報。
func investigate(point: Vector2, now: float, report_id := 0) -> bool:
	if not point.is_finite() or (report_id > 0 and report_id <= last_report):
		return false
	if report_id > 0:
		last_report = report_id
	if state in [State.CHASE, State.RETURN] or now < clue_at:
		return false
	clue = point
	clue_at = now
	if state == State.SEARCH or _glimpse:
		return false
	state = State.SUSPICIOUS
	alert = maxf(alert, 35.0)
	_interest = 3.0
	return true


func _turn(offset: Vector2, radians: float) -> void:
	if not offset.is_zero_approx():
		facing = facing.rotated(clampf(facing.angle_to(offset), -radians, radians)).normalized()


func _return_to_post(here: Vector2) -> void:
	state = State.RETURN
	alert = 0.0
	_interest = 0.0
	_glimpse = false
	last_seen = Vector2.INF
	last_seen_at = -INF
	clue = Vector2.INF
	clue_at = -INF
	pause = 0.0
	for i in patrol.size():
		if here.distance_squared_to(patrol[i]) < here.distance_squared_to(patrol[waypoint]):
			waypoint = i


func _observe(delta: float, here: Vector2, point: Vector2, now: float) -> void:
	last_seen = point
	last_seen_at = now
	var offset := point - here
	# 保持觀察方向到確認為止，視野邊緣短暫掠過不會立刻等同正面接敵。
	var edge := clampf(absf(facing.angle_to(offset)) / HALF_FOV, 0.0, 1.0)
	if state == State.SEARCH:
		alert = CONFIRMED
	alert = minf(CONFIRMED, alert + delta * CONFIRMED / (1.0 + edge * edge))
	if alert >= CONFIRMED - 0.001:
		alert = CONFIRMED
		state = State.CHASE
		_turn(offset, TAU * delta)
	else:
		state = State.SUSPICIOUS
		_glimpse = true
		_interest = 2.4


func _search(delta: float, here: Vector2, blocked: bool) -> void:
	_search_time -= delta
	if _search_time <= 0.0:
		_return_to_post(here)
		return
	if pause > 0.0 or search_step > 2:
		pause = maxf(0.0, pause - delta)
		_turn(_search_axis.rotated(sin(_search_time * 4.0) * 1.25), delta * 3.8)
		return
	# 先到目擊點，再左右張望。兩側落點只根據當時方向推算。
	var side: float = [0.0, 1.15, -1.15][search_step]
	var point := last_seen + _search_axis.orthogonal() * side
	if blocked or here.distance_to(point) <= ARRIVAL:
		search_step += 1
		pause = 0.35
		return
	goal = point


func _follow_route(delta: float, here: Vector2, blocked: bool) -> void:
	var returning := state == State.RETURN
	if pause > 0.0:
		pause = maxf(0.0, pause - delta)
		return
	var point := home if patrol.is_empty() else patrol[waypoint]
	if here.distance_to(point) > ARRIVAL and not blocked:
		goal = point
	elif patrol.is_empty():
		state = State.IDLE
		facing = _rest_facing
	else:
		state = State.PATROL
		waypoint = (waypoint + 1) % patrol.size()
		pause = _dwell
	if returning and state == State.PATROL:
		facing = _rest_facing


## 可見性由世界層在距離、視角、霧及遮擋檢查後提供。INF 表示沒有目擊。
func advance(delta: float, now: float, here: Vector2, visible: Vector2, fog: bool, blocked := false) -> void:
	goal = Vector2.INF
	if state != State.RETURN and (here.distance_to(home) > LEASH \
			or (visible.is_finite() and visible.distance_to(home) > LEASH)):
		_return_to_post(here)
	if state != State.RETURN and visible.is_finite():
		_observe(delta, here, visible, now)
		return
	if state == State.CHASE:
		state = State.SEARCH
		_search_axis = facing
		_search_time = SEARCH_SECONDS
		search_step = 0
		pause = 0.0
		blocked = false
	alert = maxf(0.0, alert - delta * (24.0 if fog else 16.0))
	match state:
		State.SUSPICIOUS:
			_interest -= delta
			if _interest <= 0.0 or blocked:
				_return_to_post(here)
			else:
				goal = last_seen if last_seen_at >= clue_at else clue
				_glimpse = false
				if here.distance_to(goal) < ARRIVAL:
					goal = Vector2.INF
		State.SEARCH:
			_search(delta, here, blocked)
		State.IDLE:
			if here.distance_to(home) > ARRIVAL:
				_return_to_post(here)
		State.RETURN, State.PATROL:
			_follow_route(delta, here, blocked)
	if goal.is_finite():
		goal = home + (goal - home).limit_length(LEASH - 0.1)
		_turn(goal - here, delta * 4.8)
		if role == "guard" and state != State.RETURN:
			goal = Vector2.INF
