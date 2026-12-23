extends Node2D

# Draw inside the street viewport. Text and the hand belong to the larger HUD.
const CHART := Rect2(252, 38, 56, 48)
const CHART_CENTER := Vector2(280, 62)
const CHART_MARGIN := Vector2i(32, 26)
const INK := Color("#17191f")
const COPPER := Color("#a47c58")
const PAPER := Color("#eee0bb")
const JADE := Color("#88d2bf")
const AMBER := Color("#ebac60")
const VERMILION := Color("#ea8166")
const BOUNDS := Rect2(6, 26, 308, 110)
var _chart: ImageTexture
var _chart_scale := 0
var _chart_count := -1
var _chart_origin := Vector2.ZERO


func _draw() -> void:
	draw_guides(self)


func draw_guides(field: Node) -> void:
	var game: Node = field.city
	if not is_instance_valid(game) or game.won or game.player_hp <= 0:
		return
	var camera: Camera3D = game.street.camera
	if field.active("path") and not field.route.is_empty():
		_draw_route(field, camera)
	elif game.practice_id==0 and not game.in_combat and game.chapter_delay<=0:
		# Only hint at paving in direct sight. The chart mask never changes here.
		for i in range(1,mini(4,game.path_hint.size())):
			var at: Vector2 = game.path_hint[i]
			if not game._has_path(game.render_player,at):
				break
			if game.render_player.distance_to(at)>0.5:
				_floor_dot(camera,at,Color(AMBER if game.tracking==0 else JADE,0.7))
		if game.tracking!=0 and game.player.distance_to(game.destination)<3.0 and game._has_path(game.player,game.destination):
			_guide_pin(camera,game.destination,0.66,JADE,true)
	for zone in field.zones:
		_draw_zone(field, camera, zone)
	if field.active("mark"):
		_guide_pin(camera, field.saved, 0.16, COPPER, false)
	if field.active("beacon"):
		_guide_pin(camera, field.sticky_beacon, 0.37, AMBER, true)
	if field.active("ping"):
		_guide_pin(camera, field.current_target, 0.30, JADE, true)
	var enemy_known: bool = game.enemy_hp > 0 and (game.reveal_time > 0.0 or field.active("scan") or field.active("brand"))
	if enemy_known:
		_draw_quarry(field, camera)
	if game.in_combat:
		draw_set_transform(Vector2(103,3),0.0,Vector2.ONE*(2.0/3.0))
	_draw_chart(field, enemy_known)
	if game.in_combat:
		draw_set_transform(Vector2.ZERO)


func _chart_at(at: Vector2) -> Vector2:
	return _chart_origin + (at * _chart_scale).floor()


func _chart_known(field: Node, at: Vector2) -> bool:
	return field.explored.has(Vector2i(at.floor())) and CHART.has_point(_chart_at(at))


func _make_chart(field: Node, scale_factor: int) -> void:
	# Only visited tiles enter this image. Even map spells use the same mask.
	# Extra empty margins allow scrolling at the edges without texture wrapping.
	var game: Node = field.city
	var size: Vector2i = game.MAP_SIZE * scale_factor + CHART_MARGIN * 2
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	image.fill(Color("#202329"))
	var land = game.get("landscape")
	var bridges: bool = is_instance_valid(land) and land.has_method("is_bridge")
	var water: bool = is_instance_valid(land) and land.has_method("is_water")
	for cell: Vector2i in field.explored:
		if cell.x < 0 or cell.y < 0 or cell.x >= game.MAP_SIZE.x or cell.y >= game.MAP_SIZE.y:
			continue
		var start := cell * scale_factor + CHART_MARGIN
		var bridge: bool = bridges and land.is_bridge(cell)
		var hue := Color("#85b1b4") if bridge else Color("#92856e")
		if water and land.is_water(cell):
			hue = Color("#4d7585")
		elif not bridge and game._cell(cell) > 0:
			hue = Color("#594d43")
		image.fill_rect(Rect2i(start, Vector2i.ONE * scale_factor), hue)
		if scale_factor > 1:
			if not field.explored.has(cell + Vector2i.UP):
				image.fill_rect(Rect2i(start, Vector2i(scale_factor, 1)), hue.lightened(0.24))
			if not field.explored.has(cell + Vector2i.DOWN):
				image.fill_rect(Rect2i(start + Vector2i(0, scale_factor - 1), Vector2i(scale_factor, 1)), hue.darkened(0.35))
			if bridge:
				image.fill_rect(Rect2i(start + Vector2i(1, 0), Vector2i(1, scale_factor)), COPPER)
	if _chart == null or _chart_scale != scale_factor:
		_chart = ImageTexture.create_from_image(image)
	else:
		_chart.update(image)
	_chart_scale = scale_factor
	_chart_count = field.explored.size()


func _chart_target(field: Node, target: Vector2, hue: Color) -> void:
	if _chart_known(field, target):
		_diamond(_chart_at(target), 2, hue)
		return
	# Never reveal the position of an undiscovered destination. Stop the
	# bearing at the first unseen tile, even when a distant island was visited.
	var at: Vector2 = field.city.player
	if not _chart_known(field, at):
		return
	var delta := target - at
	var steps := maxi(1, ceili(delta.length() * 5.0))
	var rim := at
	for i in range(1, steps + 1):
		var test := at + delta * (float(i) / steps)
		if not _chart_known(field, test):
			break
		rim = test
	draw_rect(Rect2(_chart_at(rim), Vector2.ONE), hue)


func _draw_chart(field: Node, enemy_known: bool) -> void:
	var game: Node = field.city
	var atlas: bool = field.active("citymap")
	var overview: bool = atlas or field.active("map")
	var scale_factor := 1 if overview else 4
	if _chart_count != field.explored.size() or _chart_scale != scale_factor:
		_make_chart(field, scale_factor)
	var center: Vector2 = Vector2(game.MAP_SIZE) * 0.5 if overview else game.render_player
	_chart_origin = CHART_CENTER - (center * _chart_scale).floor()
	draw_rect(CHART.grow(4), Color(INK, 0.76))
	draw_rect(CHART.grow(2), COPPER)
	draw_rect(CHART.grow(1), INK)
	var region := Rect2(CHART.position - _chart_origin + Vector2(CHART_MARGIN), CHART.size)
	draw_texture_rect_region(_chart, CHART, region)
	for corner in [CHART.position, CHART.end, Vector2(CHART.position.x, CHART.end.y), Vector2(CHART.end.x, CHART.position.y)]:
		draw_rect(Rect2(corner - Vector2.ONE, Vector2(2, 2)), PAPER)
	# Fixed north notch and small scale divisions on the metal rim.
	for x in range(256, 308, 8):
		draw_rect(Rect2(x, 87, 1, 1), PAPER)
	draw_colored_polygon(PackedVector2Array([Vector2(277, 37), Vector2(280, 32), Vector2(283, 37)]), PAPER)
	if field.active("path"):
		for point in field.route:
			if _chart_known(field, point):
				draw_rect(Rect2(_chart_at(point), Vector2.ONE), JADE)
	if atlas:
		for item in field.items:
			if not item.active or not _chart_known(field, item.pos):
				continue
			var hue: Color = field.COLORS.get(item.kind, PAPER)
			var p := _chart_at(item.pos)
			match item.kind:
				"chest": draw_rect(Rect2(p, Vector2(2, 2)), hue)
				"shrine": _cross(p, hue, 1)
				"coin": draw_rect(Rect2(p, Vector2.ONE), hue.lightened(0.2))
				_: draw_rect(Rect2(p, Vector2.ONE), hue)
	if game.hall.inside:
		for key in game.hall.fixtures:
			var pos: Vector2 = game.hall.fixtures[key]
			if _chart_known(field,pos):
				_diamond(_chart_at(pos),2,AMBER if key=="V" else JADE)
	else:
		for pos in game.shop.locations:
			if _chart_known(field,pos):
				_diamond(_chart_at(pos),2,AMBER)
		if game.practice_id==0 and _chart_known(field,game.hall.entry):
			_diamond(_chart_at(game.hall.entry),2,JADE)
	if field.active("mark") and _chart_known(field, field.saved):
		_cross(_chart_at(field.saved), AMBER, 1)
	if enemy_known or atlas or game.in_combat:
		for m in game.fight.members:
			if m.hp>0 and _chart_known(field,m.render_pos):
				_cross(_chart_at(m.render_pos),VERMILION,1)
	var here: Vector2 = _chart_at(game.render_player)
	var aim := Vector2.UP.rotated(game.render_angle)
	var side := aim.orthogonal()
	var arrow := PackedVector2Array([here + aim * 3.5, here - aim * 2 + side * 2,
		here - aim * 2 - side * 2])
	draw_colored_polygon(arrow, JADE)
	draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[0]]), INK, 1.0)
	draw_rect(Rect2(here, Vector2.ONE), PAPER)
	if overview:
		_chart_target(field, field.map_point, AMBER)
	if field.active("ping"):
		_chart_target(field, field.current_target, JADE)


func _cross(at: Vector2, hue: Color, radius: int) -> void:
	draw_rect(Rect2(at.x - radius, at.y, 2 * radius + 1, 1), hue)
	draw_rect(Rect2(at.x, at.y - radius, 1, 2 * radius + 1), hue)


func _diamond(at: Vector2, radius: float, hue: Color) -> void:
	var corners := PackedVector2Array([at + Vector2.UP * radius, at + Vector2.RIGHT * radius,
		at + Vector2.DOWN * radius, at + Vector2.LEFT * radius, at + Vector2.UP * radius])
	draw_polyline(corners, INK, 2.0)
	draw_polyline(corners, hue, 1.0)


func _project(camera: Camera3D, at: Vector2, height: float) -> Vector2:
	var pos := Vector3(at.x, height, at.y)
	if camera.to_local(pos).z >= -0.055:
		return Vector2.INF
	return camera.unproject_position(pos).round()


func _guide_pin(camera: Camera3D, at: Vector2, height: float, hue: Color, edge: bool) -> void:
	var pin := _project(camera, at, height)
	if pin.is_finite() and BOUNDS.has_point(pin):
		_diamond(pin, 3, hue)
		draw_rect(Rect2(pin + Vector2(-1, 5), Vector2(2, 2)), hue)
	elif edge:
		# Point around the left or right side when the target is behind the camera.
		var local := camera.to_local(Vector3(at.x, camera.position.y, at.y))
		if local.length_squared() < 0.025:
			return
		var side := 1.0 if local.x >= 0 else -1.0
		var tip := Vector2(160 + side * 151, 82 + roundf((height - 0.30) * 52.0))
		if pin.is_finite() and pin.x > BOUNDS.position.x and pin.x < BOUNDS.end.x:
			tip = Vector2(pin.x, clampf(pin.y, 32, 130))
			_diamond(tip, 3, hue)
			return
		var arrow := PackedVector2Array([tip + Vector2(-side * 4, -4), tip, tip + Vector2(-side * 4, 4)])
		draw_polyline(arrow, INK, 3.0)
		draw_polyline(arrow, hue, 1.0)


func _draw_quarry(field: Node, camera: Camera3D) -> void:
	var game: Node = field.city
	var pin := _project(camera, game.render_enemy, 0.635)
	if field.active("track"):
		for at in field.tracks:
			_floor_dot(camera, at, Color(VERMILION, 0.56))
	if game.in_combat:
		return
	if not pin.is_finite() or not BOUNDS.has_point(pin):
		_guide_pin(camera, game.render_enemy, 0.42, VERMILION, true)
		return
	if field.active("scan"):
		var maximum: int = game.fight.current.max_hp
		var stride := mini(4, floori(48.0 / maximum))
		var width := maximum * stride
		var left := clampf(pin.x - width * 0.5, 2, 318 - width)
		var start := Vector2(left, pin.y - 5)
		draw_rect(Rect2(start - Vector2.ONE, Vector2(width + 1, 5)), INK)
		for hp in mini(game.enemy_hp, maximum):
			draw_rect(Rect2(start + Vector2(hp * stride, 0), Vector2(stride - 1, 3)), VERMILION)
		if game.enemy_windup > 0.0:
			var windup: float = 1.0 - game.enemy_windup / game.fight.current.windup_max
			draw_rect(Rect2(pin.x - 10, pin.y, roundf(windup * 20), 1), AMBER)
	draw_polyline(PackedVector2Array([pin + Vector2(-3, 1), pin + Vector2(0, 4), pin + Vector2(3, 1)]),
		PAPER if field.active("brand") else VERMILION, 1.5)


func _floor_dot(camera: Camera3D, at: Vector2, hue: Color) -> void:
	var point := _project(camera, at, 0.018)
	if point.is_finite() and Rect2(0, 0, 320, 180).has_point(point):
		var span := 2 if point.y > 123 else 1
		draw_rect(Rect2(point - Vector2(span, 0), Vector2(2 * span + 1, span)), hue)


func _draw_route(field: Node, camera: Camera3D) -> void:
	var game: Node = field.city
	var path: PackedVector2Array = field.route
	for i in range(1, path.size()):
		var a := path[i - 1]
		var b := path[i]
		if a.distance_squared_to(game.render_player) > 64.0:
			continue
		for j in 3:
			var p := a.lerp(b, j / 3.0)
			if not game._has_path(game.render_player, p):
				continue
			var pulse := 0.65 + 0.25 * cos(i * 2 + j * 0.67 - field.elapsed * 3)
			_floor_dot(camera, p, Color(JADE, pulse))
	_guide_pin(camera, path[-1], 0.22, JADE, true)


func _draw_zone(field: Node, camera: Camera3D, zone: Dictionary) -> void:
	var game: Node = field.city
	var center: Vector2 = zone.pos
	if game.render_player.distance_squared_to(center) > 40.0 or not game._has_path(game.render_player, center):
		return
	var kind: String = zone.kind
	var remaining: float = clampf(zone.life / zone.duration, 0.0, 1.0)
	var hue: Color = field.COLORS.get(kind, JADE)
	hue.a = minf(0.78, remaining * 3.0)
	var radius := 0.46
	if kind == "pulse":
		radius *= 1.0 - remaining
	var at := _project(camera, center, 0.2)
	if at.is_finite() and BOUNDS.has_point(at):
		match kind:
			"spring": _cross(at, hue, 3)
			"lure": _diamond(at + Vector2(0, roundf(sin(field.elapsed*4) * 3)), 3, hue)
			"screen", "scorch", "lamp", "ember":
				for i in 7:
					var drift := fposmod(field.elapsed * 0.64 + i * 0.37, 1.0)
					var spark := at + Vector2(roundf(sin(i * 2.0 + drift) * 10), 6 - roundf(20 * drift))
					draw_rect(Rect2(spark, Vector2(2, 2)), hue)
	# World-space footprints follow perspective even close to the ground.
	var previous := Vector2.INF
	var height := 0.022 if kind != "barrier" else 0.27
	for i in 25:
		var p := center + Vector2.from_angle(i * TAU / 24.0) * radius
		var point := _project(camera, p, height)
		if i % 3 != 0 and previous.is_finite() and point.is_finite() and point != previous:
			draw_line(previous, point, hue)
		previous = point
