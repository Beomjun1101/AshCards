extends RefCounted

# A cast fixes its geometry before the impact. The floor marks and the damage
# test use the same world coordinates even if the player switches targets.
const WINDUP := [1.27,1.35,1.25,1.58,1.28,1.52]
const COOLDOWN := [4.6,4.1,4.2,4.4,4.6,3.75]
const TINT := [Color("#83e4c7"),Color("#a4ebe1"),Color("#a9ceff"),Color("#ed8799"),
	Color("#ff9e47"),Color("#ceadff")]
const HOOK_RADIUS := 0.29
const THORN_RADIUS := 0.61
const BRAND_RADIUS := 0.26
const SHOCK_SPEED := 2.6
const MAX_SHOCK := 4.7

const ASCENSION := 0.64
const EPITHET := ["망자의 합창","닻의 원무","거울 회랑","두 번 피는 장미","용광로 역류","쌍검의 심판"]
const CHAIN_WIDTH := 0.38

var city: Node
var boss := -1
var phase := 1
var rising := 0.0
var awakened_time := 0.0
var duration := 1.0
var echo := false
var broadside := false
var reach := 0.0
var destinations: Array[Vector2] = []
var style := 0
var cooldown := 0.0
var remaining := 0.0
var after := 0.0
var origin := Vector2.ZERO
var mark := Vector2.ZERO
var axis := Vector2.ZERO
var points: Array[Vector2] = []
var radius := 0.0
var wave_hit := false


func reset(game: Node) -> void:
	city = game
	style = 0
	phase = 1
	rising = 0.0
	awakened_time = 0.0
	echo = false
	broadside = false
	destinations.clear()
	boss = -1
	cooldown = 0.24
	remaining = 0.0
	after = 0.0
	points.clear()
	radius = 0.0
	wave_hit = false
	for i in city.fight.members.size():
		var m: Dictionary = city.fight.members[i]
		if m.get("elite",0)>0 or (city.chapter==0 and m.kind==2):
			boss = i
			style = m.elite
			m.casting = false
			m.ascended = false
			m.charge = 0.0
			break


func phase_label() -> String:
	if boss<0 or city.fight.members[boss].hp<=0:
		return ""
	return "   %d단계" % phase


# A single threshold crossing, regardless of multi-hit cards or damage
# over time. Overkill goes through. There is no second health bar.
func on_damage(m: Dictionary) -> void:
	if boss<0 or not is_same(m,city.fight.members[boss]):
		return
	if m.hp<=0:
		rising = 0.0
		remaining = 0.0
		after = 0.0
		m.casting = false
		m.charge = 0.0
		return
	if phase==2 or m.hp*2>m.max_hp:
		return
	phase = 2
	m.ascended = true
	rising = ASCENSION
	remaining = 0.0
	after = 0.0
	echo = false
	cooldown = 0.0
	m.casting = false
	m.charge = 0.0
	# The player's existing counterplay against resurrection must survive
	# the transition. Other tells stop before their geometry is replaced.
	if not city.fight.chanting:
		m.windup = 0.0


func _ascend(m: Dictionary,delta: float) -> void:
	if city.fight.chanting:
		return
	if rising==ASCENSION:
		city.sound.cue("bell" if style in [0,5] else "warning")
		city.sound.variant("rime" if style in [0,2,3] else "steel",-9,0.68)
		city.fight.next_swing = maxf(city.fight.next_swing,ASCENSION)
	# Brief power-up. Leave the player able to attack, move or stun.
	m.casting = true
	m.windup = 0.0
	rising = maxf(0.0,rising-delta)
	m.charge = sin((1.0-rising/ASCENSION)*PI)*0.54
	if rising==0.0:
		m.casting = false
		m.charge = 0.0
		m.recovery = 0.21


func tick(delta: float) -> void:
	if boss<0:
		return
	var m: Dictionary = city.fight.members[boss]
	if m.hp<=0 or city.player_hp<=0 or not city.in_combat:
		if remaining>0 or m.casting:
			_end(m,1.4)
		after = 0.0
		return
	# Checkpoints restore HP without dealing a hit.
	if phase==1 and m.hp*2<=m.max_hp:
		on_damage(m)
	if style==0 and phase==1:
		return
	if phase==2:
		awakened_time += delta
	if rising>0.0:
		_ascend(m,delta)
		if rising>0.0:
			return
	var old: int = city.fight.actor
	city.fight.actor = boss
	var interrupted: bool = m.stun>0 or city.fight.chanting or city.field.active("disarmed")
	city.fight.actor = old
	if after>0:
		after = maxf(0.0,after-delta)
		if style==4:
			_sweep(delta)
	if remaining>0:
		if interrupted:
			_end(m,2.2)
			city.sound.variant("rime",-12,0.78)
			return
		remaining = maxf(0.0,remaining-delta)
		m.charge = 1.0-remaining/duration
		if remaining==0.0:
			_release()
			if phase==2 and not echo and style in [3,5] and city.player_hp>0 and city._has_path(m.pos,city.player):
				_prepare(m,true)
			else:
				_end(m,COOLDOWN[style])
		return
	cooldown = maxf(0.0,cooldown-delta)
	if cooldown>0 or interrupted or m.windup>0.0 or city.fight.next_swing>0.0:
		return
	if m.pos.distance_to(city.player)>4.15 or not city._has_path(m.pos,city.player):
		return
	_prepare(m)


func _prepare(m: Dictionary, second := false) -> void:
	# The second strike never comes before the unupgraded dodge recharges.
	echo = second
	duration = 1.88 if second else WINDUP[style]
	remaining = duration
	after = 0.0
	m.casting = true
	m.charge = 0.0
	origin = m.pos
	if not second:
		mark = city.player
		axis = (mark-origin).normalized()
		if axis.is_zero_approx():
			axis = Vector2.UP.rotated(m.heading)
	elif style==3:
		# The widow hunts the new position. The regent instead turns his
		# blades around the original execution mark.
		mark = city.player
		axis = axis.orthogonal()
	else:
		axis = axis.rotated(PI/4)
	m.heading = (mark-origin).angle()+PI/2
	points.clear()
	destinations.clear()
	city.fight.next_swing = remaining+0.15
	match style:
		0:
			_choir()
			city.sound.cue("warning")
		1:
			if phase==2:
				reach = maxf(0.33,origin.distance_to(mark))
			else:
				reach = clampf(city.trace(origin,axis).x-0.02,0.01,4.9)
				points.append(origin+axis*reach)
			city.sound.variant("steel",-7,0.56)
		2:
			_mirrors()
			city.sound.enemy_attack(4,true)
			city.sound.variant("rime",-9,1.32)
		3:
			points.append(mark)
			for side in [-1.0,1.0]:
				var bud: Vector2 = mark+axis*side*0.92
				if not city._blocked(bud,0.1) and city._has_path(mark,bud):
					points.append(bud)
			city.sound.cue("trap")
			city.sound.variant("blade",-10,0.54)
		4:
			radius = MAX_SHOCK if phase==2 else 0.0
			wave_hit = false
			city.sound.cue("fire")
			city.sound.variant("steel",-12,0.49)
		5:
			city.sound.cue("warning")
			city.sound.cue("bell")


func _choir() -> void:
	# A dead guard still has a voice. Never spawn an invisible shot behind
	# cover or directly on the player. The fallback is a spectral flank.
	points.append(origin)
	destinations.append(mark)
	for i in [1,2]:
		var p: Vector2 = city.fight.members[i].pos if i<city.fight.members.size() else Vector2.INF
		if p.distance_to(mark)<0.95 or p.distance_to(mark)>4.1 or not city._has_path(mark,p):
			p = city.field._travel(origin,axis.orthogonal()*(0.81 if i==1 else -0.81))
			if not city._has_path(mark,p):
				p = origin
		points.append(p)
		destinations.append(mark)


func _mirrors() -> void:
	broadside = false
	if phase==2:
		# Flank the previous player position from both sides. A narrow
		# alley may allow only one side. Keep a full release tell either way.
		for i in [-1,0,1]:
			var goal := mark+axis*float(i)*0.35
			if city._blocked(goal,0.08) or not city._has_path(mark,goal):
				continue
			for side in [-1.0,1.0]:
				var dir: Vector2 = axis.orthogonal()*side
				var width := minf(1.48,city.trace(goal,dir).x-0.13)
				if width<0.63:
					continue
				var p := goal+dir*width
				if not city._has_path(mark,p):
					continue
				points.append(p)
				destinations.append(goal)
				if i==0:
					broadside = true
	if broadside:
		return
	points.clear()
	destinations.clear()
	points.append(origin)
	destinations.append(mark)
	for side in [-1.0,1.0]:
		var other: Vector2 = city.field._travel(origin,axis.orthogonal()*side*0.96)
		if origin.distance_to(other)>0.3 and city._has_path(other,mark):
			points.append(other)
			destinations.append(mark)


func _direction(i: int) -> Vector2:
	var ray := (destinations[i]-points[i]).normalized()
	return axis if ray.is_zero_approx() else ray


func _end(m: Dictionary, delay: float) -> void:
	m.casting = false
	m.charge = 0.0
	m.recovery = 0.78
	remaining = 0.0
	cooldown = delay


func _inside(p: Vector2) -> bool:
	match style:
		1:
			if phase==2:
				return absf(p.distance_to(origin)-reach)<=CHAIN_WIDTH
			return p.distance_to(Geometry2D.get_closest_point_to_segment(p,origin,points[0]))<=HOOK_RADIUS
		0,2:
			for i in points.size():
				var source := points[i]
				var dir := _direction(i)
				var local := p-source
				if local.dot(dir)>=0 and absf(local.cross(dir))<0.18 and city._has_path(source,p):
					return true
		3:
			for center in points:
				if center.distance_to(p)<=THORN_RADIUS:
					return true
		4:
			var d := p.distance_to(origin)
			return d<=radius+0.1 if phase==2 else d<=MAX_SHOCK+0.1 and d>=radius-0.1
		5:
			var local := p-mark
			return local.length()<=2.7 and minf(absf(local.dot(axis)),absf(local.cross(axis)))<=BRAND_RADIUS
	return false


func _hit() -> void:
	if city.fight.iframe>0.0:
		city.fight._perfect(style==4 and phase==2)
		return
	var before: int = city.player_hp
	city.field.wound(false)
	if style==1 and city.player_hp>0 and city.player_hp<before and not city.field.active("anchor"):
		city.player = city.field._travel(city.player,(origin-city.player).limit_length(0.48))


func _release() -> void:
	after = 0.32
	match style:
		1:
			city.sound.variant("steel",-7,0.78)
		0,2:
			for i in points.size():
				city.fight.orbs.append({"pos":points[i],"direction":_direction(i),
					"life":1.6 if style==2 else 2.65,"arrow":style==2})
			if style==2:
				city.sound.release_arrow()
			else:
				city.sound.cue("orb")
			return
		3:
			city.sound.variant("blade",-7,0.73)
			city.sound.cue("trap")
		4:
			city.sound.variant("impact",-6,0.62)
			after = MAX_SHOCK/SHOCK_SPEED
			return
		5:
			city.sound.variant("impact",-8,0.79)
			city.sound.variant("rime",-9,0.67)
	if _threatened():
		_hit()


func _sweep(delta: float) -> void:
	var previous := radius
	radius = move_toward(radius,0.0 if phase==2 else MAX_SHOCK,delta*SHOCK_SPEED)
	var inner := minf(radius,previous)-0.1
	var outer := maxf(radius,previous)+0.1
	var d := origin.distance_to(city.player)
	if not wave_hit and d>=inner and d<=outer and city._has_path(origin,city.player):
		wave_hit = true
		_hit()


func _threatened() -> bool:
	if not _inside(city.player):
		return false
	if style in [0,2]:
		return true
	if style==4:
		return city._has_path(origin,city.player)
	return city._has_path(origin,city.player) and city._has_path(mark,city.player)


func hint() -> String:
	if boss<0 or city.fight.members[boss].hp<=0:
		return ""
	if rising>0:
		return "각성   ·   "+EPITHET[style]
	if style==4 and after>0 and not wave_hit:
		if not _threatened():
			return ""
		var gap := absf(origin.distance_to(city.player)-radius)
		if gap<0.69:
			return "지금 회피!  Space"
		return "바깥에서 밀려오는 불길" if phase==2 else "불길이 닿을 때  Space"
	if remaining<=0:
		return ""
	if not _threatened():
		return "공격 범위를 벗어났다"
	if phase==2:
		match style:
			0: return "망자의 합창  ·  혼령 사이로 회피"
			1: return "닻의 원무  ·  원 안팎으로 이동"
			2:
				if broadside:
					return "거울 회랑  ·  앞뒤로 이동"
			3: return "두 번째 개화  ·  앞뒤로 이동" if echo else "첫 개화  ·  옆으로 피하세요"
			4: return "불길이 바깥에서 안으로 밀려옵니다"
			5: return "두 번째 심판  ·  칼날이 회전했다" if echo else "첫 심판  ·  대각선으로 회피"
	match style:
		1: return "닻사슬  ·  옆으로 피하세요"
		2: return "거울 일제사격  ·  옆으로 달리세요"
		3: return "가시 봉오리  ·  줄에서 벗어나세요"
		4: return "용광로 파동  ·  불길을 넘어 회피"
		5: return "십자 심판  ·  대각선으로 피하세요"
	return ""


func _aura(hud: Control, m: Dictionary) -> void:
	var at: Vector2 = m.render_pos
	if not city._has_path(city.render_player,at):
		return
	var burst := 1.0-rising/ASCENSION
	var crest: float = m.get("crest",0.86)
	for i in 13:
		var age := fposmod(awakened_time*0.74+i*0.19,1.0)
		var angle := i*2.4+awakened_time*2.4
		var point := at+Vector2.from_angle(angle)*(0.19+0.105*age)
		_glyph(hud,point,0.06+age*crest,1,Color(TINT[style],(1.0-age)*0.86))
	if rising<=0.0 or city.fight.chanting:
		return
	for i in 20:
		var dir := Vector2.from_angle(i*TAU/20.0+burst*1.37)
		var height := (0.17+0.6*burst)*crest
		var point := at+dir*(0.14+0.37*sin(burst*PI))
		_line(hud,point,point,height*0.47,height,Color(TINT[style],1.0-burst),2)
		_glyph(hud,point,height,2,Color(hud.PAPER,1.0-burst))


func draw(hud: Control) -> void:
	if boss<0 or city.player_hp<=0 or city.fight.members[boss].hp<=0:
		return
	if phase==2:
		_aura(hud,city.fight.members[boss])
	if remaining<=0 and after<=0:
		return
	var charge := 1.0-remaining/duration
	var flash := clampf(after/0.32,0,1)
	var tone: Color = TINT[style].lerp(Color.WHITE,0.25*charge)
	if remaining>0:
		# The central meter remains legible when a ground mark falls below the camera.
		var meter: Color = hud.CORAL if _threatened() else hud.JADE
		hud._rect(187,44,106,5,hud.INK)
		hud._rect(188,45,104,3,Color(meter,0.18))
		var progress := roundf(52*charge)
		hud._rect(188,45,progress,3,meter)
		hud._rect(292-progress,45,progress,3,meter)
		hud._rect(239,44,2,5,hud.PAPER)
		if phase==2 and style in [3,5]:
			for i in 2:
				hud._rect(296+i*5,45,3,3,hud.PAPER if int(echo)==i else hud.BROWN)
	match style:
		1:
			if phase==2:
				_chain(hud,tone,charge,flash)
			else:
				_lane(hud,origin,points[0],HOOK_RADIUS,tone,charge,flash)
		0,2:
			for i in points.size():
				var source := points[i]
				var color := Color(tone,0.4+0.44*charge)
				if source!=origin:
					var side := _direction(i).orthogonal()*0.146
					for d in [-1.0,1.0]:
						_line(hud,source,source+side*d,0.12,0.43,color,2)
						_line(hud,source,source+side*d,0.73,0.43,color,2)
					_glyph(hud,source,0.43,3+roundi(4*charge),tone)
				for j in 10:
					var t := fposmod(charge+j*0.1,1.0)
					_glyph(hud,source.lerp(destinations[i],t),0.421,1,Color(tone,(1.0-t)*0.75))
		3:
			for center in points:
				_ring(hud,center,THORN_RADIUS,tone,charge,flash)
		4:
			if remaining>0:
				_ring(hud,origin,0.74-0.54*charge,tone,charge,0)
				if phase==2:
					_ring(hud,origin,MAX_SHOCK,tone,charge,0)
			else:
				_ring(hud,origin,radius,tone,1.0,1.0)
		5:
			for dir in [axis,axis.orthogonal()]:
				_lane(hud,mark-2.7*dir,mark+2.7*dir,BRAND_RADIUS,tone,charge,flash)


func _chain(hud: Control,tone: Color,charge: float,flash: float) -> void:
	# Show both edges of the annulus. Two flukes spin around the fixed hub.
	for edge in [reach+CHAIN_WIDTH,reach-CHAIN_WIDTH]:
		if edge>0.0:
			_ring(hud,origin,edge,tone,charge,flash)
	for signum in [-1.0,1.0]:
		var dir := axis.rotated(charge*TAU)*float(signum)
		var hook := origin+dir*reach
		if not city._has_path(city.player,hook):
			continue
		for j in 15:
			var t := (j+1)/15.0
			_glyph(hud,origin.lerp(hook,t),0.34-sin(t*PI)*0.11,1,tone)
		_glyph(hud,hook,0.34,4,hud.PAPER)
		for d in [-1,1]:
			_line(hud,hook,hook+dir.orthogonal()*0.13*d,0.34,0.23,tone,3)


func _glyph(hud: Control, at: Vector2, h: float, size: int, tone: Color) -> void:
	var p: Vector2 = hud._screen(at,h)
	if not p.is_finite() or not Rect2(-8,-8,496,286).has_point(p):
		return
	hud._rect(p.x-size-1,p.y-size-1,2*size+3,2*size+3,Color(tone,tone.a*0.23))
	hud._rect(p.x-size,p.y-size,2*size+1,2*size+1,tone)


func _line(hud: Control, a: Vector2, b: Vector2, low: float, high: float, tint: Color, width: int) -> void:
	var start: Vector2 = hud._screen(a,low)
	var end: Vector2 = hud._screen(b,high)
	if start.is_finite() and end.is_finite():
		hud.draw_line(start,end,tint,width)


func _lane(hud: Control, start: Vector2, end: Vector2, width: float, tone: Color,
		charge: float, flash: float) -> void:
	var side := (end-start).normalized().orthogonal()*width
	var rim := Color(tone,0.44+charge*0.32)
	for i in 20:
		var a := start.lerp(end,i/20.0)
		var b := start.lerp(end,(i+1)/20.0)
		if not city._has_path(city.player,a):
			continue
		for d in [-1.0,1.0]:
			_line(hud,a+side*d,b+side*d,0.028,0.028,rim,2)
			if i%3==0:
				_line(hud,a+side*d,b,0.028,0.032,rim,1)
		if flash>0:
			_line(hud,a,b,0.42*flash,0.42*flash,Color(tone,flash),4)
			_line(hud,a,a,0.02,0.48*flash,Color(tone,flash*0.6),2)
		elif i<=charge*20:
			_glyph(hud,a,0.10+charge*0.22,1,tone)


func _ring(hud: Control, center: Vector2, r: float, tone: Color, charge: float, flash: float) -> void:
	var count := clampi(ceili(r*26),20,60)
	for i in count:
		var a := center+Vector2.from_angle(i*TAU/count)*r
		var b := center+Vector2.from_angle((i+1)*TAU/count)*r
		if not city._has_path(city.player,a):
			continue
		var lift := 0.035+0.12*charge+flash*0.34
		var tip := lift*(0.85+sin(i*2.4+charge*6+radius*4)*0.15)
		_line(hud,a,b,0.032,0.032,Color(tone,0.84),2)
		var top := a.lerp(center,0.11 if style==3 else 0.0)
		_line(hud,a,top,0.03,tip,Color(tone,0.28+0.44*flash),2)
		_glyph(hud,top,tip,1,tone)
		if style==4 and flash>0:
			_line(hud,a,b,0.27,0.27,Color(tone,0.75),4)
