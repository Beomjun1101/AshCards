extends SceneTree

const Record = preload("res://journey_record.gd")
var city: Node
var loot: RefCounted
var path := "user://test-loot-%d.save" % Time.get_ticks_usec()


func _initialize() -> void:
	call_deferred("_run")


func _reload() -> void:
	assert(Record.write(city.checkpoint,path))
	var loaded := Record.read(city,path)
	assert(DirAccess.remove_absolute(path)==OK)
	assert(not loaded.is_empty())
	city.checkpoint = loaded
	city._restore_checkpoint(false)


func _pools() -> void:
	for group in [[loot.RARE,201,276],[loot.EPIC,276,306],[loot.UNIQUE,306,321]]:
		var ids := []
		for pool in group[0]:
			ids.append_array(pool)
		ids.sort()
		assert(ids==range(group[1],group[2]))
	assert(loot.LEGEND.size()==10)
	var eligible := 36 # vault guardians
	var trial_bosses := 0
	for chapter in 6:
		var encounters: Array = city.Combat.WAVES if chapter==0 else city.Campaign.book(chapter)
		for wave in encounters.size():
			if chapter==0 and wave==0:
				continue
			for row in encounters[wave][2]:
				if row[0]!=2 and (row.size()<5 or row[4]==0):
					eligible += 1
		if chapter>0:
			for pack in city.Campaign.trials(chapter):
				for m in pack[2]:
					if m[4]>0:
						trial_bosses += 1
					else:
						eligible += 1
	assert(trial_bosses==16 and eligible==625)


func _legacy() -> void:
	var old: Dictionary = city.fresh.duplicate(true)
	old.slots[1] = city.library.by_id(320)
	old.slots[2] = city.library.by_id(327)
	old.shop = {"stock":[[201,277,307,321]],"sold":[[false,true,false,false]]}
	old.erase("loot")
	assert(Record.write(old,path))
	var file := FileAccess.open(path,FileAccess.READ)
	var raw = file.get_var(false)
	file.close()
	raw.version = 3
	raw.items[0].reward = 222
	file = FileAccess.open(path,FileAccess.WRITE)
	file.store_var(raw,false)
	file.close()
	var result := Record.read(city,path)
	assert(DirAccess.remove_absolute(path)==OK)
	assert(result.loot.owned==[old.slots[0].catalog_id,320,327])
	assert(result.loot.seen==result.loot.owned and result.loot.legend_id==327)
	assert(result.shop=={"chest":-1} and not result.items[0].has("reward"))
	var broken: Dictionary = result.loot.duplicate(true)
	broken.owned.append(327)
	assert(not city.Loot.valid(broken,result.slots))
	broken = result.loot.duplicate(true)
	broken.rare_misses = 6
	assert(not city.Loot.valid(broken,result.slots))


func _common() -> void:
	city._damage_enemy(999)
	assert(loot.owned.size()==2 and loot.owned[1]!=loot.owned[0] and loot.owned[1]<=200)
	city.chapter_delay = 0
	city._next_watch()
	loot.common_misses = 49
	city._save_checkpoint()
	city._damage_enemy(999,0)
	var id: int = loot.owned.back()
	assert(loot.owned.size()==3 and loot.common_misses==0 and id<=200)
	city.fight.awaken(city.fight.members[0])
	city._damage_enemy(999,0)
	assert(loot.owned.size()==3 and loot.common_misses==0)
	_reload()
	assert(loot.owned.size()==2 and loot.common_misses==49)
	for i in 100:
		randi()
	city._damage_enemy(999,0)
	assert(loot.owned.back()==id and loot.owned.size()==3)
	loot.defeat(city.fight.members[0])
	assert(loot.common_misses==0 and loot.owned.size()==3)
	city.practice_id=1
	loot.defeat(city.fight.members[1])
	city.practice_id=0
	assert(loot.common_misses==0 and loot.owned.size()==3)


func _rare() -> void:
	var boxes := []
	for i in city.field.items.size():
		if city.field.items[i].kind=="chest":
			boxes.append(i)
	# Select a seed with six raw misses, so success on the sixth must be pity.
	for value in 200:
		loot.run_seed=value
		var misses := 0
		for index in boxes.slice(1,7):
			if loot._rng("chest/%d" % index).randi_range(1,100)>15:
				misses += 1
		if misses==6:
			break
	var coins: int = city.field.coins
	var before: int = loot.owned.size()
	city._save_checkpoint()
	var prior: Dictionary = city.checkpoint
	city.field._chest(city.field.items[boxes[0]])
	var rare: int = loot.owned.back()
	assert(rare in loot.RARE[0] or rare in loot.RARE[6])
	assert(city.field.coins==coins and not loot.first_chest)
	city.checkpoint = prior
	_reload()
	city.field._chest(city.field.items[boxes[0]],true)
	assert(loot.owned.back()==rare and loot.owned.size()==before+1)
	for i in range(1,6):
		var chest: Dictionary = city.field.items[boxes[i]]
		city.field._chest(chest,i==1)
		city.field._chest(chest,true)
		assert(loot.rare_misses==i and city.field.coins==coins+2*i+2)
	_reload()
	assert(loot.rare_misses==5)
	city.field._chest(city.field.items[boxes[6]])
	assert(loot.rare_misses==0 and loot.owned.size()==before+2 and loot.owned.back()!=rare)
	_reload()
	assert(not city.field.items[boxes[6]].active and loot.owned.size()==before+2)
	# Exhaust the local pool. If it would have been drawn, use a shared card.
	for id in loot.RARE[0]:
		loot._acquire(id)
	loot.rare_misses=5
	city.field._chest(city.field.items[boxes[7]])
	assert(loot.owned.back() in loot.RARE[6] and loot.rare_misses==0)
	assert(city.checkpoint.loot.owned==loot.owned)


func _boss() -> void:
	city._reset_watch(6)
	# The same roll fails the regular 30% but passes the 50% flawless threshold.
	for value in 300:
		loot.run_seed=value
		var n: int = loot._rng("boss").randi_range(1,100)
		if n>30 and n<=50:
			break
	city._save_checkpoint()
	var start: Dictionary = city.checkpoint
	for trial in 3:
		city.checkpoint = start
		_reload()
		if trial!=0:
			city._damage_enemy(14,0)
		city._damage_enemy(999,0)
		assert(loot.options(3).is_empty() and not loot.boss_done)
		if trial==1:
			city.field.wound(false)
		city._damage_enemy(999,1)
		city._damage_enemy(999,2)
		assert(loot.boss_done and loot.unique_ready==(trial==2))
		assert(loot.unique_misses==(0 if trial==2 else 1))
		loot.boss_win()
		assert(loot.unique_misses==(0 if trial==2 else 1))
	_reload()
	assert(loot.options(3)==[306,312] and loot.claim(312))
	assert(not loot.claim(306) and not loot.claim(312))
	_reload()
	assert(312 in loot.owned and loot.options(3).is_empty())


func _district() -> void:
	loot.common_misses=42
	loot.rare_misses=4
	loot.unique_misses=2
	city.won=true
	city._cross_gate(0)
	assert(loot.common_misses==42 and loot.rare_misses==4 and loot.unique_misses==2)
	assert(not loot.first_chest and not loot.boss_done)
	var state: Dictionary = loot.snapshot()
	for roll in [25,26,60,61,100]:
		loot.restore(state)
		loot.epic_roll = roll
		loot.rescue(6)
		loot.rescue(6)
		assert(loot.direct==[1] and (loot.options(2)==[279,283])==(roll<=25))
		loot.rescue(3)
		assert(loot.options(2).size()==(4 if roll<=60 else 0))
		loot.rescue(9)
		assert(loot.options(2).size()==6)
	city._save_checkpoint()
	_reload()
	assert(loot.epic_roll==100 and loot.claim(288) and not loot.claim(281))
	city._reset_watch(city.encounters.size()-1)
	for i in city.fight.members.size():
		city._damage_enemy(999,i)
	assert(loot.unique_misses==0 and loot.options(3)==[307,314])
	city.won=true
	city.menu.open("passage")
	city.menu.handle(KEY_ESCAPE)
	assert(not city.won and city.left_gate)
	city._physics_process(1.0/60)
	assert(not city.won)
	var previous: Array = loot.owned.duplicate()
	city._start_new()
	assert(loot.owned.size()==1 and loot.first_chest and loot.common_misses==0)
	_reload()
	for id in previous:
		assert(id in loot.seen)


func _run() -> void:
	city = load("res://pixel_city.tscn").instantiate()
	root.add_child(city)
	city.set_process(false)
	city.set_physics_process(false)
	assert(not city.live)
	city.fresh = city.checkpoint.duplicate(true)
	loot = city.loot
	_pools()
	_legacy()
	_common()
	_rare()
	_boss()
	_district()
	print("PASS: 330 sources, 625 eligible enemies, pity, deterministic retries, costs, v3 migration, rescue and boss choices")
	quit()
