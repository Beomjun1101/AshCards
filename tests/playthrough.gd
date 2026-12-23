extends SceneTree

# From the starting street to the north gate with ordinary input.
# Pin the starter and the random loot seed so combat is deterministic.
const DT := 1.0 / 60.0
var city: Node
var fight: RefCounted
var held := {}
var casts := {}
var attacks := {}
var ticks := 0
var expected := 0


func _initialize() -> void:
	call_deferred("_run")


func _key(code: Key, down: bool) -> void:
	if held.get(code,false)==down:
		return
	held[code] = down
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _press(code: Key) -> void:
	_key(code,true)
	_key(code,false)


func _step() -> void:
	city._physics_process(DT)
	ticks += 1


func _face(at: Vector2) -> void:
	city.angle = (at-city.player).angle()+PI*0.5


func _walk(at: Vector2) -> bool:
	for i in 720:
		if city.player_hp<=0 or city.in_combat:
			return false
		if city.won or city.player.distance_to(at)<0.13:
			_key(KEY_W,false)
			for j in 8:
				_step()
			return city.player_hp>0
		_face(at)
		_key(KEY_W,true)
		_step()
	print("Walk blocked ",city.player," -> ",at," wave ",fight.wave)
	return false


func _danger() -> bool:
	for m in fight.members:
		if m.hp>0 and m.windup>0 and m.windup<0.21 and not m.ranged:
			return true
	for orb in fight.orbs:
		if city.player.distance_to(orb.pos)<0.53:
			return true
	return false


func _battle(index: int, approach: Vector2) -> bool:
	if fight.wave!=index:
		return false
	expected += fight.members.size()
	for i in 2200:
		if city.player_hp<=0:
			break
		if fight.alive()==0:
			_key(KEY_W,false)
			for j in 96:
				_step()
			return fight.kills==expected
		# Approach along the road. Once detected, turn towards the closest
		# unobstructed attacker and dodge telegraphed blows and projectiles.
		var nearest := Vector2.INF
		var distance := INF
		for m in fight.members:
			if m.hp<=0 or not city._has_path(city.player,m.pos):
				continue
			var d: float = city.player.distance_to(m.pos)
			if d<distance:
				distance = d
				nearest = m.pos
		if not city.in_combat or distance>4.0:
			_key(KEY_W,true)
			_face(approach if not nearest.is_finite() else nearest)
			_step()
			continue
		_key(KEY_W,false)
		_face(nearest)
		# Let the first shadow reach melee range to exercise the counter window.
		if index==0 and fight.perfects==0 and not _danger():
			_step()
			continue
		if fight.dodge_cd<=0 and _danger():
			_press(KEY_SPACE)
		if city.active_cast_slot<0:
			if fight.attack_cd<=0:
				_press(KEY_J)
				if fight.attack_cd>0:
					attacks[index] = true
			if fight.alive()>0 and city.in_combat:
				for slot in range(4,-1,-1):
					if not city.loadout.card_at(slot) or city.cooldowns[slot]>0:
						continue
					_press(KEY_1+slot)
					break
		_step()
		if city.fire_effect>0.0:
			casts[index] = true
	print("Battle failed ",index," at ",city.player," player HP ",city.player_hp," remaining ",fight.alive()," foe ",city.enemy," after ",ticks)
	return false


func _upgrade(index: int) -> bool:
	if city.shop.nearby()!=index:
		return false
	var before: int = city.field.coins
	var level: int = city.weapon_level
	_press(KEY_F)
	if not city.shop.visible:
		return false
	_press(KEY_6)
	_press(KEY_ESCAPE)
	return not city.shop.visible and city.weapon_level==level+1 and city.field.coins==before-city.shop.UPGRADES[level]


func _run() -> void:
	city = load("res://pixel_city.tscn").instantiate()
	root.add_child(city)
	city.set_physics_process(false)
	city.set_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await physics_frame
	fight = city.fight
	# Seed 837 gives a trap, splash, pierce and barrier in that order.
	# None of these rewards moves the player or skips a part of the route.
	seed(837)
	assert(city.player==city.START)
	assert(city.loadout.equip(0,city.library.by_id(1)))
	# West bank. Stay in the one-tile market alley between the houses.
	assert(_walk(Vector2(11.45,23.86)))
	_press(KEY_F)
	assert(city.loadout.card_at(1)!=null and city.loadout.card_at(1).rank==1)
	assert(_battle(0,Vector2(11.0,21.0)))
	assert(_walk(Vector2(11.1,21.72)))
	assert(_battle(1,Vector2(14.8,21.55)))
	assert(_walk(Vector2(18.5,21.52)))
	assert(_upgrade(1))
	# Cross the stone bridge and spend the next bounties at the apothecary.
	assert(_walk(Vector2(21.7,22.43)))
	assert(_battle(2,Vector2(24.5,22.45)))
	assert(_walk(Vector2(29,22.47)))
	assert(_battle(3,Vector2(32,22.37)))
	assert(_walk(Vector2(35.51,23.36)))
	assert(_upgrade(2))
	# Customs yard, monastery and the keeper's tower.
	assert(_walk(Vector2(36.12,22.51)))
	assert(_battle(4,Vector2(39.4,22.59)))
	assert(_walk(Vector2(42.27,22.57)))
	assert(_battle(5,Vector2(42.31,15.84)))
	assert(_battle(6,Vector2(42.51,10.93)))
	assert(city.cleared() and fight.kills==18)
	assert(_walk(city.EXIT) and city.won)
	assert(attacks.size()==7 and casts.size()==7 and fight.perfects>0)
	_finish()


func _finish() -> void:
	print("PASS: 7 battles, 18 enemies, chest, 2 shop upgrades, perfect dodge, north gate in ",ticks," physics ticks")
	quit()
