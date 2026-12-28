extends RefCounted
## 右腕帶動武器，左手準備與送出道具。只讀物理結果，不移動角色或決定命中。
var lag := Vector2.ZERO
var glance := 0.
var sneak := 0.
var carry := 0.
var toss := 0.
var high := false
var item := FieldKit.NONE
var _elapsed := 0.
var _speed := Vector3.ZERO
var _rate := Vector2.ZERO


func reset() -> void:
	_speed = Vector3.ZERO
	_rate = Vector2.ZERO
	lag = Vector2.ZERO
	glance = 0.
	sneak = 0.
	carry = 0.
	toss = 0.
	item = FieldKit.NONE
	_elapsed = 0.


func start_throw(id: int) -> void:
	item = id
	high = item>=FieldKit.Item.STAR
	_elapsed = 0.


func advance(player: Player, facing: float, turn: float, delta: float, cast: float) -> void:
	# 速度改變才施加衝量。用臨界阻尼的解析解，轉身後長杖較短刀慢一拍收穩。
	var velocity := Vector3(player.velocity.x,0.,player.velocity.z)
	var impulse := (velocity-_speed).rotated(Vector3.UP,-facing)/Player.SPEED
	_speed = velocity
	_rate += Vector2(-impulse.z,impulse.x)*5.4+Vector2(-.76,2.35)*turn
	var stiffness := 25. if player.physical_enabled else 17.
	var slope := _rate+lag*stiffness
	var decay := exp(-delta*stiffness)
	lag = ((lag+slope*delta)*decay).limit_length(.135)
	_rate = (_rate-slope*(stiffness*delta))*decay
	# 出手仍須指準落點。先由頭跟隨目標，軀幹跟上時視線回正。
	lag *= exp(-delta*36.*sin(PI*cast))
	glance = clampf((glance+.58*turn)*exp(-delta*12.),-.31,.31)
	sneak = move_toward(sneak,1. if player.physical.sneaking else 0.,delta*8.)
	var holding := player.kit.selected!=FieldKit.NONE
	if holding:
		item = player.kit.selected
		high = item>=FieldKit.Item.STAR
	elif player.throw_left>0.:
		item = player.thrown_item
		high = item>=FieldKit.Item.STAR
	carry = move_toward(carry,1. if holding else 0.,delta*(7.5 if holding else 6.))
	if player.throw_left>0.:
		_elapsed = maxf(_elapsed+delta,Player.THROW_RECOVERY-player.throw_left)
		var drive := .057 if high else .076
		toss = smoothstep(0.,drive,_elapsed)*(1.-smoothstep(.094,Player.THROW_RECOVERY,_elapsed))
	else:
		_elapsed = 0.
		toss = move_toward(toss,0.,delta*10.)


func grip() -> float:
	# 快速點放也要在送出前確實握住，鬆指的先後交由各道具的手勢控制。
	return 1. if toss>0. and _elapsed<.08 else carry


func turn_chest() -> Vector3:
	# 投擲由左肩開始，送手後身體順勢往前收。
	var drive := smoothstep(0.,.044,_elapsed)*(1.-smoothstep(.08,.26,_elapsed))
	return Vector3(.19*sneak+.04*carry+.14*drive,.24*carry-.49*drive,.045*carry-.069*drive)


func left_hand(rest: Vector3) -> Vector3:
	var ready := Vector3(.52,.192,.30) if high else Vector3(.49,-.025,.32)
	if item==FieldKit.Item.SMOKE: ready = Vector3(.51,.086,.45)
	var release := Vector3(.25,.168,.704) if high else Vector3(.305,.169,.677)
	return rest.lerp(ready,smoothstep(0.,1.,carry)).lerp(release,toss)


func open_palm(hand: Node3D, forearm: Basis) -> void:
	if carry<=0. and toss<=0.: return
	var snap := smoothstep(.028,.086,_elapsed)*(1.-smoothstep(.102,.27,_elapsed))
	var open := Basis(Vector3.UP,.42)*Basis(Vector3.RIGHT,-.15+.54*snap+lag.x*.52) \
			*Basis(Vector3.BACK,-PI/2)*Basis(Vector3.RIGHT,-PI/2)
	if item in [FieldKit.Item.SMOKE,FieldKit.Item.STAR]: open *= Basis(Vector3.UP,-PI*.5)
	var weight := maxf(smoothstep(0.,1.,carry),toss)
	hand.basis = hand.basis.slerp(forearm.inverse()*open,weight)
