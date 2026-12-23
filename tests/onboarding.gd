extends SceneTree

const Record = preload("res://journey_record.gd")
const PATH := "user://test-onboarding.save"
var city: Node


func _initialize() -> void:
	call_deferred("_run")


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	city._unhandled_key_input(event)


func _migrate() -> void:
	assert(Record.write(city.checkpoint,PATH))
	var file := FileAccess.open(PATH,FileAccess.READ)
	var raw = file.get_var(false)
	file.close()
	raw.version = 4
	raw.loot.erase("drafts")
	raw.loot.erase("lessons")
	var chest: int = raw.items.find_custom(func(item): return item.kind=="chest")
	assert(chest>=0)
	for kind in ["coin","trap","ash"]:
		raw.items.insert(0,{"kind":kind})
	raw.shop.chest = chest+3
	file = FileAccess.open(PATH,FileAccess.WRITE)
	file.store_var(raw,false)
	file.close()
	var result := Record.read(city,PATH)
	assert(DirAccess.remove_absolute(PATH)==OK)
	assert(result.shop.chest==chest and result.items==city.field.items)
	assert(result.loot.drafts==[] and result.loot.lessons==0)


func _spells() -> void:
	var styles := {}
	var families := [[],[],[],[]]
	for id in range(1,331):
		var card = city.library.by_id(id)
		var style: int = city.Links.style(card.battle)
		families[style>>1].append(card)
		if styles.has(style):
			continue
		styles[style] = true
		var parts: Array[Dictionary] = []
		city.shot_card = card
		city.FX.trail(city,parts,0.52)
		assert(parts.size()>0 and parts[0].image==city.FX.icon(style))
		parts.clear()
		city.FX.impact(city,parts,0.42)
		assert(parts.size()>=9 and parts[0].image==city.FX.icon(style))
	assert(styles.size()==8)
	for i in 4:
		city.links.clear()
		assert(city.links.cast(city,families[i][0])==0)
		city.links.tick(4.1)
		assert(city.links.cast(city,families[i][1])==0)
		assert(city.links.cast(city,families[i][1])==0)
		assert(city.links.flash==0)
		city.fight.dodge_cd = 2
		city.cooldowns[4] = 3
		city.player_hp = 2
		var amount: int = city.links.cast(city,families[i][0])
		assert(city.links.flash>0)
		assert(amount==(2 if i==0 else 0))
		assert(city.fight.dodge_cd==(0 if i==1 else 2))
		assert(city.player_hp==(3 if i==2 else 2))
		assert(city.cooldowns[4]==(2 if i==3 else 3))


func _run() -> void:
	city = load("res://pixel_city.tscn").instantiate()
	root.add_child(city)
	city.set_physics_process(false)
	city.set_process(false)
	assert(not city.live)
	city.fresh = city.checkpoint.duplicate(true)
	for item in city.field.items:
		assert(item.kind not in ["coin","trap","ash"])
	_migrate()
	var loot = city.loot
	city.loadout.equip(0,city.library.by_id(1))
	loot.start(city,1,837)
	assert(city.mentor.lesson()[0]=="첫걸음")
	_key(KEY_T)
	assert(city.mentor.lesson().is_empty())
	_key(KEY_T)
	loot.lessons |= city.mentor.WALK
	assert(city.mentor.lesson()[0]=="첫 레어 카드")
	assert(loot._acquire(2))
	city.cooldowns[0] = 2.0
	assert(city.Links.partners(city,city.library.by_id(2))=="1")
	assert(city.Links.partners(city,city.library.by_id(2),true)=="")
	_key(KEY_K)
	assert(city.collection.editing() and city.collection._ids[0]==2)
	_key(KEY_1)
	assert(city.loadout.card_at(0).catalog_id==2 and city.cooldowns[1]==2.0)
	assert(loot.lessons & city.mentor.ARRANGE)
	_key(KEY_ESCAPE)
	city.in_combat = true
	_key(KEY_K)
	assert(not city.collection.visible)
	city.in_combat = false
	loot.offer()
	assert(loot.drafts.size()==1)
	var groups := {}
	for id in loot.drafts[0]:
		groups[city.Links.group(city.library.by_id(id))] = true
	assert(groups.size()==3 and groups.has(0))
	city._save_checkpoint()
	assert(Record.write(city.checkpoint,PATH))
	var state := Record.read(city,PATH)
	assert(DirAccess.remove_absolute(PATH)==OK)
	assert(state.loot.drafts==loot.drafts and state.loot.lessons==loot.lessons)
	_key(KEY_K)
	assert(city.collection.drafting)
	_key(KEY_Q)
	assert(city.collection.comparing)
	_key(KEY_1)
	assert(city.collection.comparing and loot.owned.size()==2)
	_key(KEY_ESCAPE)
	_key(KEY_TAB)
	assert(city.collection.detail)
	_key(KEY_ESCAPE)
	_key(KEY_RIGHT)
	var pick: int = loot.drafts[0][1]
	_key(KEY_ENTER)
	assert(pick not in loot.owned)
	_key(KEY_ENTER)
	assert(loot.drafts.is_empty() and pick in loot.owned and loot.owned.size()==3)
	assert(not loot.choose(pick))
	_key(KEY_Q)
	_key(KEY_1)
	assert(city.loadout.card_at(0).catalog_id==pick)
	_key(KEY_ESCAPE)
	_spells()
	print("PASS: street cleanup, v4 save, tutorial, swapping, draft, four combos, eight spell families")
	quit()
