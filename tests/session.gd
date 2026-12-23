extends SceneTree

const Record = preload("res://journey_record.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var city = load("res://pixel_city.tscn").instantiate()
	root.add_child(city)
	city.set_physics_process(false)
	city.set_process(false)
	# No test may write to the player's save slot.
	assert(not city.live)
	city.fresh = city.checkpoint.duplicate(true)
	var menu = city.menu
	menu.open("title")
	menu.handle(KEY_DOWN)
	menu.handle(KEY_ENTER)
	assert(menu.help)
	menu.handle(KEY_ESCAPE)
	menu.handle(KEY_UP)
	menu.handle(KEY_ENTER)
	assert(not menu.visible and city.fight.wave==0 and city.loadout.card_at(0).rank==0)
	assert(city.shop.chest==-1 and city.loot.owned.size()==1)
	city.player = Vector2(11.52,23.35)
	city.field.interact()
	assert(city.loadout.card_at(1).rank==1)
	var reward: int = city.loadout.card_at(1).catalog_id
	city._reset_watch(1)
	city._damage_enemy(6,0)
	city.player_hp = 3
	city.field.coins = city.shop.UPGRADES[0]+city.shop.GUIDE_COST
	city.player = city.shop.locations[0]
	city.shop.open_at(0)
	city.shop.handle_key(KEY_6)
	city.shop.handle_key(KEY_2)
	city.shop.close()
	assert(city.checkpoint.weapon==1 and city.checkpoint.coins==0)
	var selected: int = city.selected_slot
	var owned: Array = city.loot.owned.duplicate()
	var destination: Vector2 = city.shop.target_chest()
	assert(destination.is_finite() and destination!=Vector2(11.52,23.35))
	assert(city.checkpoint.shop.chest>=0 and city.checkpoint.selected==selected)
	var path := "user://test-ashcards-%d.save" % Time.get_ticks_usec()
	assert(Record.write(city.fresh,path))
	assert(Record.write(city.checkpoint,path))
	var progress := Record.read(city,path)
	assert(DirAccess.remove_absolute(path)==OK)
	assert(not progress.is_empty())
	city._start_new()
	assert(city.fight.wave==0 and city.weapon_level==0 and city.shop.chest==-1)
	menu.data = progress
	menu.open("title")
	assert(menu.actions[0][1]=="load")
	menu.handle(KEY_ENTER)
	assert(city.player_hp==3 and city.fight.wave==1 and city.fight.alive()==1)
	assert(city.weapon_level==1 and city.destination==destination and city.tracking==4 and city.field.coins==0)
	assert(city.loadout.card_at(1).catalog_id==reward and city.selected_slot==selected)
	assert(city.loot.owned==owned and city.shop.target_chest()==destination)
	assert(city.loadout.card_at(3)==null)
	menu.open("pause")
	menu.handle(KEY_UP)
	menu.handle(KEY_ENTER)
	assert(menu.mode=="confirm")
	menu.handle(KEY_ESCAPE)
	assert(menu.mode=="pause")
	menu.handle(KEY_ESCAPE)
	assert(not menu.visible)
	city.player_hp = 0
	menu.open("death")
	menu.handle(KEY_R)
	assert(city.player_hp==city.PLAYER_MAX_HP and city.weapon_level==1)
	assert(city.fight.members[0].hp==0 and city.fight.target==1)
	assert(city.tracking==4 and city.destination==destination and city.loot.owned==owned)
	var sound = city.sound
	assert(sound.music.size()==3 and sound.BANK.size()==6)
	for track in sound.TRACKS:
		assert(track.loop and track.get_length()>22.0)
	var sources := {}
	for key in sound.BANK:
		assert(sound.BANK[key].size()>=2)
		for clip in sound.BANK[key]:
			assert(clip.get_length()>0.2 and not sources.has(clip.resource_path))
			sources[clip.resource_path] = true
	print("PASS: title, pause, restart confirmation, disk save, shop, card and roster restore, retry and audio assets")
	quit()
