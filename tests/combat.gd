extends SceneTree

const TICK := 1.0 / 60.0
var city: Node
var fight: RefCounted
var field: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	city = load("res://pixel_city.tscn").instantiate()
	root.add_child(city)
	city.set_physics_process(false)
	city.set_process(false)
	city.sound.set_muted(true)
	fight = city.fight
	field = city.field
	_check_formation()
	_check_sight()
	_check_targeting()
	_check_melee()
	_check_orbs()
	_check_ritual()
	_check_splash()
	_check_rewards()
	print("PASS: squad movement, sight, target isolation, attacks, dodges, arrows, necromancy, splash and rewards")
	quit()


func _advance(frames: int) -> void:
	for i in frames:
		city._physics_process(TICK)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	city._unhandled_key_input(event)


func _start(index: int, at: Vector2, heading := PI/2) -> void:
	city._restore_checkpoint()
	city.player = at
	city.previous_player = at
	city.angle = heading
	city._reset_watch(index)
	assert(not city._blocked(at,0.11))
	assert(city.loadout.equip(0,city.library.by_id(1)))


func _place(index: int, pos: Vector2) -> void:
	assert(not city._blocked(pos,0.15))
	var m: Dictionary = fight.members[index]
	m.pos = pos
	m.prev = pos
	m.render_pos = pos


func _check_formation() -> void:
	for wave in [1,2,5]:
		_start(wave,city.START)
		var expected: int = {1:2,2:3,5:4}[wave]
		assert(fight.alive()==expected)
		city.street.props.sync(city)
		var visible := 0
		for slot in city.street.props._slots:
			if slot.host.visible:
				visible += 1
		assert(visible==expected)
		for m in fight.members:
			assert(not city._blocked(m.spawn,0.15))
	# Two melee enemies share a physics step, not alternating turns.
	_start(3,Vector2(31.4,22.25))
	_advance(1)
	assert(city.in_combat)
	for m in fight.members:
		assert(m.pos.distance_to(m.spawn)>0.01 and m.stride!=0.0)
	_advance(15)
	for m in fight.members:
		assert(m.pos.distance_to(m.spawn)>0.2)
	assert(fight.members[0].pos.distance_to(fight.members[1].pos)>0.5)


func _check_sight() -> void:
	# Around a real corner, inside detection radius but behind the building.
	_start(1,Vector2(11.33,23.41))
	_place(0,Vector2(12.85,21.59))
	_place(1,Vector2(13.36,21.52))
	for m in fight.members:
		assert(not city._has_path(city.player,m.pos))
	assert(city.player.distance_to(city.enemy)<field.aggro_radius()*1.32)
	_advance(5)
	assert(not city.in_combat and not fight.aimable())
	city.player = Vector2(11.27,21.8)
	_advance(1)
	assert(city.in_combat and fight.aimable())
	city.player = Vector2(11.33,23.41)
	_advance(1)
	assert(city.in_combat and not fight.aimable())
	_advance(45)
	assert(not city.in_combat)


func _check_targeting() -> void:
	_start(3,Vector2(31.4,22.25))
	_advance(1)
	var victim: int = fight.target
	var tagged: Dictionary = fight.current
	var old: Vector2 = tagged.pos
	field.run(["속박","root","slow","brand","echo"],0,true)
	assert(tagged.slow>0 and field.active("root") and field.active("brand"))
	_key(KEY_TAB)
	assert(fight.target!=victim and fight.manual>0)
	assert(not field.active("root") and not field.active("brand") and city.slow_time==0)
	var other: Dictionary = fight.current
	var before: Vector2 = other.pos
	_advance(8)
	assert(tagged.pos==old and other.pos!=before)
	field.tick(1.2)
	assert(tagged.hp==tagged.max_hp-1 and other.hp==other.max_hp)
	_key(KEY_TAB)
	assert(fight.target==victim and field.active("root") and field.active("brand"))


func _check_melee() -> void:
	_start(0,Vector2(11.0,20.63),0.0)
	_advance(1)
	assert(city.enemy_windup>0 and city.in_combat)
	_key(KEY_J)
	assert(city.enemy_hp==5 and city.strike_time>0)
	_key(KEY_J)
	assert(city.enemy_hp==5)
	_advance(46)
	assert(city.player_hp==city.PLAYER_MAX_HP-1)
	_start(0,Vector2(11.0,20.63),0.0)
	_advance(34)
	assert(city.enemy_windup>0 and city.enemy_windup<0.24)
	city.cooldowns[0] = 3.0
	_key(KEY_SPACE)
	assert(fight.iframe>0 and fight.dodge_cd>0 and fight.counter>0)
	assert(fight.perfects==1 and city.cooldowns[0]==2.0)
	field.wound(true)
	assert(city.player_hp==city.PLAYER_MAX_HP)
	_advance(12)
	var recovery: float = fight.dodge_cd
	_key(KEY_SPACE)
	assert(fight.dodge_cd==recovery and fight.perfects==1)
	_key(KEY_J)
	assert(city.enemy_hp==3 and fight.counter==0)
	_advance(34)
	_key(KEY_J)
	assert(city.enemy_hp==2 and fight.iframe==0)
	# A sentinel's shield drops while it swings.
	_start(4,Vector2(39.18,21.68))
	_advance(1)
	assert(fight.target==0 and city.enemy_windup>0)
	_key(KEY_J)
	assert(city.enemy_hp==fight.current.max_hp-2)


func _check_orbs() -> void:
	for dodge in [false,true]:
		_start(1,Vector2(14.95,21.79))
		fight.members[0].stun = 4.0
		var caster: Dictionary = fight.members[1]
		for i in 100:
			_advance(1)
			if not fight.orbs.is_empty():
				break
		assert(fight.orbs.size()==1 and caster.attack==1 and caster.ranged)
		var orb: Dictionary = fight.orbs[0]
		assert(orb.arrow and orb.pos.is_equal_approx(caster.pos))
		_advance(8)
		assert(orb.pos.distance_to(caster.pos)>0.28 and city.player_hp==city.PLAYER_MAX_HP)
		for i in 35:
			if orb.pos.distance_to(city.player)<0.28:
				break
			_advance(1)
		assert(not fight.orbs.is_empty())
		if dodge:
			# Backstep into the incoming bolt to prove invulnerability rather
			# than simply moving beyond the projectile's collision radius.
			city.angle = orb.direction.angle()+PI*0.5
			_key(KEY_SPACE)
			_advance(3)
			assert(fight.perfects==1 and fight.counter>0)
		else:
			_advance(5)
		assert(fight.orbs.is_empty())
		assert(city.player_hp==city.PLAYER_MAX_HP-(0 if dodge else 1))


func _check_ritual() -> void:
	for interrupt in [false,true]:
		_start(6,Vector2(42.50,10.95),0.0)
		city._damage_enemy(99,1)
		city._damage_enemy(99,2)
		_advance(1)
		assert(fight.chanting and fight.ritual_used and fight.alive()==1)
		city._damage_enemy(3,0)
		assert(fight.chanting and fight.break_left==1)
		if interrupt:
			city._damage_enemy(1,0)
			assert(not fight.chanting)
		_advance(125)
		assert(not fight.chanting and fight.alive()==(1 if interrupt else 3))
		if not interrupt:
			var coins: int = field.coins
			for i in [1,2]:
				assert(fight.members[i].undead and fight.members[i].hp==4)
				city._damage_enemy(4,i)
			assert(field.coins==coins and fight.kills==2)
		fight.members[0].hp = 13
		for i in 240:
			_advance(1)
			if not fight.orbs.is_empty():
				break
		assert(fight.orbs.size()==3 and not fight.orbs[0].arrow)
		assert(fight.alive()==1 and not fight.chanting)


func _check_splash() -> void:
	_start(2,Vector2(23.8,22.27))
	_place(0,Vector2(25.44,22.27))
	_place(1,Vector2(25.44,21.63))
	_place(2,Vector2(26.95,23.04))
	_advance(1)
	assert(fight.target==0)
	_key(KEY_1)
	_advance(11)
	assert(fight.shot_index==0 and city.shot_duration>0)
	_key(KEY_TAB)
	assert(fight.target==1)
	_advance(17)
	# Cycling in flight cannot redirect the primary hit or duplicate splash.
	assert(fight.members[0].hp==fight.members[0].max_hp-2)
	assert(fight.members[1].hp==fight.members[1].max_hp-1)
	assert(fight.members[2].hp==fight.members[2].max_hp)


func _check_rewards() -> void:
	_start(2,city.START)
	var purse: int = field.coins
	city._damage_enemy(99,0)
	city._damage_enemy(99,0)
	assert(fight.kills==1 and fight.earned==2 and field.coins==purse+2)
	_advance(100)
	assert(fight.wave==2 and fight.alive()==2 and city.chapter_delay==0)
	assert(city.loot.defeated.size()==1)
	city.street.props.sync(city)
	assert(not city.street.props.warden.visible and city.street.props._slots[1].host.visible)
	city._damage_enemy(99,1)
	city._damage_enemy(99,2)
	city._damage_enemy(99,2)
	assert(fight.kills==3 and fight.earned==4 and field.coins==purse+4)
	assert(city.chapter_delay>0 and city.loot.defeated.size()==3)
	for id in city.loot.owned:
		assert(id<=200)
	_advance(100)
	assert(fight.wave==3 and fight.alive()==2 and city.checkpoint.wave==3)
