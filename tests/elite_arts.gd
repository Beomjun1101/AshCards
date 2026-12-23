extends SceneTree

# Exercise each lord in the same clear stretch of bridge. Normal attacks are
# suppressed so a single lost heart can only come from the telegraphed move.
const SOURCE := Vector2(24.5,22.5)
const MARK := Vector2(26.3,22.5)
const STEP := 1.0/60.0
var city: Node
var fight: RefCounted


func _initialize() -> void:
	call_deferred("_run")


func _start(style: int) -> void:
	city.chapter = style
	city.encounters = city.Campaign.book(style)
	city.player = MARK
	city.player_hp = city.PLAYER_MAX_HP
	city.shield_time = 0.0
	fight.begin(city,city.encounters.size()-1)
	city.in_combat = true
	var m: Dictionary = fight.members[0]
	m.pos = SOURCE
	m.render_pos = SOURCE
	assert(m.elite==style and fight.arts.style==style)
	for i in 20:
		fight.arts.tick(STEP)
	assert(m.casting and fight.arts.remaining>0 and not fight.arts.hint().is_empty())
	assert(fight.arts.mark==MARK and city.player_hp==city.PLAYER_MAX_HP)
	city.street.props.sync(city)
	assert(m.crest>0.7)


func _resolve(evade := false) -> void:
	for i in 200:
		fight.iframe = maxf(0.0,fight.iframe-STEP)
		if evade:
			var art = fight.arts
			var dangerous: bool = art.style in [1,3,5] and art.remaining>0.0 and art.remaining<0.14
			if art.style==4:
				dangerous = art.after>0 and SOURCE.distance_to(city.player)-art.radius<0.36
			for arrow in fight.orbs:
				if city.player.distance_to(arrow.pos)<0.38:
					dangerous = true
			if dangerous:
				fight.dodge()
				evade = false
		fight.arts.tick(STEP)
		fight._move_orbs(STEP)
	assert(not fight.members[0].casting and fight.arts.hint().is_empty())


func _run() -> void:
	city = load("res://pixel_city.tscn").instantiate()
	root.add_child(city)
	city.set_process(false)
	city.set_physics_process(false)
	city.sound.set_muted(true)
	fight = city.fight
	for style in range(1,6):
		_start(style)
		_resolve()
		assert(city.player_hp==city.PLAYER_MAX_HP-1)
		if style==1:
			assert(city.player.distance_to(SOURCE)<MARK.distance_to(SOURCE))
		_start(style)
		city.player += Vector2(0.87 if style==5 else 0.0,0.95)
		if style==4:
			city.player = SOURCE+Vector2.RIGHT*5.0
		_resolve()
		assert(city.player_hp==city.PLAYER_MAX_HP)
		_start(style)
		var before: int = fight.perfects
		_resolve(true)
		assert(fight.perfects==before+1 and city.player_hp==city.PLAYER_MAX_HP)
		_start(style)
		fight.members[0].stun = 1.0
		_resolve()
		assert(city.player_hp==city.PLAYER_MAX_HP)
		_start(style)
		fight.members[0].hp = 0
		_resolve()
		assert(city.player_hp==city.PLAYER_MAX_HP)
	for style in 6:
		_second_phase(style)
		_stand_in_danger(style)
	_restore_low_hp()
	print("PASS: six two-phase bosses, threshold and restore, attacks, escapes, perfect dodges, interruption and death")
	quit()


func _set_boss(style: int) -> void:
	city.chapter = style
	city.encounters = city.Campaign.book(style) if style else city.Combat.WAVES
	city.player = MARK
	city.player_hp = city.PLAYER_MAX_HP
	city.shield_time = 0.0
	fight.begin(city,city.encounters.size()-1)
	city.in_combat = true
	for i in fight.members.size():
		var unit: Dictionary = fight.members[i]
		unit.pos = SOURCE if i==0 else SOURCE+Vector2(0,0.92 if i==1 else -0.92)
		unit.render_pos = unit.pos
		if i>0:
			unit.stun = 30.0
	if style==0:
		# The voices of defeated guards should still join the second phase.
		fight.ritual_used = true
		for i in [1,2]:
			fight.members[i].hp = 0


func _cross_threshold(style: int) -> void:
	_set_boss(style)
	var unit: Dictionary = fight.members[0]
	var art = fight.arts
	var half := floori(unit.max_hp*0.5)
	city._damage_enemy(unit.max_hp-half-1,0)
	assert(art.phase==1 and not unit.ascended and "1단계" in art.phase_label())
	city._damage_enemy(1,0)
	assert(unit.hp==half and art.phase==2 and unit.ascended)
	assert("2단계" in art.phase_label() and art.EPITHET[style] in art.hint())
	fight.tick(STEP)
	var clock: float = art.rising
	city._damage_enemy(1,0)
	assert(unit.hp==half-1 and art.rising==clock and clock>0.0)
	city.street.props.sync(city)
	for i in 100:
		fight.tick(STEP)
		if art.remaining>0:
			break
	assert(art.rising==0.0 and art.remaining>1.0 and art._threatened())
	assert(not art.hint().is_empty())


func _second_phase(style: int) -> void:
	_cross_threshold(style)
	var art = fight.arts
	var primary: Vector2 = art.axis
	match style:
		0:
			assert(art.points.size()==3 and art.points[1]==fight.members[1].pos)
			city.player.y += 1.15
		1:
			# Lateral movement alone no longer beats the annular chain.
			assert(art._inside(MARK+Vector2.DOWN*0.68))
			city.player.x += 0.72
		2:
			assert(art.broadside and art.points.size()==6)
			for i in art.points.size():
				assert(absf(art._direction(i).dot(primary))<0.01)
			city.player.x += 0.87
		3:
			city.player.y += 0.83
		4:
			assert(is_equal_approx(art.radius,art.MAX_SHOCK))
		5:
			city.player += Vector2(0.65,0.65)
	if style!=4:
		assert(not art._threatened())
	for i in 120:
		fight.tick(STEP)
		if art.remaining<=0 or art.echo:
			break
	if style in [0,2]:
		assert(fight.orbs.size()==art.points.size())
		for shot in fight.orbs:
			assert(shot.arrow==(style==2))
	if style in [3,5]:
		assert(art.echo and art.remaining>=fight.dodge_duration() and art._threatened())
		if style==3:
			assert(art.mark==city.player and absf(art.axis.dot(primary))<0.01)
			city.player.x += 0.89
		else:
			assert(art.mark==MARK and is_equal_approx(primary.angle_to(art.axis),PI/4))
			city.player.y -= 0.65
		assert(not art._threatened())
		for i in 120:
			fight.tick(STEP)
			if art.remaining==0:
				break
	if style==4:
		var initial: float = art.radius
		for i in 115:
			if not art.wave_hit and fight.dodge_cd<=0 and art.radius-SOURCE.distance_to(city.player)<0.37:
				fight.dodge()
			fight.tick(STEP)
		assert(art.wave_hit and art.radius<initial)
	assert(city.player_hp==city.PLAYER_MAX_HP and art.phase==2)
	city._damage_enemy(999,0)
	assert(art.phase_label().is_empty() and art.hint().is_empty())


func _stand_in_danger(style: int) -> void:
	_cross_threshold(style)
	var expected: int = city.PLAYER_MAX_HP-(2 if style in [3,5] else 1)
	for i in 245:
		fight.tick(STEP)
		if city.player_hp==expected:
			break
	assert(city.player_hp==expected)


func _restore_low_hp() -> void:
	_set_boss(5)
	fight.members[0].hp = 12
	fight.tick(STEP)
	assert(fight.arts.phase==2 and fight.members[0].ascended)
	_set_boss(1)
	assert(fight.arts.phase==1 and not fight.members[0].ascended)
	city._damage_enemy(999,0)
	assert(fight.members[0].hp==0 and fight.arts.rising==0.0)
