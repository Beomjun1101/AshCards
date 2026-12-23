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
	var art := {}
	for i in 3:
		city.player = shop.locations[i]
		assert(not city._blocked(city.player,0.11) and shop.nearby()==i)
		assert(city._cell(shop.LOTS[i])!=0)
		assert(city.street.buildings.trade_at(shop.LOTS[i])==shop.TITLES[i])
		assert(shop.exterior.get_child(i).mesh.get_faces().size()>100)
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
	assert(initial=={"chest":-1})
	city.field.coins = 0
	shop.handle_key(KEY_1)
	assert(city.collection.visible and shop.visible)
	city.collection.handle(KEY_ESCAPE)
	assert(not city.collection.visible and shop.visible)
	assert(Input.mouse_mode==Input.MOUSE_MODE_VISIBLE and city.field.coins==0)
	shop.handle_key(KEY_2)
	assert(shop.chest==-1 and city.tracking==0)
	city.field.coins = 24
	shop.handle_key(KEY_3)
	assert(city.field.coins==24)
	city.player_hp -= 1
	shop.handle_key(KEY_3)
	assert(city.player_hp==city.PLAYER_MAX_HP and city.field.coins==23)
	for i in 4:
		shop.handle_key(KEY_4)
	assert(city.weapon_level==3 and city.field.coins==shop.GUIDE_COST)
	shop.handle_key(KEY_2)
	var target: Vector2 = city.destination
	assert(city.tracking==4 and target==Vector2(11.52,23.35))
	assert(city.field.coins==0 and initial.chest==-1)
	var guided: Dictionary = shop.snapshot()
	assert(guided.chest>=0)
	shop.close()
	city.track(0)
	city.player = shop.locations[1]
	shop.open_at(1)
	shop.handle_key(KEY_DOWN)
	shop.handle_key(KEY_DOWN)
	shop.handle_key(KEY_UP)
	shop.handle_key(KEY_ENTER)
	assert(city.tracking==4 and city.destination==target and city.field.coins==0)
	shop.handle_key(KEY_ESCAPE)
	assert(not shop.visible and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE)
	assert(city.checkpoint.shop==guided)
	city._restore_checkpoint(false)
	assert(city.tracking==4 and city.destination==target and shop.target_chest()==target)
	# Moving and remotely opening the same chest must finish the paid route.
	city.player = Vector2(11.5,23.9)
	city.field._action("pull","chest",false)
	assert(shop.target_chest()!=target and city.destination==shop.target_chest())
	city.field._action("open","chest",false)
	assert(city.tracking==0 and shop.chest==-1 and city.loadout.card_at(1).rank==1)
	assert(city.field.coins==0)
	for item in city.field.items:
		if item.kind=="chest":
			item.active = false
	city.player = shop.locations[2]
	city.field.coins = 10
	shop.open_at(2)
	shop.handle_key(KEY_2)
	assert(shop.chest==-1 and city.tracking==0 and city.field.coins==10)
	shop.close()
	print("PASS: three storefronts, storage access, healing, engraving, paid directions, rerouting and remote chest opening")
	quit()
