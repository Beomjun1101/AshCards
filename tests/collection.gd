extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _key(code: Key) -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _run() -> void:
	var city = load("res://pixel_city.tscn").instantiate()
	root.add_child(city)
	city.set_physics_process(false)
	city.set_process(false)
	assert(not city.live)
	city.fresh = city.checkpoint.duplicate(true)
	var shelf = city.collection
	var loot = city.loot
	var starter: int = city.loadout.card_at(0).catalog_id
	for id in range(201,206):
		assert(loot._acquire(id))
	# The fifth rare stays in storage. It can only replace another rare.
	assert(not loot.equip(205,1))
	shelf.open_storage("shop")
	assert(not shelf.visible)
	city.player = city.shop.locations[0]
	city.shop.open_at(0)
	_key(KEY_1)
	assert(city.shop.visible and shelf.visible and shelf._ids[0]==205)
	_key(KEY_1)
	assert(city.loadout.card_at(0).catalog_id==starter and city.active_cast_slot==-1)
	_key(KEY_2)
	assert(city.loadout.card_at(1).catalog_id==205 and city.checkpoint.slots[1].catalog_id==205)
	assert(201 in city.checkpoint.loot.owned)
	_key(KEY_RIGHT)
	assert(shelf._ids==[starter])
	_key(KEY_RIGHT)
	assert(shelf._ids.size()==5 and shelf._ids[0]==201)
	_key(KEY_RIGHT)
	assert(shelf._ids.is_empty())
	_key(KEY_UP)
	_key(KEY_2)
	_key(KEY_ESCAPE)
	assert(city.shop.visible and not shelf.visible)
	_key(KEY_ESCAPE)
	assert(not city.shop.visible)
	var mode := Input.mouse_mode
	city.in_combat = true
	_key(KEY_V)
	assert(not shelf.visible)
	city.in_combat = false
	_key(KEY_V)
	assert(shelf.visible and shelf._rank==4 and shelf._ids.size()==10)
	_key(KEY_UP)
	assert(shelf._ids[shelf._cursor]==330)
	_key(KEY_ENTER)
	assert(not shelf._confirm)
	_key(KEY_V)
	assert(not shelf.visible and Input.mouse_mode==mode)
	loot.unique_ready = true
	loot.feats.record.mirror = 1
	_key(KEY_V)
	assert(shelf._rank==3)
	_key(KEY_ENTER)
	assert(shelf._confirm and not loot.unique_claimed)
	_key(KEY_ESCAPE)
	assert(not shelf._confirm and shelf.visible)
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	assert(loot.unique_claimed and 306 in loot.owned and shelf._rank==4)
	_key(KEY_ENTER)
	assert(shelf._confirm and loot.legend_id==0)
	_key(KEY_ENTER)
	assert(loot.legend_id==325 and 325 in city.checkpoint.loot.owned)
	_key(KEY_ESCAPE)
	assert(not shelf.visible and Input.mouse_mode==mode)
	# Gate input must reach storage before the travel menu beneath it.
	city.won = true
	city.menu.open("passage")
	_key(KEY_K)
	assert(shelf.visible and shelf._ids[0]==325)
	_key(KEY_1)
	assert(city.loadout.card_at(0).catalog_id==325)
	_key(KEY_K)
	assert(not shelf.visible and city.menu.visible and city.chapter==0)
	city.menu._resume()
	city._start_new()
	assert(loot.owned.size()==1 and 325 in loot.seen and loot.legend_id==0)
	city._build_district(1)
	loot.epic_roll = 60
	loot.rescue(3)
	loot.rescue(6)
	_key(KEY_V)
	assert(shelf.visible and shelf._rank==2 and shelf._available.size()==4)
	_key(KEY_PAGEUP)
	_key(KEY_PAGEDOWN)
	_key(KEY_ENTER)
	assert(not shelf._confirm)
	_key(KEY_UP)
	_key(KEY_UP)
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	assert(loot.epic_claimed and 283 in loot.owned)
	_key(KEY_ESCAPE)
	var history: Array = loot.seen.duplicate()
	for i in range(1,331):
		city.codex.open_at(i)
		var source: String = city.codex._source()
		assert(not source.is_empty() and city.codex._width(source)<=210)
	assert(loot.seen==history)
	print("PASS: shop and gate storage, rank limits, reward confirmation, discovery and 330 codex sources")
	quit()
