extends SceneTree

const Book = preload("res://bestiary.gd")
const STEP := 1.0/60.0
const SOURCE := Vector2(24.5,22.5)
const DISTANCE := [0.0,0.56,1.97,1.09,1.62,0.79]
var city: Node
var fight: RefCounted


func _initialize() -> void:
	call_deferred("_run")


func _rosters() -> void:
	for district in 6:
		city.chapter = district
		if district==0:
			city.encounters = city.Combat.WAVES
		else:
			city.encounters = city.Campaign.book(district)+city.Campaign.trials(district)
		var regional := 0
		for i in city.encounters.size():
			fight.begin(city,i)
			for j in fight.members.size():
				var m: Dictionary = fight.members[j]
				var expected: int = district if m.kind==Book.BASE[district] and m.elite==0 else 0
				assert(m.species==expected)
				if expected!=0:
					assert(Book.NAMES[district] in m.name)
					assert(m.hp==city.encounters[i][2][j][1])
					regional += 1
			if fight.arts.boss>=0:
				var boss: Dictionary = fight.members[fight.arts.boss]
				boss.hp = 1
				fight.arts.on_damage(boss)
				assert(boss.ascended)
				city.street.props.sync(city)
				var slot: Dictionary = city.street.props._slots[fight.arts.boss]
				assert(slot.variants[slot.kind].halo.visible)
		assert(district==0 or regional>4)
	assert(city.street.props._halos.size()==6)


func _start(district: int) -> Dictionary:
	# Use a clear bridge for consistent sight lines and collision.
	city.chapter = district
	city.encounters = [[2,"연습",[[Book.BASE[district],14,SOURCE.x,SOURCE.y,0]],1,0,false,""]]
	city.player = SOURCE+Vector2.RIGHT*DISTANCE[district]
	city.player_hp = city.PLAYER_MAX_HP
	city.shield_time = 0.0
	fight.begin(city,0)
	city.in_combat = true
	fight.tick(STEP)
	var m: Dictionary = fight.current
	assert(m.windup>0 and m.species==district and m.tell==Book.TELLS[district])
	city.street.props.sync(city)
	var slot: Dictionary = city.street.props._slots[0]
	var rig: Dictionary = slot.variants[slot.kind]
	assert(rig.limbs.size()>=4)
	for j in 16:
		fight.tick(STEP)
	city.street.props.sync(city)
	assert(rig.progress>0 and city.player_hp==city.PLAYER_MAX_HP)
	return m


func _resolve(m: Dictionary) -> void:
	for i in 99:
		fight.tick(STEP)
		if m.windup==0:
			break
	assert(m.windup==0 and m.attack==1 and m.recovery>0)
	if m.species in [2,4]:
		assert(fight.orbs.size()==(2 if m.species==2 else 3))
		for orb in fight.orbs:
			assert(not orb.arrow and orb.species==m.species)
		for i in 100:
			fight._move_orbs(STEP)
	elif m.species==3:
		assert(m.pos.distance_to(SOURCE)>0.32)
	else:
		var at: Vector2 = m.pos
		fight.tick(STEP)
		assert(absf(m.pos.y-at.y)>0.002)


func _run() -> void:
	city = load("res://pixel_city.tscn").instantiate()
	root.add_child(city)
	city.set_physics_process(false)
	city.set_process(false)
	city.sound.set_muted(true)
	fight = city.fight
	_rosters()
	for district in range(1,6):
		var m := _start(district)
		_resolve(m)
		assert(city.player_hp==city.PLAYER_MAX_HP-1)
		m = _start(district)
		city.player += Vector2.DOWN*1.23
		_resolve(m)
		assert(city.player_hp==city.PLAYER_MAX_HP)
		m = _start(district)
		m.stun = 2.0
		for i in 83:
			fight.tick(STEP)
		assert(m.windup==0 and fight.orbs.is_empty() and city.player_hp==city.PLAYER_MAX_HP)
	assert(city.street.props._creatures.size()==5)
	print("PASS: 5 regional creature rigs, attacks, telegraphs, evasions, stuns, formation slots and 6 ascended boss ornaments")
	quit()
