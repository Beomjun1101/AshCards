extends SceneTree

const Record = preload("res://journey_record.gd")
var city: Node
var menu: Control
var path := "user://test-campaign-%d.save" % Time.get_ticks_usec()


func _initialize() -> void:
	call_deferred("_run")


func _store() -> Dictionary:
	assert(Record.write(city.checkpoint,path))
	var saved := Record.read(city,path)
	assert(DirAccess.remove_absolute(path)==OK)
	assert(not saved.is_empty())
	return saved


func _legacy() -> void:
	var state: Dictionary = city.checkpoint.duplicate(true)
	for key in ["chapter","flasks","trial","seals","gifts","rescued","bells_rung","play_time","battle_time"]:
		state.erase(key)
	assert(Record.write(state,path))
	var stream := FileAccess.open(path,FileAccess.READ)
	var raw = stream.get_var(false)
	stream.close()
	raw.version = 1
	stream = FileAccess.open(path,FileAccess.WRITE)
	stream.store_var(raw,false)
	stream.close()
	var old := Record.read(city,path)
	assert(DirAccess.remove_absolute(path)==OK)
	assert(old.chapter==0 and old.play_time==0 and old.gifts.is_empty() and not old.trial)
	assert(old.slots[0].catalog_id==city.loadout.card_at(0).catalog_id)


func _cross(n: int) -> void:
	var card: int = city.loadout.card_at(0).catalog_id
	var coins: int = city.field.coins
	city.won=true
	menu.open("passage")
	if city.loot.awaiting_choice():
		menu.handle(KEY_ENTER)
		assert(city.collection.visible and city.chapter==n-1)
		for rank in [2,3]:
			if not city.loot.options(rank).is_empty():
				city.collection.handle(KEY_ENTER)
				city.collection.handle(KEY_ENTER)
		city.collection.handle(KEY_ESCAPE)
		assert(not city.loot.awaiting_choice())
	if n%2:
		menu.handle(KEY_DOWN)
	menu.handle(KEY_ENTER)
	assert(city.chapter==n and not city.won and not menu.visible)
	assert(city.gifts.size()==n and city.gifts[-1]==(n-1)*2+n%2)
	assert(city.loadout.card_at(0).catalog_id==card and city.field.coins==coins)
	assert(city.field.explored.size()==1 and city.field.bells==0)
	assert(city.field.items.size()==city.street.field_art.pieces.size())
	assert(city.shop.chest==-1 and city.shop.exterior.get_child_count()==3)
	assert(city.player.is_equal_approx(city.START) and not city._blocked(city.player,0.11))
	assert(city.checkpoint.chapter==n and city.fight.wave==0)
	assert(city.player_hp==7 and city.PLAYER_MAX_HP==7)
	var loaded := _store()
	assert(loaded.gifts==city.gifts and loaded.roster==city.checkpoint.roster)
	city._physics_process(1.0/60)
	var t: float = city.play_time
	menu.open("guide")
	city._physics_process(1.0/60)
	assert(t==city.play_time)
	menu.handle(KEY_DOWN)
	menu.handle(KEY_ENTER)
	assert(city.tracking==1 and city.destination.is_finite())
	city._update_screen()
	assert(city.path_hint.size()>1)
	city.track(0)


func _choices() -> void:
	var count := 0
	for i in city.encounters.size():
		if not city.encounters[i][5]:
			continue
		city._reset_watch(i-1)
		city._next_watch()
		assert(menu.visible and menu.mode=="rescue")
		var saved: int = city.rescued
		match count:
			0:
				menu.handle(KEY_ENTER)
				assert(city.fight.wave==i)
				for j in city.fight.members.size():
					city._damage_enemy(999,j)
				assert(city.rescued==saved+1)
				city.chapter_delay=0
				city._next_watch()
			1:
				city.field.coins = 0
				menu.handle(KEY_DOWN)
				menu.handle(KEY_ENTER)
				assert(menu.visible and city.rescued==saved)
				city.field.coins = city.Campaign.SUPPLIES
				menu.handle(KEY_ENTER)
				assert(city.field.coins==0 and city.rescued==saved+1)
			2:
				city.player_hp = 1
				menu.handle(KEY_UP)
				menu.handle(KEY_ENTER)
				assert(city.rescued==saved and city.player_hp==city.PLAYER_MAX_HP)
		assert(not menu.visible and city.fight.wave==i+1)
		assert(city.checkpoint.rescued==city.rescued)
		count+=1
	assert(count==3)


func _trial(n: int) -> void:
	city._reset_watch(city.encounters.size()-1)
	for i in city.fight.members.size():
		city._damage_enemy(999,i)
	assert(city.cleared() and city.gate_page()!="oath")
	for item in city.field.items:
		if item.kind=="bell":
			city.player=item.pos
			city.field.interact()
	assert(city.field.bells==3 and city.flasks==3 and city.gate_page()=="oath")
	var event := InputEventKey.new()
	event.physical_keycode = KEY_H
	event.pressed = true
	city.player_hp = 2
	city._unhandled_key_input(event)
	assert(city.player_hp==4 and city.flasks==2)
	var start: int = city.encounters.size()
	city.player=city.EXIT
	city.won=true
	menu.open(city.gate_page())
	menu.handle(KEY_ENTER)
	assert(city.in_trial and not city.won and city.encounters.size()==start+7)
	for i in 7:
		assert(city.loadout.card_at(city.fight.blessed_slot) and city.fight.wave==start+i)
		if i==3:
			var restore := _store()
			city.player_hp=0
			menu.open("death")
			menu.handle(KEY_R)
			assert(city.fight.wave==start+i and city.player_hp==7)
			if n==5:
				# Load a distant trial into a new title-screen world.
				city._start_new()
				assert(city.chapter==0 and city.encounters.size()==7)
				menu.data = restore
				menu.open("title")
				menu.handle(KEY_ENTER)
				assert(city.chapter==5 and city.encounters.size()==start+7)
				assert(city.fight.wave==start+i and city.in_trial)
		for j in city.fight.members.size():
			var guard: Dictionary = city.fight.members[j]
			assert(not city._blocked(guard.pos,0.15))
			if guard.mirror:
				city._damage_enemy(9,j)
				assert(guard.hp==guard.max_hp-1)
				city.in_combat=true
				city.player=city.route_points[12]+Vector2(0.0,1.0)
				city.fight.target=j
				city.fight.manual=0.1
				city.fight.attack_cd=0.0
				city.fight.basic()
				assert(not guard.mirror)
			city._damage_enemy(999,j)
		assert(city.fight.alive()==0)
		if i!=6:
			city.chapter_delay=0
			city._next_watch()
	assert(city.cleared() and city.seals==n and city.flasks==3)
	assert(city.gate_page()==("victory" if n==5 else "passage"))
	assert(_store().seals==n)


func _run() -> void:
	city = load("res://pixel_city.tscn").instantiate()
	root.add_child(city)
	city.set_process(false)
	city.set_physics_process(false)
	assert(not city.live)
	city.fresh=city.checkpoint.duplicate(true)
	menu=city.menu
	_legacy()
	city.field.coins=7
	for chapter in range(1,6):
		_cross(chapter)
		_choices()
		_trial(chapter)
	assert(city.rescued==10 and city.bells_rung==12)
	city.rescued=15
	assert("인장" in menu._ending())
	city._start_new()
	assert(city.chapter==0 and city.flasks==0 and city.seals==0 and city.rescued==0)
	assert(city.fight.wave==0 and city.player_hp==5 and city.play_time==0.0)
	_cross(1)
	city.field.bells=3
	city.won=true
	city.accept_trial()
	menu.open("pause")
	menu.handle(KEY_DOWN)
	menu.handle(KEY_ENTER)
	assert(menu.mode=="passage" and city.won and not city.in_trial and city.cleared())
	print("PASS: v1 saves, district transfer, path hints, all rescue choices, flasks, 35 trial waves, opt-out, restore and restart")
	quit()
