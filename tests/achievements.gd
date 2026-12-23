extends SceneTree

const Feats = preload("res://cards/achievements.gd")
var c: Node
var feats: RefCounted


func _initialize() -> void:
	call_deferred("_run")


func _crossings() -> void:
	var spans: Array = Feats.OLD_TOWN if c.chapter==0 else Feats.Terrain.SPANS[c.chapter]
	var total := 0
	for span: Rect2i in spans:
		var east := span.size.x>span.size.y
		if span.size.x==span.size.y:
			east = not c.landscape.is_water(span.position+Vector2i.LEFT)
		var step := Vector2.RIGHT if east else Vector2.DOWN
		var start := Vector2(span.position)+Vector2(0.5,0.5)-step
		var count := (span.size.x if east else span.size.y)+1
		var end := start+step*count
		if c._blocked(start,0.1) or c._blocked(end,0.1):
			continue
		assert(c.landscape.is_bridge(Vector2i(start+step)))
		var before: Dictionary = feats.snapshot()
		# Entering the deck, turning around and teleporting do not count.
		c.previous_player = start
		c.player = start+step
		feats.tick(c)
		c.previous_player = c.player
		c.player = start
		feats.tick(c)
		c.previous_player = start
		c.player = end
		feats.tick(c)
		assert(feats.snapshot()==before)
		for i in count:
			c.previous_player = end-step*i
			c.player = c.previous_player-step
			feats.tick(c)
		total += 1
		assert(feats._crossings(c.chapter)==total)
		for i in count:
			c.previous_player = start+step*i
			c.player = c.previous_player+step
			feats.tick(c)
		assert(feats._crossings(c.chapter)==total)
		if total==Feats.TARGETS[c.chapter]:
			break
	assert(total==Feats.TARGETS[c.chapter])
	assert((323 in feats.unlocked(c))==(c.chapter==2))


func _clear_wave() -> void:
	for i in c.fight.members.size():
		c.fight.members[i].mirror = false
		c._damage_enemy(999,i)


func _vault() -> void:
	c.player = c.hall.entry
	c.hall.enter(c)
	for key in ["A","B","V"]:
		if c.chapter==3 and key=="B":
			break
		if c.chapter<3 and key!="V":
			c.field.enable("attune_"+key,15)
		c.hall.challenge(c,key)
		_clear_wave()
		assert((321 in feats.unlocked(c))==(c.chapter==3 or (c.chapter==2 and key=="V")))
		assert((324 in feats.unlocked(c))==(c.chapter==3))
	c.hall.leave(c)


func _rescues() -> void:
	for i in c.encounters.size():
		if not c.encounters[i][5]:
			continue
		c._reset_watch(i-1)
		c._next_watch()
		if c.chapter==5:
			c.field.coins = c.Campaign.SUPPLIES
			c.menu.handle(KEY_DOWN)
			c.menu.handle(KEY_ENTER)
		else:
			c.menu.handle(KEY_ENTER)
			_clear_wave()
			c.chapter_delay = 0
	assert(c.rescued==3*c.chapter)
	assert((322 in feats.unlocked(c))==(c.chapter>=3))


func _boss() -> void:
	var wave: int = c.encounters.size()-1
	if c.chapter==2:
		var before: Dictionary = c.loot.snapshot()
		c._reset_watch(wave)
		_clear_wave()
		assert(325 not in feats.unlocked(c))
		c.loot.restore(before)
		c._reset_watch(wave)
		c._damage_enemy(36,0)
		c.shield_time = 0.0
		c.field.wound(false)
		assert(c.loot.phase_hit)
		_clear_wave()
		assert(325 not in feats.unlocked(c))
		c.loot.restore(before)
	c._reset_watch(wave)
	c.in_combat = true
	var m: Dictionary = c.fight.members[0]
	c.fight._perfect()
	assert((feats.record.evaded & (1 << c.chapter))==0)
	c.fight.counter = 0
	if c.chapter==0:
		c._damage_enemy(999,1)
		c.fight._necromancy(m,0.01)
		assert(c.fight.chanting)
	c._damage_enemy(ceili(m.hp*0.5),0)
	assert(c.fight.arts.phase==2 and not c.fight.chanting)
	if c.chapter==4:
		c.gear[1] = 3
		c.fight.iframe = 0.15
		c.fight.arts.origin = c.player
		c.fight.arts.radius = 0.10
		c.fight.arts._sweep(0.15)
		assert(329 not in feats.unlocked(c))
	else:
		c.fight._perfect()
	if c.chapter==2:
		assert(328 not in feats.unlocked(c))
	_clear_wave()
	assert((328 in feats.unlocked(c))==(c.chapter>=2))
	assert((325 in feats.unlocked(c))==(c.chapter>=2))
	assert((329 in feats.unlocked(c))==(c.chapter==4))


func _trial() -> void:
	c.won = true
	c.accept_trial()
	for i in 7:
		if i>0:
			c.chapter_delay = 0
			c._next_watch()
		assert(c.encounters[c.fight.wave][4]==i)
		var before: int = feats.record.evaded
		c.fight.arts.phase = 2
		c.fight._perfect()
		assert(feats.record.evaded==before)
		_clear_wave()
		assert(c.seals==(c.chapter if i==6 else c.chapter-1))
	assert((327 in feats.unlocked(c))==(c.chapter>=2))
	assert((326 in feats.unlocked(c))==(c.chapter>=3))
	if c.chapter==4:
		# A completed trial must not prevent a last visit to a missed vault.
		c.player = c.hall.entry
		c.hall.enter(c)
		assert(c.hall.inside and not c.in_trial)
		c.hall.challenge(c,"A")
		_clear_wave()
		assert(c.checkpoint.trial and c.checkpoint.vaults[4]==1)
		c.hall.leave(c)
		assert(c.in_trial and c.cleared() and c.seals==4)


func _run() -> void:
	c = load("res://pixel_city.tscn").instantiate()
	root.add_child(c)
	c.set_physics_process(false)
	c.set_process(false)
	c.sound.set_muted(true)
	feats = c.loot.feats
	assert(not c.live and feats.unlocked(c).is_empty())
	assert("다리" in feats.warning(c))
	for i in 6:
		if i>0:
			c.won = true
			c._cross_gate(0)
		if i<3:
			_crossings()
		if i<4:
			_vault()
		for item in c.field.items:
			if item.kind=="bell":
				c.player = item.pos
				c.field.interact()
		assert(c.field.bells==3)
		if i>0:
			_rescues()
		if i<5:
			_boss()
		if i in [1,2,3,4]:
			_trial()
		for id in range(321,331):
			var label: String = feats.progress(c,id)
			assert(c.HUD_FONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x<=176,label)
	assert(c.loot.options(4)==range(321,331))
	var snapshot: Dictionary = feats.snapshot()
	feats.restore({})
	assert(321 not in feats.unlocked(c))
	feats.restore(snapshot)
	snapshot.trials = "4"
	assert(not Feats.valid(snapshot))
	assert(c.loot.options(4)==range(321,331))
	assert(c.loot.claim(330) and c.loot.options(4).is_empty() and not c.loot.claim(321))
	print("PASS: 10 legendary feats, 11 distinct crossings, resonance, trials, rescues, phase 2, persistence and one choice")
	quit()
