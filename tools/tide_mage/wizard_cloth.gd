extends RefCounted
## 衣料跟隨角色座標。厚衣襬及軟帽各自有慣性，輕飾帶會跟著帽冠再擺一拍。
const Robe := preload("res://tools/tide_mage/wizard_robe.gd")
const Hat := preload("res://tools/tide_mage/wizard_hat.gd")
const Hood := preload("res://tools/tide_mage/shadow_hood.gd")
const Armor := preload("res://tools/tide_mage/shadow_robe.gd")
const Travel := preload("res://tools/tide_mage/travel_hat.gd")
const Tide := preload("res://tools/tide_mage/tide_robe.gd")


class Spring:
	var angle := Vector2.ZERO
	var rate := Vector2.ZERO

	func advance(target: Vector2, hit: Vector2, freq: float, dt: float) -> void:
		var error := angle-target
		var slope := rate+hit+error*freq
		var decay := exp(-dt*freq)
		angle = (target+(error+slope*dt)*decay).limit_length(.32)
		rate = (rate+hit-slope*(freq*dt))*decay


var wind := Vector2.ZERO
var hem := Spring.new()
var crown := Spring.new()
var tail := Spring.new()
var _speed := Vector3.ZERO


func reset() -> void:
	hem = Spring.new()
	crown = Spring.new()
	tail = Spring.new()
	_speed = Vector3.ZERO
	wind = Vector2.ZERO


# 與森林花草相同的 +X、+.6Z 風向。氣流以世界座標計算，轉身時不會跟著人旋轉。
func advance(p: Vector3, velocity: Vector3, yaw: float, turn: float, time: float, dt: float,
		outside: bool, rain: bool) -> void:
	var gust := .5+.5*sin(time*.7+p.x*.22+p.z*.16)
	var strength := sin(time*(3.5 if rain else 2.4)+p.x*1.7+p.z*1.3)*(.35+gust)
	var ambient := Vector3(1.,0.,.6)*strength*(.67 if rain else .38) if outside else Vector3.ZERO
	var local := ambient.rotated(Vector3.UP,-yaw)
	wind = Vector2(local.x,local.z).limit_length()
	var speed := Vector3(velocity.x,0.,velocity.z).limit_length(Player.SPEED)
	var impulse := (_speed-speed).rotated(Vector3.UP,-yaw)/Player.SPEED
	_speed = speed
	var flow := (ambient-speed/Player.SPEED).rotated(Vector3.UP,-yaw)
	var air := Vector2(-flow.z,flow.x)
	var hit := Vector2(-impulse.z,impulse.x)+Vector2(0.,turn*.76)
	hem.advance(air*.066,hit*2.8,18.,dt)
	crown.advance(air*.036,hit*2.1,14.,dt)
	tail.advance(air*.127+crown.angle*.64,hit*3.9,10.,dt)


func dress(robe: Robe, hat: Hat, roll: float) -> void:
	# 各件衣物先由 pose 重建本幀的基礎角度。貼地階段收回飾帶，避免破壞肩滾的輪廓。
	var free := 1.-smoothstep(0.,.12,roll)*(1.-smoothstep(.82,1.,roll))
	if free<=0.: return
	var drift := tail.angle*free
	if not (hat is Hood) or (hat as Hood).variant:
		hat._crown.rotation.x -= crown.angle.x*free
		hat._crown.rotation.z -= crown.angle.y*free
	for tie in hat._ties:
		tie.rotation += Vector3(drift.x,0.,drift.y)
	if hat is Travel:
		(hat as Travel)._drop.rotation += Vector3(drift.x,0.,drift.y)
	var skirt := robe._hem
	if robe is Tide:
		var silk := (robe as Tide)._silk
		skirt = silk.pleats
		for streamer in silk.streamers:
			streamer.rotation += Vector3(drift.x,0.,drift.y)
		for fin in silk.fins:
			fin.rotation += Vector3(drift.x,0.,drift.y)*1.22
	elif robe is Armor:
		(robe as Armor)._sash.rotation += Vector3(drift.x,-drift.y*.47,drift.y)
	else:
		for ribbon in robe._ribbons:
			ribbon.rotation += Vector3(drift.x,drift.y*.28,drift.y)
	# 裙擺順風後拖時，不能把前片壓回抬膝的大腿。側跨則沿兩腿最外緣留空。
	var front := 0.
	var side := 0.
	for hip in robe._hips:
		var leg := -hip.basis.y
		front = maxf(front,smoothstep(.12,.48,leg.z))
		side = maxf(side,smoothstep(.13,.51,absf(leg.x)))
	var x := hem.angle.x*free
	skirt.rotation.x += minf(x,x*(1.-front))
	if robe is Tide:
		skirt.scale.x += .058*side*free
	else:
		skirt.rotation.z += hem.angle.y*free*(1.-side)*.64
		skirt.scale.x += .052*side*free
