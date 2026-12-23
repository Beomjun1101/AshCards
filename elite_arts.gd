extends RefCounted

# A cast fixes its geometry before the impact. The floor marks and the damage
# test use the same world coordinates even if the player switches targets.
const WINDUP := [0.0,1.35,1.25,1.58,1.28,1.52]
const COOLDOWN := [0.0,4.1,4.2,4.4,4.6,3.75]
const TINT := [Color.WHITE,Color("#a4ebe1"),Color("#a9ceff"),Color("#ed8799"),
	Color("#ff9e47"),Color("#ceadff")]
const HOOK_RADIUS := 0.29
const THORN_RADIUS := 0.61
const BRAND_RADIUS := 0.26
const SHOCK_SPEED := 2.6
const MAX_SHOCK := 4.7

var city: Node
var boss := -1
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
	boss = -1
	cooldown = 0.24
	remaining = 0.0
	after = 0.0
	points.clear()
	radius = 0.0
	wave_hit = false
	for i in city.fight.members.size():
		var m: Dictionary = city.fight.members[i]
		if m.get("elite",0)>0:
			boss = i
			style = m.elite
			m.casting = false
			m.charge = 0.0
			break


func tick(delta: float) -> void:
	if boss<0:
		return
	var m: Dictionary = city.fight.members[boss]
	if m.hp<=0 or city.player_hp<=0 or not city.in_combat:
		if remaining>0:
			_end(m,1.4)
		after = 0.0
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
		m.charge = 1.0-remaining/WINDUP[style]
		if remaining==0.0:
			_release()
			_end(m,COOLDOWN[style] * (0.80 if m.hp*2<=m.max_hp else 1.0))
		return
	cooldown = maxf(0.0,cooldown-delta)
	if cooldown>0 or interrupted or m.windup>0.0 or city.fight.next_swing>0.0:
		return
	if m.pos.distance_to(city.player)>4.15 or not city._has_path(m.pos,city.player):
		return
	_prepare(m)


func _prepare(m: Dictionary) -> void:
	remaining = WINDUP[style]
	m.casting = true
	origin = m.pos
	mark = city.player
	axis = (mark-origin).normalized()
	if axis.is_zero_approx():
		axis = Vector2.UP.rotated(m.heading)
	m.heading = axis.angle()+PI/2
	points.clear()
	# Leave one clear beat before the next ordinary melee attack can start.
	city.fight.next_swing = remaining+0.15
	match style:
		1:
			# End a straight throw at the wall. Sliding along it would bend
			# the marked lane away from the original target.
			var reach := clampf(city.trace(origin,axis).x-0.02,0.01,4.9)
			points.append(origin+axis*reach)
			city.sound.variant("steel",-7,0.56)
		2:
			points.append(origin)
			for side in [-1.0,1.0]:
				var other: Vector2 = city.field._travel(origin,axis.orthogonal()*side*0.96)
				if origin.distance_to(other)>0.3 and city._has_path(other,mark):
					points.append(other)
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
			radius = 0.0
			wave_hit = false
			city.sound.cue("fire")
			city.sound.variant("steel",-12,0.49)
		5:
			city.sound.cue("warning")
			city.sound.cue("bell")


func _end(m: Dictionary, delay: float) -> void:
	m.casting = false
	m.charge = 0.0
	m.recovery = 0.78
	remaining = 0.0
	cooldown = delay


func _inside(p: Vector2) -> bool:
	match style:
		1:
			return p.distance_to(Geometry2D.get_closest_point_to_segment(p,origin,points[0]))<=HOOK_RADIUS
		2:
			for source in points:
				var dir := (mark-source).normalized()
				if dir.is_zero_approx():
					dir = axis
				var local := p-source
				if local.dot(dir)>=0 and absf(local.cross(dir))<0.18 and city._has_path(source,p):
					return true
		3:
			for center in points:
				if center.distance_to(p)<=THORN_RADIUS:
					return true
		4:
			return p.distance_to(origin)<=MAX_SHOCK+0.1 and p.distance_to(origin)>=radius-0.1
		5:
			var local := p-mark
			return local.length()<=2.7 and minf(absf(local.dot(axis)),absf(local.cross(axis)))<=BRAND_RADIUS
	return false


func _hit() -> void:
	if city.fight.iframe>0.0:
		city.fight._perfect()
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
		2:
			for source in points:
				var ray := (mark-source).normalized()
				city.fight.orbs.append({"pos":source,"direction":axis if ray.is_zero_approx() else ray,
					"life":1.6,"arrow":true})
			city.sound.release_arrow()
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
	var inner := radius-0.1
	radius = minf(MAX_SHOCK,radius+delta*SHOCK_SPEED)
	var d := origin.distance_to(city.player)
	if not wave_hit and d>=inner and d<=radius+0.1 and city._has_path(origin,city.player):
		wave_hit = true
		_hit()


func _threatened() -> bool:
	if not _inside(city.player):
		return false
	if style==2:
		return true
	if style==4:
		return city._has_path(origin,city.player)
	return city._has_path(origin,city.player) and city._has_path(mark,city.player)


func hint() -> String:
	if boss<0 or city.fight.members[boss].hp<=0:
		return ""
	if style==4 and after>0 and not wave_hit:
		if not _threatened():
			return ""
		return "지금 회피!  Space" if origin.distance_to(city.player)-radius<0.69 else "불길이 닿을 때  Space"
	if remaining<=0:
		return ""
	if not _threatened():
		return "공격 범위를 벗어났다"
	match style:
		1: return "닻사슬  ·  옆으로 피하세요"
		2: return "거울 일제사격  ·  옆으로 달리세요"
		3: return "가시 봉오리  ·  줄에서 벗어나세요"
		4: return "용광로 파동  ·  불길을 넘어 회피"
		5: return "십자 심판  ·  대각선으로 피하세요"
	return ""


func draw(hud: Control) -> void:
	if boss<0 or (remaining<=0 and after<=0) or city.player_hp<=0 or city.fight.members[boss].hp<=0:
		return
	var charge: float = 1.0-remaining/WINDUP[style]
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
	match style:
		1:
			_lane(hud,origin,points[0],HOOK_RADIUS,tone,charge,flash)
		2:
			for source in points:
				var color := Color(tone,0.4+0.44*charge)
				if source!=origin:
					var side := axis.orthogonal()*0.146
					for d in [-1.0,1.0]:
						_line(hud,source,source+side*d,0.12,0.43,color,2)
						_line(hud,source,source+side*d,0.73,0.43,color,2)
					_glyph(hud,source,0.43,3+roundi(4*charge),tone)
				for i in 10:
					var t := fposmod(charge+i*0.1,1.0)
					_glyph(hud,source.lerp(mark,t),0.421,1,Color(tone,(1.0-t)*0.75))
		3:
			for center in points:
				_ring(hud,center,THORN_RADIUS,tone,charge,flash)
		4:
			if remaining>0:
				_ring(hud,origin,0.74-0.54*charge,tone,charge,0)
			else:
				_ring(hud,origin,radius,tone,1.0,1.0)
		5:
			for dir in [axis,axis.orthogonal()]:
				_lane(hud,mark-2.7*dir,mark+2.7*dir,BRAND_RADIUS,tone,charge,flash)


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
