extends RefCounted

# An encounter owns its enemies, including status effects, patrol paths and hit reactions.
# The selected enemy and the recipient of a previously fired spell need not be the same.
const NAMES := ["골목의 그림자", "석교의 창병", "마지막 종지기", "잿빛 도적", "잿빛 궁수", "철갑 보초"]
const SPEED := [0.78,0.68,0.76,0.96,0.61,0.59]
const RANGE := [0.50,0.85,0.69,0.49,2.95,0.61]
const WINDUP := [0.70,0.87,0.92,0.60,1.02,0.96]
# Story chapter, name, then actors as (kind, hp, x, y).
const WAVES := [
	[0,"골목의 그림자",[[0,6,11.0,20.22]]],
	[0,"장터의 매복",[[3,5,15.66,21.44],[4,4,16.65,22.18]]],
	[1,"석교 수비대",[[1,11,25.48,22.46],[3,5,25.08,21.62],[4,5,26.65,23.05]]],
	[1,"안개 속 추격자",[[3,6,32.8,22.71],[3,6,32.42,21.66]]],
	[1,"세관의 방패벽",[[5,9,39.6,21.68],[4,6,40.53,22.65],[5,8,40.38,21.03]]],
	[2,"수도원 전위대",[[1,10,42.08,14.54],[3,7,41.48,15.24],[3,7,43.06,15.4],[4,6,42.56,13.57]]],
	[2,"사령술사 · 마지막 종지기",[[2,28,42.5,9.38],[5,10,41.4,10.31],[4,8,43.72,9.78]]]
]
const Bestiary = preload("res://bestiary.gd")
var arts := preload("res://elite_arts.gd").new()
var rule := ""
var blessed_slot := -1
var hazard_cd := 0.0
var hazards: Array[Dictionary] = []
var city: Node
var members: Array[Dictionary] = []
var orbs: Array[Dictionary] = []
var target := 0
var actor := -1
var current: Dictionary:
	get: return members[actor if actor>=0 else target]
var wave := 0
var title := ""
var dodge_cd := 0.0
var iframe := 0.0
var hurt := 0.0
var attack_cd := 0.0
var manual := 0.0
var next_swing := 0.0
var dash := Vector2.ZERO
var dash_time := 0.0
var counter := 0.0
var kills := 0
var perfects := 0
var earned := 0
var shot_index := -1
var alert := 0.0
const RITUAL_TIME := 2.0
const BREAK_DAMAGE := 4
var ritual_used := false
var chanting := false
var break_left := 0


func begin(game: Node, index: int) -> void:
	city = game
	if chanting:
		city.sound.ritual(false)
	chanting = false
	ritual_used = false
	wave = index
	var pack: Array = city.encounters[index]
	rule = pack[6] if city.chapter>0 else ""
	blessed_slot = -1
	if city.in_trial:
		for i in 5:
			var slot: int = (pack[4]*3+i+city.chapter)%5
			if city.loadout.card_at(slot)!=null:
				blessed_slot = slot
				break
	hazard_cd = 2.5
	hazards.clear()
	title = pack[1]
	city.stage = pack[0]
	members.clear()
	orbs.clear()
	target = 0
	actor = -1
	shot_index = -1
	dodge_cd = 0.0
	iframe = 0.0
	hurt = 0.0
	attack_cd = 0.0
	manual = 0.0
	next_swing = 0.0
	dash_time = 0.0
	counter = 0.0
	alert = 0.0
	city.in_combat = false
	for row in pack[2]:
		var kind: int = row[0]
		var hp: int = 24 if city.practice_id>0 else row[1]
		var pos := Vector2(row[2],row[3])
		var elite: int = row[4] if row.size()>4 else 0
		var label: String = city.Campaign.LORDS[elite] if elite else NAMES[kind]
		if rule=="banner" and members.is_empty():
			label = "기수 · "+label
		var heading: float = (city.player-pos).angle()+PI*0.5
		var history: Array[Vector2] = []
		members.append({"kind":kind,"undead":false,"name":label,"elite":elite,"mirror":rule=="mirror","pos":pos,"spawn":pos,"prev":pos,"render_pos":pos,
			"hp":hp,"max_hp":hp,"windup":0.0,"windup_max":WINDUP[kind],"heading":heading,
			"recovery":members.size()*0.36,"stride":0.0,"gait":0.0,"flash":0.0,"damage":0,
			"slow":0.0,"stun":0.0,"tracks":history,"patrol":1.8,"sign":-1,"ranged":false,
			"aim":Vector2.ZERO,"route_cd":0.0,"detour":pos,"attack":0})
		Bestiary.assign(members.back(),city.chapter)
	arts.reset(city)
	if city.practice_id>0:
		title = "연습 · R 복귀"


func alive() -> int:
	var n := 0
	for m in members:
		if m.hp>0:
			n += 1
	return n


func project(alpha: float) -> void:
	for m in members:
		m.render_pos = m.prev.lerp(m.pos,alpha)


func _clear(m: Dictionary) -> bool:
	return m.hp>0 and city._has_path(city.player,m.pos)


func cycle() -> void:
	for offset in range(1,members.size()+1):
		var i := (target+offset)%members.size()
		if _clear(members[i]):
			target = i
			manual = 2.5
			return


func pick() -> void:
	if manual>0 and _clear(members[target]):
		return
	var aim: Vector2 = Vector2.UP.rotated(city.angle)
	var best := INF
	for i in members.size():
		var m := members[i]
		if m.hp<=0:
			continue
		var v: Vector2 = m.pos-city.player
		var score := v.length()
		if city.in_combat:
			score = score*0.17 + 2.8*(1.0-aim.dot(v.normalized()))
			if not _clear(m):
				score += 12
		if i==target:
			score -= 0.09
		if score<best:
			best = score
			target = i


func aimable() -> bool:
	if not _clear(current):
		return false
	var v: Vector2 = current.pos-city.player
	return v.length()<4.7 and (manual>0 or Vector2.UP.rotated(city.angle).dot(v.normalized())>0.60)


func dodge_duration() -> float:
	return (1.25 if 2 in city.gifts else 1.6)-0.10*city.gear[2]


func dodge() -> void:
	if dodge_cd>0 or city.field.active("caught"):
		return
	var x := int(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-int(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	var y := int(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-int(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	dash = (Vector2(x,y).normalized() if x or y else Vector2.DOWN).rotated(city.angle)
	iframe = 0.32
	dash_time = 0.19
	dodge_cd = dodge_duration()
	city.sound.cue("dodge")
	for m in members:
		if m.hp>0 and m.windup>0.0 and m.windup<=0.24 and not m.ranged and city.player.distance_to(m.pos)<(Bestiary.REACH[m.species] if m.get("species",0)>0 else RANGE[m.kind])+0.23:
			_perfect()
			break


func _perfect(shock := false) -> void:
	if counter>0.0:
		return
	counter = 1.8
	perfects += 1
	city.loot.feats.perfect(city,shock)
	for i in 5:
		city.cooldowns[i] = maxf(0.0,city.cooldowns[i]-(3.0 if 5 in city.gifts else 1.0))
	city.field.tell("절묘한 회피 · 반격 피해 +2",1.45)
	city.sound.cue("parry")


func step_dash(delta: float) -> void:
	var t := minf(dash_time,delta)
	city.player = city.field._travel(city.player,dash*t*4.35)
	city.velocity = Vector2.ZERO
	dash_time -= t


func bonus() -> int:
	if counter<=0:
		return 0
	counter = 0
	return 2


func basic() -> void:
	if attack_cd>0.0 or city.active_cast_slot>=0 or not city.in_combat or city.player_hp<=0:
		return
	pick()
	if not aimable():
		return
	attack_cd = 0.52-0.045*city.gear[0]
	var extra := bonus()
	var power: int = (2 if 0 in city.gifts else 1) + extra
	if current.mirror:
		current.mirror = false
		city.sound.variant("rime",-8,1.32)
	if current.kind==5 and current.windup>0:
		# The shield comes down to swing.
		power += 1
	city.sound.cue("dart")
	city.strike_from = city.player + Vector2(0.14,-0.2).rotated(city.angle)
	city.strike_to = current.pos
	city.strike_time = 0.135
	city._damage_enemy(power)


func _orb(m: Dictionary, angle: float) -> void:
	orbs.append({"pos":m.pos,"direction":m.aim.rotated(angle),"life":2.65,"arrow":m.kind==4})


func _move_orbs(delta: float) -> void:
	for i in range(orbs.size()-1,-1,-1):
		var orb := orbs[i]
		orb.life -= delta
		var next: Vector2 = orb.pos+orb.direction*delta*(4.08 if orb.arrow else 2.68)
		if orb.life<=0 or not city._has_path(orb.pos,next):
			orbs.remove_at(i)
			continue
		orb.pos = next
		if city.player.distance_to(next)<0.18:
			orbs.remove_at(i)
			if iframe>0:
				_perfect()
			else:
				city.field.wound(false)


func _advance(m: Dictionary, direction: Vector2, speed: float, delta: float) -> void:
	if city.field.active("root") or direction.is_zero_approx():
		return
	if rule=="rush" and alive()==1:
		speed *= 1.85
	if m.slow>0:
		speed *= 0.36
	if city.field.active("wet"):
		speed *= 0.73
	var drift := direction
	for other in members:
		if other.hp<=0 or other==m:
			continue
		var gap: Vector2 = m.pos-other.pos
		if gap.length_squared()<0.20:
			drift += gap.normalized()*maxf(0.0,1.0-gap.length()/0.45)*3.2
	var pos: Vector2 = city._slide(m.pos,drift.limit_length(1.0)*speed*delta,0.15)
	var distance: float = pos.distance_to(m.pos)
	m.pos = pos
	m.gait += distance*23.0
	m.stride = move_toward(m.stride,sin(m.gait)*minf(distance*24.0,0.43),delta*4.0)


func _navigate(m: Dictionary, dest: Vector2, delta: float, speed: float) -> void:
	var toward: Vector2 = dest-m.pos
	if not city._has_path(m.pos,dest) or not city.field.crossable(m.pos,dest):
		if m.route_cd<=0 or m.pos.distance_to(m.detour)<0.14:
			var path: PackedVector2Array = city.field.directions(dest,m.pos)
			m.detour = path[1] if path.size()>1 else dest
			m.route_cd = 0.48
		toward = m.detour-m.pos
	_advance(m,toward.normalized(),speed,delta)


func _patrol(m: Dictionary, delta: float) -> void:
	m.patrol -= delta
	if m.patrol>0:
		return
	var axis := Vector2.RIGHT if wave in [0,5,6] else Vector2.DOWN
	var goal: Vector2 = m.spawn+axis*m.sign*(0.54 if wave==0 else 0.17)
	var dir: Vector2 = goal-m.pos
	if dir.length()<0.08:
		m.sign *= -1
		m.patrol = 0.94
	else:
		m.heading = lerp_angle(m.heading,dir.angle()+PI*0.5,delta*5.0)
		_navigate(m,goal,delta,0.40)


func interrupt_ritual(damage: int) -> void:
	if not chanting:
		return
	break_left -= damage
	if break_left<=0 or members[0].hp<=0:
		chanting = false
		city.loot.feats.interrupt(city)
		city.sound.ritual(false)
		members[0].windup = 0.0
		members[0].recovery = 1.35
		city.sound.variant("rime",-8,0.8)
		city.field.tell("사령술 차단 · 부활을 막았다",1.6)


func awaken(m: Dictionary) -> void:
	m.undead = true
	m.name = "망령 · " + (Bestiary.NAMES[m.species] if m.get("species",0)>0 else NAMES[m.kind])
	m.max_hp = 4
	m.hp = 4
	m.windup = 0.0
	m.flash = 0.0
	m.recovery = 0.86
	m.stun = 0.0
	m.slow = 0.0


func _necromancy(m: Dictionary,delta: float) -> bool:
	if not chanting:
		if ritual_used or alive()==members.size() or m.windup>0.0 or not city.in_combat or m.stun>0:
			return false
		ritual_used = true
		chanting = true
		break_left = BREAK_DAMAGE
		m.windup_max = RITUAL_TIME
		m.windup = RITUAL_TIME
		m.ranged = true
		city.sound.ritual(true)
		city.field.tell("2초 안에 집중 공격!",0.9)
	if m.stun>0 or city.field.active("disarmed") or m.windup<=0.0:
		interrupt_ritual(BREAK_DAMAGE)
		return true
	m.windup = maxf(0.0,m.windup-delta)
	if m.windup<=0.0:
		chanting = false
		city.sound.ritual(false)
		for ally in members:
			if ally.hp<=0:
				awaken(ally)
		m.recovery = 0.6
		city.sound.cue("bell")
		city.sound.variant("impact",-8,0.61)
		city.field.tell("죽은 호위가 망령으로 일어났다",2.0)
	return true


func _enemy_turn(m: Dictionary, delta: float) -> void:
	if m.get("casting",false):
		return
	m.recovery = maxf(0.0,m.recovery-delta)
	m.route_cd -= delta
	m.stride = move_toward(m.stride,0.0,delta*1.4)
	if m.kind==2 and _necromancy(m,delta):
		return
	if m.stun>0.0 or city.field.divert(delta) or city.hidden_time>0:
		m.windup = 0.0
		return
	if not city.in_combat:
		m.windup = 0.0
		_patrol(m,delta)
		return
	var offset: Vector2 = city.player-m.pos
	var d := offset.length()
	var facing := offset.normalized()
	var can_see: bool = city._has_path(m.pos,city.player)
	var kind: int = m.kind
	if m.get("species",0)>0:
		Bestiary.turn(self,m,delta,d,facing,can_see)
		return
	if m.windup>0:
		m.windup = maxf(0,m.windup-delta)
		if m.windup==0:
			m.recovery = [1.48,1.42,1.08,1.38,1.96,1.67][kind]
			if city.field.active("disarmed"):
				return
			if m.ranged:
				if kind==4:
					city.sound.release_arrow()
				else:
					city.sound.cue("orb")
				_orb(m,0)
				if rule=="volley" and kind==4:
					_orb(m,0.18 if m.attack%2 else -0.18)
				if kind==2 and m.hp<=m.max_hp*0.5:
					_orb(m,-0.28)
					_orb(m,0.28)
			elif can_see and d<RANGE[kind]+0.12 and m.aim.dot(facing)>0.48:
				city.field.wound(true)
		return
	m.heading = lerp_angle(m.heading,offset.angle()+PI*0.5,minf(1.0,delta*9.0))
	var ranged: bool = kind==4 or (kind==2 and (d>0.85 or m.attack%2==1))
	var reach: float = 3.7 if ranged else RANGE[kind]
	if can_see and d<=reach:
		if ranged and d<1.1 and m.recovery>0.25:
			_advance(m,-facing,0.58,delta)
		if m.recovery<=0.0 and next_swing<=0.0 and not city.field.active("disarmed"):
			m.ranged = ranged
			m.aim = facing if d>0.01 else Vector2.UP.rotated(m.heading)
			m.windup_max = 1.08 if ranged and kind==2 else WINDUP[kind]
			m.windup = m.windup_max
			m.attack += 1
			next_swing = 0.68 if ranged else 0.55
			city.sound.enemy_attack(kind,ranged)
		return
	var flank := 0.0
	if not ranged and alive()>1 and d>0.86 and d<2.4:
		flank = 0.38 if actor%2==1 else -0.38
	_navigate(m,city.player+facing.orthogonal()*flank,delta,SPEED[kind])


func danger(at: Vector2, radius: float, delay: float) -> void:
	hazards.append({"at":at,"radius":radius,"delay":delay,"left":delay})
	city.sound.cue("warning" if rule=="tide" else "trap")


func _tick_ground(delta: float) -> void:
	if not city.in_combat:
		hazards.clear()
		return
	if rule in ["tide","brimstone"]:
		hazard_cd -= delta
		if hazard_cd<=0:
			hazard_cd = 4.1 if rule=="tide" else 3.2
			var tide := rule=="tide"
			danger(city.player,0.82 if tide else 0.50,1.6 if tide else 1.15)
	for i in range(hazards.size()-1,-1,-1):
		var trap := hazards[i]
		trap.left -= delta
		if trap.left>0.0:
			continue
		hazards.remove_at(i)
		if city.player.distance_to(trap.at)<trap.radius and city._has_path(trap.at,city.player):
			if iframe>0:
				_perfect()
			else:
				city.field.wound(false)
		city.sound.cue("fire" if rule=="brimstone" else "orb")


func tick(delta: float) -> void:
	for key in ["manual","dodge_cd","iframe","hurt","attack_cd","next_swing","counter","alert"]:
		set(key,maxf(0.0,get(key)-delta))
	_move_orbs(delta)
	if alive()==0 or city.player_hp<=0:
		return
	var detected := false
	for m in members:
		m.flash = maxf(0.0,m.flash-delta)
		m.stun = maxf(0.0,m.stun-delta)
		m.slow = maxf(0.0,m.slow-delta)
		if m.hp<=0:
			continue
		var radius: float = 4.6 if city.in_combat else city.field.aggro_radius()*(1.32 if wave>0 else 1.0)
		if m.pos.distance_to(city.player)<radius and _clear(m):
			detected = true
	if detected:
		alert = 0.65
	if city.hidden_time>0 or city.field.active("obscured") or (city.field.active("wallhide") and city._blocked(city.player,0.29)):
		alert = 0.0
	city.in_combat = alert>0.0
	arts.tick(delta)
	_tick_ground(delta)
	if not city.in_combat:
		manual = 0.0
	pick()
	for i in members.size():
		actor = i
		var m := members[i]
		if m.hp>0 and city.player_hp>0:
			_enemy_turn(m,delta)
	actor = -1
	if current.hp<=0:
		pick()
