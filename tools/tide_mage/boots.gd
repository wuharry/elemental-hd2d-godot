extends RefCounted
## 星潮試作的騎靴。靴口的外側高、膝窩低，鞋面和靴筒分別跟著腳掌與小腿活動。

const Geo := preload("res://tools/tide_mage/mesh.gd")
const INK := Color("#151428")
const NAVY := Color("#202443")
const BLUE := Color("#334975")
const MILK := Color("#fff1d4")
const SHADE := Color("#b6adc1")
const BRASS := Color("#a86436")
const GOLD := Color("#e7ac50")
const EDGE := Color("#ffe7a1")
const OXBLOOD := Color("#4c2631")
const LEATHER := Color("#76372f")
const HIDE := Color("#a55538")
const GARNET := Color("#b4203a")
const STEPS := 24

const PORCELAIN := Color("#fffaea")
const LILAC := Color("#d7d6ed")
const DUSK := Color("#aaaacb")
const INDIGO := Color("#222440")
const PEACOCK := Color("#357592")
const LAGOON := Color("#76dace")
const CHAMPAGNE := Color("#dea353")


func build_silk(j: Dictionary) -> void:
	for s: int in [-1, 1]:
		var suffix := "_r" if s < 0 else "_l"
		_silk_tights(j["thigh" + suffix])
		_silk_gaiter(j["shin" + suffix], s)
		_silk_slipper(j["foot" + suffix])


# 霧紫長襪在膝窩留出圓弧，與小腿上的靴筒連續。
func _silk_tights(parent: Node3D) -> void:
	var stocking := Geo.new(parent)
	stocking.loft([
		Vector4(-.492,.002,.002,.004), Vector4(-.481,.035,.041,.006),
		Vector4(-.459,.055,.056,.007), Vector4(-.433,.060,.062,.008),
		Vector4(-.396,.061,.066,.004), Vector4(-.339,.067,.071,.001),
		Vector4(-.265,.077,.080,.004), Vector4(-.164,.084,.089,.002),
		Vector4(-.084,.087,.094,-.002), Vector4(.022,.082,.090,-.006),
		Vector4(.078,.039,.038,-.003)
	], [DUSK, DUSK, LILAC, LILAC, PORCELAIN, PORCELAIN, LILAC, DUSK, DUSK, BLUE, INDIGO])
	stocking.finish()


# 外側飛羽抬起，內側避開另一隻靴子。靴口的雙色包邊和襯裡共用輪廓。
func _silk_gaiter(parent: Node3D, side: int) -> void:
	var silk := Geo.new(parent)
	var trim := Geo.new(parent, "metal")
	var stone := Geo.new(parent, "jewel")
	silk.loft([
		Vector4(-.447,.023,.032,.002), Vector4(-.42,.047,.051,.002),
		Vector4(-.383,.046,.050,0), Vector4(-.343,.044,.048,-.003),
		Vector4(-.293,.046,.052,-.004), Vector4(-.233,.055,.063,-.009),
		Vector4(-.169,.065,.075,-.011), Vector4(-.118,.067,.076,-.010),
		Vector4(-.083,.063,.070,-.004), Vector4(-.045,.059,.064,.002),
		Vector4(.003,.058,.060,.006), Vector4(.036,.043,.048,.005)
	], [LILAC, LILAC, PORCELAIN, LILAC, PORCELAIN, PORCELAIN, PORCELAIN,
			LILAC, DUSK, DUSK, LILAC, LILAC])
	var rows := []
	for v: float in [0,.13,.27,.71,.88,1.,1.03]:
		var ring := []
		for k in 41:
			var a := TAU*k/40.
			var f := cos(a)
			var outside := side*sin(a)
			var wing := pow(maxf(0.,outside),2.3)
			var point := pow(maxf(0.,f),4.)
			var y := -.178 + .039*absf(outside) + .037*f + .063*wing - .019*point
			y += v*(.051+.029*wing+.033*point)
			var r := .069+.005*v+.010*v*wing
			if v>1.: r = .047
			ring.append(Vector3(r*sin(a),y,(r+.009)*f-.008))
		rows.append(ring)
	silk.grid(rows, [LILAC, PORCELAIN, PEACOCK, INDIGO, INDIGO, PEACOCK, INDIGO])
	trim.tube(rows[5],.0043,CHAMPAGNE,6)
	trim.tube(rows[2],.0027,EDGE,6)
	# 靴口中央的星芒從兩片翼緣往下延伸。金邊隨弧面轉折。
	var at := Vector3(0,-.110,.075)
	var outline := [Vector3(0,.073,-.002),Vector3(.016,.018,0),Vector3(.050,.012,-.016),
		Vector3(.014,-.009,0),Vector3(0,-.104,-.015),Vector3(-.014,-.009,0),
		Vector3(-.050,.012,-.016),Vector3(-.016,.018,0)]
	var jewel := [Vector3(0,.035,.011),Vector3(.015,.004,.011),
			Vector3(0,-.032,.008),Vector3(-.015,.004,.011)]
	for i in 8:
		trim.tri(at+Vector3.BACK*.013,at+outline[i],at+outline[(i+1)%8],
				CHAMPAGNE if i%2==0 else EDGE)
	for i in 4:
		stone.tri(at+Vector3.BACK*.021,at+jewel[i],at+jewel[(i+1)%4],
				[PEACOCK,LAGOON,Color("#b7fff3"),PEACOCK][i])
	# 兩片外踝飛羽向後收尖，腳踝前方以斜面銜接鞋面。
	for n in 2:
		var root := Vector3(.041*side,-.389,.021)
		var tip := Vector3((.077-.004*n)*side,-.257-.061*n,-.065-.043*n)
		var spine := root.lerp(tip,.52)+Vector3(.013*side,0,.007)
		var left := spine+Vector3(-.009*side,.016,.016)
		var right := spine-Vector3(.010*side,.017,.015)
		silk.quad(root,left,tip,spine,PORCELAIN if n==0 else LAGOON)
		silk.quad(root,spine,tip,right,PEACOCK if n==0 else INDIGO)
		trim.tube([root,left,tip],[.003,.003,.0004],CHAMPAGNE,6)
	var cuff := []
	for i in STEPS+1:
		var a := TAU*i/STEPS
		cuff.append(Vector3(.048*sin(a),-.372-.018*cos(a),.053*cos(a)))
	trim.tube(cuff,.0045,CHAMPAGNE,6)
	silk.finish()
	trim.finish()
	stone.finish()


func _silk_slipper(parent: Node3D) -> void:
	var silk := Geo.new(parent)
	var trim := Geo.new(parent,"metal")
	# 鞋跟低於足弓，接地面與前掌齊平。跟底一道金屬疊片。
	trim.loft([
		Vector4(-.119,.029,.027,-.040),Vector4(-.110,.029,.027,-.040),
		Vector4(-.101,.027,.026,-.040),Vector4(-.083,.032,.030,-.038),
		Vector4(-.065,.045,.039,-.037),Vector4(-.052,.044,.038,-.037)
	], [BRASS,EDGE,CHAMPAGNE,CHAMPAGNE,BRASS,BRASS],16)
	silk.loft([Vector4(-.120,.001,.001,-.04),Vector4(-.120,.030,.028,-.04),
		Vector4(-.113,.030,.028,-.04)], INDIGO,16)
	var rows := []
	var colors := []
	# 截面依序為縱深、半寬、底面高度和鞋背高度。鞋尖稍微上翹。
	for p: Vector4 in [
		Vector4(-.079,.001,-.045,-.024),Vector4(-.070,.032,-.065,.007),
		Vector4(-.048,.048,-.069,.037),Vector4(-.023,.052,-.069,.050),
		Vector4(.006,.053,-.066,.057),Vector4(.030,.050,-.071,.051),
		Vector4(.057,.051,-.084,.026),Vector4(.087,.058,-.103,-.013),
		Vector4(.116,.066,-.119,-.031),Vector4(.134,.066,-.120,-.038),
		Vector4(.157,.059,-.120,-.043),Vector4(.180,.046,-.116,-.046),
		Vector4(.204,.024,-.108,-.054),Vector4(.216,.003,-.099,-.069)]:
		var ring := []
		var shades := []
		for i in STEPS+1:
			var a := -TAU*i/STEPS
			var v := maxf(0.,(cos(a)+.5)/1.5)
			var y := lerpf(p.z,p.w,v)
			var x := p.y*sin(a)
			ring.append(Vector3(x,y,p.x))
			var tone := PORCELAIN if v>.38 else LILAC
			if p.x>.178-.045*absf(sin(a)): tone = PEACOCK if v>.42 else INDIGO
			if v<.22: tone = INDIGO
			shades.append(tone)
		rows.append(ring)
		colors.append(shades)
	silk.grid(rows,colors)
	for i in STEPS:
		silk.tri(Vector3(0,-.085,.216),rows[-1][i],rows[-1][i+1],INDIGO)
		silk.tri(Vector3(0,-.035,-.079),rows[0][i+1],rows[0][i],LILAC)
	for k: int in [7,STEPS-7]:
		var seam := []
		for row: Array in rows: seam.append(row[k])
		trim.tube(seam,.0029,CHAMPAGNE,6)
	for s: int in [-1,1]:
		trim.tube([Vector3(.049*s,-.069,.175),Vector3(.032*s,-.048,.166),
				Vector3(0,-.045,.178)],[.002,.004,.003],CHAMPAGNE,6)
	silk.finish()
	trim.finish()


func build(j: Dictionary) -> void:
	for s: int in [-1, 1]:
		var suffix := "_r" if s < 0 else "_l"
		_legging(j["thigh" + suffix], s)
		_shaft(j["shin" + suffix], s)
		_foot(j["foot" + suffix])


func build_basic(j: Dictionary) -> void:
	for s: int in [-1, 1]:
		var suffix := "_r" if s < 0 else "_l"
		_legging(j["thigh" + suffix], s, true)
		_trainee(j["shin" + suffix])
		_foot(j["foot" + suffix], true)


func _trainee(parent: Node3D) -> void:
	var leg := Geo.new(parent)
	leg.loft([
		Vector4(-.372,.055,.060,0), Vector4(-.291,.061,.067,-.002),
		Vector4(-.194,.072,.076,-.011), Vector4(-.133,.074,.077,-.012),
		Vector4(-.068,.067,.067,-.006), Vector4(-.036,.063,.071,.002),
		Vector4(.006,.061,.067,.002), Vector4(.030,.043,.049,0)
	], [INK, NAVY, NAVY, BLUE, NAVY, INK, NAVY, NAVY], 20)
	# 折邊隨小腿活動。靴舌下方伸進鞋口，腳尖抬起時仍保留重疊。
	leg.loft([
		Vector4(-.450,.039,.040,0), Vector4(-.424,.065,.070,0),
		Vector4(-.389,.071,.077,.003), Vector4(-.355,.067,.081,.005),
		Vector4(-.334,.070,.080,.003), Vector4(-.290,.071,.076,.003),
		Vector4(-.274,.066,.069,0)
	], [OXBLOOD, LEATHER, HIDE, LEATHER, HIDE, LEATHER, OXBLOOD], 20)
	var fold := []
	for p: Vector3 in [
		Vector3(-.327,.073,.076), Vector3(-.329,.086,.090),
		Vector3(-.324,.090,.093), Vector3(-.275,.087,.091),
		Vector3(-.263,.084,.087), Vector3(-.257,.078,.081),
		Vector3(-.258,.068,.073), Vector3(-.279,.052,.054)]:
		var ring := []
		for k in STEPS + 1:
			var a := TAU*k/STEPS
			ring.append(Vector3(p.y*sin(a), p.x-.009*cos(a)+.005*cos(2.*a+.4), p.z*cos(a)-.003))
		fold.append(ring)
	leg.grid(fold, [OXBLOOD, OXBLOOD, LEATHER, Color("#c67849"), Color("#e6a76e"), HIDE, LEATHER, INK])
	for i in 2:
		var y := -.397 + .030*i
		for s: int in [-1,1]:
			var x := s*.035
			leg.tube([Vector3(-x, y, .073),Vector3(0, y+.014,.088),Vector3(x, y+.026, .074)],
					.0048, OXBLOOD, 6)
	leg.finish()


func _legging(parent: Node3D, s: int, basic := false) -> void:
	var leg := Geo.new(parent)
	var paint := [NAVY, SHADE, MILK, MILK, Color("#e7dbcf"), MILK, MILK, SHADE, NAVY, NAVY, NAVY]
	if basic:
		paint = [INK, NAVY, BLUE, BLUE, NAVY, NAVY, NAVY, NAVY, INK, INK, INK]
	leg.loft([
		Vector4(-.495,.003,.003,0), Vector4(-.478,.046,.046,0),
		Vector4(-.442,.064,.068,.003), Vector4(-.414,.066,.069,.005),
		Vector4(-.375,.067,.070,.002), Vector4(-.314,.073,.076,.003),
		Vector4(-.233,.081,.084,.005), Vector4(-.168,.086,.090,.004),
		Vector4(-.095,.090,.097,-.002), Vector4(.035,.089,.098,-.008),
		Vector4(.079,.034,.038,0)
	], paint, 20)
	if basic:
		leg.finish()
		return
	var band := []
	for i in 6:
		var ring := []
		for k in STEPS + 1:
			var a := TAU * k / STEPS
			var y: float = [-.273,-.265,-.260,-.252,-.213,-.204][i] + .020 * s * sin(a)
			var r := .085 + (y + .233) * .088
			ring.append(Vector3(r*sin(a), y, (r+.004)*cos(a)+.005))
		band.append(ring)
	leg.grid(band, [INK, NAVY, GOLD, NAVY, BLUE, NAVY])
	leg.finish()


# 截面上沿分出雙尖翻領，中間的 V 形開口露出襯裡。
func _lip(a: float, s: int, v: float) -> Vector3:
	var f := cos(a)
	var x := sin(a)
	var peak := .062 * absf(x) + .024 * x * s - .035 * maxf(0., -f)
	var r := .089 + .023 * v
	return Vector3(r * x + .015 * s * v, -.170 + peak + .084 * v, (r+.006)*f - .008)


func _shaft(parent: Node3D, s: int) -> void:
	var hide := Geo.new(parent)
	var trim := Geo.new(parent, "metal")
	hide.loft([
		Vector4(-.453,.040,.045,0), Vector4(-.414,.067,.071,0),
		Vector4(-.376,.071,.069,-.003), Vector4(-.338,.063,.068,0),
		Vector4(-.285,.066,.070,-.004), Vector4(-.209,.076,.081,-.010),
		Vector4(-.145,.083,.086,-.011), Vector4(-.084,.077,.080,-.005),
		Vector4(-.043,.069,.075,-.003), Vector4(.005,.063,.067,0),
		Vector4(.030,.048,.048,0)
	], [INK,NAVY,OXBLOOD,NAVY,NAVY,BLUE,NAVY,INK,SHADE,MILK,MILK], STEPS)
	# 拉長正面皮革裁片，中線壓脊沿脛骨延伸至腳踝。
	var facing := []
	for level: Vector4 in [
		Vector4(-.393,.06,.072,.79),Vector4(-.324,.066,.071,.68),
		Vector4(-.274,.070,.069,.59),Vector4(-.201,.080,.073,.74),
		Vector4(-.126,.086,.080,.88),Vector4(-.085,.080,.079,.98)]:
		var strip := []
		for k in 9:
			var u := (k-4.)/4.
			var a := u * level.w
			strip.append(Vector3(level.y*sin(a),level.x,level.z*cos(a)+.011*(1.-absf(u))))
		facing.append(strip)
	hide.grid(facing,[INK,OXBLOOD,LEATHER,OXBLOOD,LEATHER,INK])
	for k in [0, 8]:
		var piping := []
		for row: Array in facing:
			piping.append(row[k])
		hide.tube(piping,.0034,HIDE,5)
	var cuff := []
	for v: float in [0,.07,.13,.21,.66,.82,.91,.985,1.]:
		var ring := []
		for i in STEPS + 1:
			ring.append(_lip(TAU * i / STEPS, s, v))
		cuff.append(ring)
	hide.grid(cuff, [INK, OXBLOOD, LEATHER, OXBLOOD, LEATHER, HIDE, LEATHER, OXBLOOD, INK])
	trim.tube(cuff[1], .0032, BRASS, 6)
	trim.tube(cuff[-1], .0058, GOLD, 7)
	var lining := []
	for i in STEPS + 1:
		var a := TAU*i/STEPS
		var p := _lip(a, s, 1.)
		lining.append(Vector3(.050*sin(a), p.y-.047, .055*cos(a)))
	hide.grid([cuff[-1], lining], [GARNET, INK])
	# 外側領尖固定一只琺瑯星章。
	var at := _lip(s*PI*.42, s, .52)
	var normal := Vector3(.95*s, -.255, .31).normalized()
	var across := Vector3(.31*s, 0, -.95).normalized()
	var center := at + normal*.016
	var rays := [Vector3.UP*.059, across*.037, Vector3.DOWN*.059, -across*.037]
	for i in 4:
		var p: Vector3 = rays[i]
		var q: Vector3 = rays[(i+1)%4]
		var notch := at + (p+q)*.31 + normal*.006
		trim.tri(center, at+p, notch, EDGE)
		trim.tri(center, notch, at+q, GOLD)
	hide.ellipsoid(center, Vector3(.009,.015,.010),GARNET,8,6)
	# 斜束帶與外踝的銅針扣。
	var belt := []
	for y: float in [-.029,-.022,.017,.023]:
		var row := []
		for i in STEPS + 1:
			var a := TAU * i / STEPS
			row.append(Vector3(.076*sin(a), -.327 + y + s*.021*sin(a), .086*cos(a)))
		belt.append(row)
	hide.grid(belt, [INK,LEATHER,HIDE,OXBLOOD])
	hide.tube(belt[-1],.003,OXBLOOD,5)
	var c := Vector3(.067*s,-.308,.046)
	var axis := Vector3(.014*s,.003,-.027)
	var h := Vector3.UP*.027
	trim.tube([c-axis-h,c+axis-h,c+axis+h,c-axis+h,c-axis-h], .0054, GOLD, 6)
	trim.tube([c+axis,c-axis*.38],.0043,GOLD,6)
	hide.finish()
	trim.finish()


# 由後跟到靴尖逐段定義鞋楦，截面依序為縱深、半寬、大底高度與鞋面高度。
# 腳跟和前掌有兩塊各自接地的厚底，中央收成足弓。
const LAST := [
	Vector4(-.096,.044,-.108,-.015),Vector4(-.088,.065,-.120,.014),
	Vector4(-.066,.073,-.120,.034),Vector4(-.012,.073,-.120,.057),
	Vector4(.016,.072,-.120,.070),Vector4(.026,.071,-.080,.071),
	Vector4(.053,.070,-.084,.057),Vector4(.080,.075,-.097,.035),
	Vector4(.102,.083,-.117,.019),Vector4(.133,.089,-.120,.003),
	Vector4(.168,.085,-.120,-.009),Vector4(.196,.073,-.118,-.016),
	Vector4(.226,.046,-.109,-.027),Vector4(.244,.021,-.103,-.038)
]


func _foot(parent: Node3D, basic := false) -> void:
	var shoe := Geo.new(parent)
	var trim := Geo.new(parent,"metal")
	var rows := []
	var paints := []
	var welt := [[],[]]
	for p: Vector4 in LAST:
		var w := p.y
		var rim := -.055 - .025 * smoothstep(.014,.138,p.x) + .014*smoothstep(.168,.244,p.x)
		var floor_y := p.z
		var dz := p.x
		var high := p.w
		var section := [
			Vector3(0,floor_y,dz),Vector3(.90*w,floor_y,dz),
			Vector3(w,floor_y+.006,dz),Vector3(w,rim-.009,dz),
			Vector3(1.018*w,rim-.005,dz),Vector3(1.018*w,rim,dz),
			Vector3(.92*w,rim+.004,dz),Vector3(.94*w,lerpf(rim,high,.46),dz),
			Vector3(.73*w,lerpf(rim,high,.82),dz),Vector3(.43*w,lerpf(rim,high,.96),dz),
			Vector3(0,high,dz)
		]
		var shades := [INK, INK, INK, NAVY, OXBLOOD, LEATHER, INK, OXBLOOD, LEATHER, HIDE, LEATHER]
		if basic:
			shades = [INK, INK, OXBLOOD, OXBLOOD, LEATHER, HIDE, LEATHER, LEATHER, HIDE, Color("#c27848"), HIDE]
		elif dz > .15:
			shades = [INK, INK, INK, NAVY, OXBLOOD, LEATHER, INK, INK, NAVY, BLUE, NAVY]
		for i in range(9,-1,-1):
			section.append(section[i] * Vector3(-1,1,1))
			shades.append(shades[i])
		welt[0].append(section[5])
		welt[1].append(section[-6])
		rows.append(section)
		paints.append(shades)
	shoe.grid(rows, paints)
	for end: int in [0,-1]:
		var row: Array = rows[end]
		var cap: Vector3 = row[0].lerp(row[10],.50)
		for i in 20:
			var a: Vector3 = row[i]
			var b: Vector3 = row[i+1]
			shoe.tri(cap,a if end else b,b if end else a, LEATHER if basic else (INK if end else OXBLOOD))
	for side: Array in welt:
		if basic:
			shoe.tube(side,.0028, Color("#de9e63"), 5)
		else:
			trim.tube(side,.0028, BRASS, 5)
	# 硬靴尖鉚合鞋面，兩側銅線於中央折成箭頭。
	var tip := []
	for k in range(6,15):
		var r: Vector3 = rows[10][k]
		tip.append(r.lerp(rows[9][k],.77*absf(k-10.)*.25))
	if basic:
		shoe.tube(tip,.0026,LEATHER,6)
	else:
		trim.tube(tip,.0038,GOLD,6)
	for i in 3:
		var z := .075 + .021*i
		var y := .047 - .016*i
		for s: int in [-1,1]:
			var eye := Vector3(s*.052, y-.016,z)
			trim.ellipsoid(eye,Vector3(.008,.006,.008),BRASS if basic else GOLD,8,5)
			shoe.tube([eye, Vector3(0,y-.004,z+.009), Vector3(-s*.052,y-.031,z+.019)],.0048,OXBLOOD if basic else INK,6)
	shoe.finish()
	trim.finish()
