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
	print("PASS: five animated boss rigs, distinct attack zones, escapes, perfect dodges, interruption and death")
	quit()
