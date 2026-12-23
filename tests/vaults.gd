extends SceneTree

const Record = preload("res://journey_record.gd")
var c: Node
var path := "user://test-vault-%d.save" % Time.get_ticks_usec()


func _initialize() -> void:
	call_deferred("_run")


func _press(key: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.pressed = true
	c._unhandled_key_input(ev)


func _reload(legacy := false) -> void:
	assert(Record.write(c.checkpoint,path))
	if legacy:
		var stream := FileAccess.open(path,FileAccess.READ)
		var value = stream.get_var(false)
		stream.close()
		for key in ["ore","gear","vaults"]:
			value.erase(key)
		value.version = 2
		stream = FileAccess.open(path,FileAccess.WRITE)
		stream.store_var(value,false)
		stream.close()
	var state := Record.read(c,path)
	assert(DirAccess.remove_absolute(path)==OK)
	assert(not state.is_empty())
	c.checkpoint = state
	c._restore_checkpoint(false)
	assert(not c._blocked(c.player,0.11))


func _approach(key: String) -> void:
	var at: Vector2 = c.hall.fixtures[key]
	var line: PackedVector2Array = c.field.directions(at,c.START)
	assert(line.size()>1 and line[0]==c.START and line[-1]==at)
	for i in range(1,line.size()):
		assert(line[i].distance_to(line[i-1])<=1.01)
	c.player = at.lerp(line[-2],0.49)
	assert(not c._blocked(c.player,0.11))
	assert(c.hall.nearest(c)==key)


func _win(key: String, count: int) -> void:
	_approach(key)
	assert(c._blocked(c.hall.fixtures[key],0.1))
	c.cooldowns[0] = 0
	c._request_cast(0)
	for i in 60:
		c._physics_process(1.0/60)
	assert(c.field.active("attune_"+key) and c.light_time>0)
	_press(KEY_F)
	assert(c.hall.current>0 and c.in_combat and c.fight.alive()==count)
	assert(not c.shop.visible)
	assert(not c._blocked(c.hall.fixtures[key],0.1))
	_press(KEY_I)
	assert(not c.menu.visible)
	for i in count:
		var m: Dictionary = c.fight.members[i]
		assert(m.stun==2.0 and not c._blocked(m.pos,0.15))
		if i==0 and c.chapter>0:
			assert(m.species==c.chapter)
		c.fight.target=i
		c.fight.manual=0.1
		c.fight.attack_cd=0.0
		c.fight.basic()
		assert(not m.mirror and is_equal_approx(c.fight.attack_cd,0.52))
		c._damage_enemy(200,i)
	assert(not c.in_combat and c.hall.current==0 and not c.cleared())
	assert(not c.hall.art.gems[key].visible)


func _test_hall() -> void:
	var i: int = c.chapter
	var ore: int = c.ore
	var fight: RefCounted = c.fight
	var field: Node = c.field
	var starting_hp: int = c.enemy_hp
	var kills: int = fight.kills
	var view: SubViewport = c.display
	var line: PackedVector2Array = c.field.directions(c.hall.entry)
	assert(line.size()>1 and line[0].floor()==c.START.floor())
	_press(KEY_G)
	_press(KEY_UP)
	_press(KEY_ENTER)
	assert(c.tracking==3 and c.destination==c.hall.entry)
	c.player = c.hall.entry
	_press(KEY_F)
	assert(c.hall.inside and c.display!=view and c.fight!=fight)
	assert(c.field!=field and c.hall.fixtures.size()==4)
	assert(c._has_path(c.player,c.player+Vector2.UP.rotated(c.angle)*0.7))
	_press(KEY_G)
	assert(c.menu.actions.size()==4)
	_press(KEY_ENTER)
	_approach("V")
	_press(KEY_F)
	assert(c.hall.current==0 and c.ore==ore)
	_win("B",2)
	assert(c.vaults[i]==2)
	_approach("B")
	_press(KEY_F)
	assert(c.hall.current==0)
	if i==0:
		# Resume on the street, with the first seal still open.
		_reload()
		assert(c.player==c.hall.entry and c.vaults[i]==2)
		_press(KEY_F)
		assert(c.hall.inside and not c.hall.art.gems.B.visible)
	if i==3:
		_approach("A")
		_press(KEY_F)
		c.player_hp=0
		c.menu.open("death")
		_press(KEY_R)
		assert(c.player==c.hall.entry and c.vaults[i]==2 and not c.hall.inside)
		_press(KEY_F)
	_win("A",1)
	_win("V",3)
	assert(c.vaults[i]==7 and c.ore==ore+2)
	_press(KEY_F)
	assert(not c.hall.inside and c.player==c.hall.entry)
	assert(c.fight==fight and c.field==field and c.display==view)
	assert(c.fight.kills==kills+6 and c.enemy_hp==starting_hp)
	_press(KEY_F)
	assert(c.hall.inside)
	_approach("V")
	_press(KEY_F)
	assert(not c.hall.inside and c.ore==ore+2 and c.fight.kills==kills+6)
	_reload()
	assert(c.vaults[i]==7 and c.ore==ore+2)


func _run() -> void:
	c = load("res://pixel_city.tscn").instantiate()
	root.add_child(c)
	c.set_physics_process(false)
	c.set_process(false)
	c.sound.set_muted(true)
	assert(not c.live)
	c.fresh=c.checkpoint.duplicate(true)
	c.loadout.equip(0,c.library.by_id(1))
	c.loot.start(c,1,837)
	_press(KEY_I)
	_press(KEY_ENTER)
	assert(c.menu.mode=="gear" and c.gear==[0,0,0])
	_press(KEY_I)
	for i in 6:
		if i>0:
			c.won=true
			c._cross_gate(1 if i==1 else 0)
		_test_hall()
		c._reset_watch(c.encounters.size()-1)
		for j in c.fight.members.size():
			c._damage_enemy(999,j)
		assert(c.ore==(i+1)*3)
	assert(c.vaults==[7,7,7,7,7,7])
	c.field.coins = 200
	_press(KEY_I)
	var old_dodge: float = c.fight.dodge_duration()
	for gear in 3:
		for rank in 4:
			_press(KEY_ENTER)
			assert(c.gear[gear]==mini(3,rank+1))
		_press(KEY_DOWN)
	_press(KEY_I)
	assert(c.field.coins==104 and c.ore==0 and c.player_hp==10)
	_reload()
	assert(c.PLAYER_MAX_HP==10 and c.gear==[3,3,3])
	assert(is_equal_approx(c.fight.dodge_duration(),old_dodge-0.3))
	c.checkpoint.player_hp=5
	c.checkpoint.player=Vector2(c.landscape.water.keys()[0])+Vector2(0.5,0.5)
	_reload(true)
	assert(c.gear==[0,0,0] and c.ore==0 and c.vaults.max()==0)
	c._start_new()
	assert(c.player_hp==5 and c.chapter==0 and c.fight.kills==0)
	print("PASS: 6 indoor maps, 18 guardian fights, attunement, no repeat loot, return, death, 9 gear upgrades and v2 migration")
	quit()
