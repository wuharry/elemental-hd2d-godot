class_name SoftSpell
extends RefCounted
## 一種元素的寫實柔邊配方（BLUEPRINT 第 2 節法術例外）。SoftFx 管怎麼畫，這裡只決定放什麼、放多少、往哪飛。
## 每招照三段寫：起手往杖尖收、主體在前 3 幀最亮、殘留留在地面與空中。只管畫面，不碰傷害與碰撞。
## 新增元素：繼承這一類，在 looks() 寫粒子設定，覆寫用得到的動作，再到 SoftFx._init() 登記。

var s: SoftFx
var rng: RandomNumberGenerator
## 最近一次 _spread() 挑中的射線，被牆擋住前能走多遠。
var _reach := 0.0
## 正在噴的扇形，以噴口位置區分，值是最後一次更新的時間。
var _open := {}


func _init(layer: SoftFx) -> void:
	s = layer
	rng = layer.rng


## 這個元素用到的粒子外觀，名稱在整個柔邊層裡不能重複。
static func looks() -> Dictionary:
	return {}


func light() -> Color:
	return Color.WHITE


# ---------- 動作（SpellFx 依元素轉過來） ----------

func muzzle(_at: Vector3, _dir: Vector3) -> void:
	pass


## 出手的後座力：腳邊推開一圈薄塵，地面被元素光掃過。
func cast_circle(feet: Vector3) -> void:
	for i in _some(6.0):
		var out := _ring(1.0)
		s.puff("dust_low", Vector3(feet.x, 0.12, feet.z) + out * 0.25, out * _r(1.6, 2.6), _r(0.45, 0.7), 0.35, _r(0.8, 1.1))


func trail(_head: Vector3, _dir: Vector3, _delta: float, _step: float) -> void:
	pass


func hit(_at: Vector3, _power: float) -> void:
	pass


func spray(_origin: Vector3, _dir: Vector3, _reaches: PackedFloat32Array, _half_angle: float, _delta: float, _power: float) -> void:
	pass


func beam(_start: Vector3, _end: Vector3, _power: float) -> void:
	pass


## 以落點為中心的一次性脈衝，最遠到判定半徑為止。
func pulse(_center: Vector3, _radius: float) -> void:
	pass


## 構造物落成：塵土外推，再點亮。
func raise(at: Vector3) -> void:
	for i in _some(9.0):
		var out := _ring(1.0)
		s.puff("dust", at + out * 0.3 + Vector3.UP * 0.15, out * _r(1.4, 2.8) + Vector3.UP * 0.4, _r(0.7, 1.1), 0.5, _r(1.1, 1.5))
	muzzle(at + Vector3.UP * 1.0, Vector3.UP)


## 持續區域的底，回傳 false 代表沿用像素版的池面。
func zone_floor(_center: Vector3, _radius: float, _seconds: float) -> bool:
	return false


func zone_ambient(_center: Vector3, _radius: float, _delta: float) -> void:
	pass


## 地雷落地：彈起一圈薄塵。
func plant(at: Vector3) -> void:
	for i in _some(5.0):
		var out := _ring(1.0)
		s.puff("dust_low", Vector3(at.x, 0.1, at.z) + out * 0.15, out * _r(0.8, 1.4), _r(0.45, 0.7), 0.3, _r(0.6, 0.9), 1.0, 0.08)


## 地雷待機：寶石一明一暗，遠遠就看得出哪裡踩不得。clock 是呼叫端的物理時間。
func smolder(_gem: Vector3, _clock: float, _delta: float) -> void:
	pass


## 構造物立著的時候每幀呼叫，core 是它發光的位置；strong 是儲了能。
func hum(_core: Vector3, _clock: float, _delta: float, _strong: bool) -> void:
	pass


## 構造物纏住一個目標：from 是構造物的腳邊，to 是目標的腳邊，who 是認得出這個目標的編號。纏著的期間每半秒呼叫一次。
func bind(_from: Vector3, _to: Vector3, _who: int) -> void:
	pass


func tick(_delta: float) -> void:
	pass


func idle() -> bool:
	return true


# ---------- 小工具 ----------

func _r(a: float, b: float) -> float:
	return rng.randf_range(a, b)


## 這個噴口剛打開嗎。扇形每個物理幀都會呼叫 spray()，只有第一次要先鋪好整道水柱。
func _opens(origin: Vector3) -> bool:
	var key := origin.snappedf(0.02)
	var fresh := s.time - float(_open.get(key, -1.0)) > 0.12
	if _open.size() > 8:
		_open.clear()
	_open[key] = s.time
	return fresh


## 每秒發射率換成這一幀的整數顆數，小數用機率補齊；手機另外減量。
func _n(amount: float) -> int:
	var scaled := amount * s.rate
	var whole := int(scaled)
	return whole + (1 if rng.randf() < scaled - whole else 0)


## 到這一刻為止該補第幾顆。狀態火用它等間隔補，隨時都看得見；phase 讓不同目標、不同火舌錯開。
func _beat(amount: float, clock: float, phase: float) -> int:
	return int(clock * amount * s.rate + phase)


## 不同站位錯開拍子，才不會一起冒、一起滴。
func _phase(at: Vector3) -> float:
	return fposmod(at.x * 0.37 + at.z * 0.61, 1.0)


## 粒子快用完時，一直都在的狀態特效要先讓給出招。
func _crowded() -> bool:
	return s.live > (SoftFx.MAX_MOTES - SoftFx.HEAD_ROOM) * 3 / 5


## 一次性爆發的顆數，手機減量但至少一顆。
func _some(amount: float) -> int:
	return maxi(roundi(amount * s.rate), 1)


func _sphere() -> Vector3:
	var a := rng.randf() * TAU
	var y := _r(-1.0, 1.0)
	var h := sqrt(1.0 - y * y)
	return Vector3(cos(a) * h, y, sin(a) * h)


func _dome() -> Vector3:
	var v := _sphere()
	v.y = absf(v.y)
	return v


func _ring(radius: float) -> Vector3:
	var a := rng.randf() * TAU
	return Vector3(cos(a), 0.0, sin(a)) * radius


## 垂直於 dir 的隨機單位向量。
func _across(dir: Vector3) -> Vector3:
	var v := _sphere()
	v -= dir * v.dot(dir)
	return v.normalized() if v.length_squared() > 0.001 else dir.cross(Vector3.UP).normalized()


## 有阻力時，想在 seconds 內剛好走完 distance 需要的初速。
static func _launch(distance: float, drag: float, seconds: float) -> float:
	if drag < 0.01:
		return distance / seconds
	return distance * drag / (1.0 - exp(-drag * seconds))


## 中點位移：每一層把折線對半切並往旁邊推，推的量逐層減半，得到大彎帶小折的電弧。
func _fracture(points: PackedVector3Array, sway: float, layers: int) -> PackedVector3Array:
	var path := points
	for layer in layers:
		var next := PackedVector3Array()
		for i in path.size() - 1:
			var p := path[i]
			var q := path[i + 1]
			next.append(p)
			var mid := (p + q) * 0.5 + _across((q - p).normalized()) * sway * _r(0.35, 1.0)
			mid.y = maxf(mid.y, 0.08)
			next.append(mid)
		next.append(path[path.size() - 1])
		path = next
		sway *= 0.5
	return path


## 貼著地面爬的電弧，離地幾公分起伏。
func _creep(from: Vector3, to: Vector3, sway: float, layers: int) -> PackedVector3Array:
	var path := _fracture(PackedVector3Array([from, to]), sway, layers)
	for i in path.size():
		path[i].y = 0.07 + 0.06 * absf(sin(i * 1.7))
	return path


## 在扇面內挑一條射線，偏向中央；可達距離記在 _reach。
func _spread(dir: Vector3, reaches: PackedFloat32Array, half_angle: float) -> Vector3:
	var last := reaches.size() - 1
	var frac := (rng.randf() + rng.randf()) - 1.0
	var share := half_angle / maxf(SpellRules.CONE_HALF_ANGLE, 0.001)
	_reach = reaches[clampi(roundi((frac * share * 0.5 + 0.5) * last), 0, last)]
	return dir.rotated(Vector3.UP, frac * half_angle + _r(-0.05, 0.05))


## 爆發把腳邊的塵土往外推開。
func _kick_dust(floor_at: Vector3) -> void:
	for i in _some(8.0):
		var out := _ring(1.0)
		s.puff("dust_low", floor_at + out * 0.4 + Vector3.UP * 0.12, out * _r(2.4, 4.0), _r(0.5, 0.8), 0.5, _r(1.0, 1.5), 1.0, 0.04)
