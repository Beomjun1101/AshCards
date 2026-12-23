extends SceneTree

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var city = load("res://pixel_city.tscn").instantiate()
	root.add_child(city)
	var walls := 0
	var styles := {}
	for y in city.MAP_SIZE.y:
		for x in city.MAP_SIZE.x:
			var t := Vector2i(x, y)
			if city._cell(t) == 0:
				continue
			for d in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
				if city._cell(t + Vector2i(d)) != 0:
					continue
				var pos: Vector2 = Vector2(t) + Vector2(0.5, 0.5) + d
				var hit: Vector4 = city.trace(pos, -d)
				assert(hit.z == city._cell(t))
				assert(hit.x >= 0.4999 and hit.x <= 0.7901)
				assert(city._blocked(pos-d*(hit.x+0.01), 0.001))
				assert(not city._blocked(pos-d*(hit.x-0.01), 0.001))
				styles[hit.z] = true
				walls += 1
	assert(styles.size() >= 11)
	var buildings = city.street.buildings
	assert(buildings.face_count == walls)
	var instances := 0
	for section in buildings.sections:
		instances += section.multimesh.instance_count
		var bounds: AABB = section.multimesh.mesh.get_aabb()
		assert(bounds.size.z > 0.6 and bounds.size.y > 1.8)
	assert(instances == walls)
	assert(not buildings.entrance.visible)
	city.enemy_hp = 0
	city._update_screen()
	assert(buildings.entrance.visible and not city.street.props.warden.visible)
	print("PASS: ", walls, " walls, ", styles.size(), " elevations with 3D relief, collision, setbacks and exit")
	quit()
