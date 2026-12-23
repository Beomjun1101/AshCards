extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var city = load("res://pixel_city.tscn").instantiate()
	root.add_child(city)
	city.set_process(false)
	city.set_physics_process(false)
	city.sound.set_muted(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var shop = city.shop
	assert(not shop.visible and shop.nearby()==-1)
	assert(shop.locations.size()==3 and shop.exterior.get_child_count()==3)
	var stock := {}
	var art := {}
	for i in 3:
		city.player = shop.locations[i]
		assert(not city._blocked(city.player,0.11) and shop.nearby()==i)
		assert(city._cell(shop.LOTS[i])!=0)
		assert(city.street.buildings.trade_at(shop.LOTS[i])==shop.TITLES[i])
		assert(shop.exterior.get_child(i).mesh.get_faces().size()>100)
		for j in 4:
			var id: int = shop.stock[i][j]
			assert(city.library.by_id(id).rank==j+1 and not stock.has(id))
			stock[id] = true
		shop.open_at(i)
		assert(shop.visible and shop.district==i)
		art[hash(shop._portraits[i].get_image().get_data())] = true
		shop.handle_key(KEY_F)
		assert(not shop.visible)
	assert(art.size()==3)
	city.player = shop.locations[0]
	city.in_combat = true
	shop.open_at(0)
	assert(shop.nearby()==-1 and not shop.visible)
	city.in_combat = false
	shop.open_at(0)
	var initial: Dictionary = shop.snapshot()
	city.field.coins = 0
	shop.handle_key(KEY_1)
	assert(not shop.sold[0][0] and city.loadout.card_at(1)==null)
	city.field.coins = 53
	shop.handle_key(KEY_5)
	assert(city.field.coins==53)
	city.player_hp -= 1
	shop.handle_key(KEY_5)
	assert(city.player_hp==city.PLAYER_MAX_HP and city.field.coins==52)
	for i in 4:
		shop.handle_key(KEY_6)
	assert(city.weapon_level==3 and city.field.coins==31)
	for i in 4:
		var before: int = city.field.coins
		shop.handle_key(KEY_1+i)
		shop.handle_key(KEY_1+i)
		assert(shop.sold[0][i] and not initial.sold[0][i])
		assert(city.field.coins==before-shop.PRICES[i])
		assert(city.loadout.card_at(i+1).catalog_id==shop.stock[0][i])
	assert(city.field.coins==3)
	var end: Dictionary = shop.snapshot()
	shop.restore(initial)
	assert(not shop.visible and not shop.sold[0][0])
	shop.restore(end)
	assert(shop.sold[0][0] and not shop.sold[1][0])
	city.player = shop.locations[1]
	shop.open_at(1)
	city.field.coins = 12
	shop.handle_key(KEY_4)
	assert(shop.replacing and not shop.sold[1][3])
	shop.handle_key(KEY_1)
	assert(shop.replacing and city.field.coins==12 and not shop.sold[1][3])
	shop.handle_key(KEY_ESCAPE)
	assert(shop.visible and not shop.replacing)
	shop.handle_key(KEY_4)
	shop.handle_key(KEY_5)
	assert(city.loadout.card_at(4).catalog_id==shop.stock[1][3])
	assert(city.field.coins==0 and shop.sold[1][3])
	shop.handle_key(KEY_ESCAPE)
	assert(not shop.visible and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE)
	print("PASS: three storefronts, combat lock, 12 offers, healing, engraving, sold stock, exchange and rank caps")
	quit()
