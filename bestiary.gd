extends RefCounted

# Preserve each encounter's original role, health budget, and roster indices.
# Only non-boss members in the designated role become regional creatures.
const BASE := [-1,3,4,0,5,1]
const NAMES := ["","소금 집게","유리 눈","가시 사냥개","화로 거북","왕실 가고일"]
const CREST := [0.0,0.59,0.81,0.62,0.58,1.01]
const TELLS := ["","집게 조이기","교차 사격","덮치기","불씨 분사","급강하"]
const REACH := [0.0,0.67,3.52,1.15,2.22,0.88]
const SPEED := [0.0,0.94,0.63,0.91,0.49,0.92]
const WINDUP := [0.0,0.76,1.15,0.86,1.23,0.93]
const REST := [0.0,1.53,2.16,1.8,2.14,1.74]


static func assign(m: Dictionary, chapter: int) -> void:
	m.species = 0
	if chapter<=0 or chapter>=BASE.size() or m.elite>0 or m.kind!=BASE[chapter]:
		return
	m.species = chapter
	m.crest = CREST[chapter]
	var prefix := "기수 · " if m.name.begins_with("기수") else ""
	m.name = prefix + NAMES[chapter]
	m.tell = TELLS[chapter]


static func turn(fight: RefCounted, m: Dictionary, delta: float, d: float, facing: Vector2, can_see: bool) -> void:
	var city: Node = fight.city
	var species: int = m.species
	if m.windup>0:
		m.windup = maxf(0.0,m.windup-delta)
		if species==3 and m.windup<0.26 and d>0.59 and m.aim.dot(facing)>0.50 and not city.field.active("disarmed"):
			# Commit to a fixed heading. Roots, slow, separation and walls still work.
			fight._advance(m,m.aim,3.2,delta)
		if m.windup<=0:
			m.recovery = REST[species]
			if not city.field.active("disarmed"):
				_release(fight,m)
		return
	m.heading = lerp_angle(m.heading,facing.angle()+PI*0.5,minf(1.0,delta*9.0))
	if can_see and d<=REACH[species] and m.recovery<=0.0 and fight.next_swing<=0.0 and not city.field.active("disarmed"):
		m.ranged = species in [2,4]
		m.aim = facing if d>0.01 else Vector2.UP.rotated(m.heading)
		m.windup_max = WINDUP[species]
		m.windup = m.windup_max
		m.attack += 1
		fight.next_swing = 0.68 if m.ranged else 0.58
		match species:
			1: city.sound.variant("steel",-10,1.43)
			2: city.sound.variant("rime",-8,1.3)
			3: city.sound.variant("blade",-8,0.65)
			4: city.sound.variant("steel",-9,0.62)
			5: city.sound.variant("blade",-8,0.79)
		return
	var lateral := facing.orthogonal()*(1.0 if (m.attack+fight.actor)%2 else -1.0)
	if can_see and d<=REACH[species]:
		if species==1:
			fight._advance(m,lateral,0.57,delta)
		elif species==2 and d<1.4:
			fight._advance(m,-facing,0.55,delta)
		elif species==5 and m.recovery>1.16:
			# Bank away after a missed dive and attack from the other flank.
			fight._advance(m,lateral-facing*0.7,1.18,delta)
		return
	var offset := Vector2.ZERO
	if can_see and d<2.35:
		if species==1:
			offset = lateral*minf(d*0.58,0.78)
		elif species==5:
			offset = lateral*0.68
	fight._navigate(m,city.player+offset,delta,SPEED[species])


static func _release(fight: RefCounted, m: Dictionary) -> void:
	var city: Node = fight.city
	var species: int = m.species
	if species==2:
		# Two edges converge ahead of the eye and then cross. A broken line of
		# sight on one side folds that projectile back into the centre.
		for side in [-1.0,1.0]:
			var source: Vector2 = city.field._travel(m.pos,m.aim.orthogonal()*side*0.235)
			var target: Vector2 = m.pos+m.aim*clampf(city.player.distance_to(m.pos),0.65,3.52)
			fight.orbs.append({"pos":source,"direction":(target-source).normalized(),"life":1.68,"arrow":false,"species":m.species})
		if fight.rule=="volley":
			_ember(fight,m,0.22 if m.attack%2 else -0.22,1.67)
		city.sound.variant("rime",-9,1.65)
	elif species==4:
		for angle in [-0.36,0.0,0.36]:
			_ember(fight,m,angle,0.91)
		city.sound.cue("fire")
	else:
		var delta: Vector2 = city.player-m.pos
		var distance := delta.length()
		var hit_range: float = 0.68 if species==3 else REACH[species]+0.08
		if species==5:
			# A narrow cut. The target can slip to either side during the dive.
			hit_range = 1.02
			if absf(m.aim.cross(delta))>0.245:
				return
		if distance<hit_range and (distance<0.12 or m.aim.dot(delta.normalized())>0.48) and city._has_path(m.pos,city.player):
			city.field.wound(true)


static func _ember(fight: RefCounted, m: Dictionary, angle: float, life: float) -> void:
	fight.orbs.append({"pos":m.pos,"direction":m.aim.rotated(angle),"life":life,"arrow":false,"species":m.species})
