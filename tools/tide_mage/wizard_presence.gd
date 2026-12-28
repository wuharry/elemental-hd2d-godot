extends RefCounted
## 瞄準與呼吸只帶動眼睛、頸部及重心，不改玩家數值或朝向。
var exertion := 0.
var breath := 0.
var exhale := 0.
var inspect := 0.
var inspect_turn := 0.
var horizon := 0.
var attention := Vector3.ZERO
var lead := 0.
var settle := 0.
var landed := false
var _phase := 0.
var _roll := 0.
var _recover := 0.
var _held := 0.


# 俯視時略抬下巴，避開帽簷遮擋。只補俯角，轉身後仍朝移動方向看。
func frame_face(pitch: float, yaw: float, dt: float) -> void:
	var front := smoothstep(.075,.85,cos(yaw))
	var lift := clampf(deg_to_rad(pitch-5.)*.33,0.,.162)
	horizon = lerpf(horizon,lift*front,1.-exp(-dt*14.))


func advance(dt: float, speed: float, turn: float, holding: bool, roll: float, cast: float) -> void:
	# 肩滾的最後一腳踏實時只有一次落地。站起後屈膝卸力，下一個動作可立即接上。
	landed = _roll<.76 and roll>=.76
	if _roll>.68 and roll==0.: _recover = .22
	_roll = roll
	_recover = maxf(_recover-dt,0.) if roll==0. else 0.
	settle = sin(PI*_recover/.22)*(_recover/.22)*(1.-smoothstep(0.,.3,cast))
	var effort := smoothstep(.44,1.,speed)
	if landed: exertion = minf(1.,exertion+.32)
	exertion = lerpf(exertion,effort,1.-exp(-dt*(1.3 if exertion<effort else .78)))
	_phase = fposmod(_phase+dt*(2.6+2.8*exertion),TAU)
	var free := (1.-smoothstep(.0,.2,cast))*(1.-smoothstep(.0,.1,roll))
	breath = sin(_phase)*exertion*free
	exhale = (.5+.5*cos(_phase-PI))*exertion*free
	# 只在剛拿起時瞄一眼掌心。視線比手腕先回到目標，不打斷投擲。
	_held = _held+dt if holding else 0.
	inspect = smoothstep(0.,.075,_held)*(1.-smoothstep(.21,.39,_held))
	# 視線先移到左手，頸部晚一拍再跟上。快速取消時保留短暫回正時間。
	var turn_weight := smoothstep(.047,.196,_held)*(1.-smoothstep(.25,.46,_held))
	inspect_turn = move_toward(inspect_turn,turn_weight,dt*11.)
	var follow := clampf(turn/maxf(.001,dt)*.018,-.16,.16)
	lead = lerpf(lead,follow,1.-exp(-dt*32.))*free


# 頸部比視線晚跟上，眼睛回正後頭才緩緩擺回中線。
func look_after(t: float, weight: float) -> void:
	var cycle := glance_clock(t)
	var down := smoothstep(1.62,2.02,cycle)*(1.-smoothstep(2.53,2.96,cycle))
	var up := smoothstep(5.40,5.71,cycle)*(1.-smoothstep(6.06,6.51,cycle))
	attention = (Vector3(.034,-.079,.037)*down+Vector3(-.043,.069,-.028)*up)*weight


# 週期邊界保持時間和速度連續。左右張望間隔分別伸縮，避免每次都在固定拍點眨眼。
static func glance_clock(t: float) -> float:
	var section := floori(t/8.3)
	var time := fposmod(t,8.3)
	var change := .58*sin(section*1.78)+.18*sin(section*2.93)
	return time+change*pow(sin(PI*time/8.3),2)*cos(PI*time/8.3)*2.
