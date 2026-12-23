extends Control

signal slot_pressed(slot: int)

const CardLoadout = preload("res://cards/card_loadout.gd")
const CardData = preload("res://cards/card_data.gd")
const HAND_ART = preload("res://art/card_hand_pixel.png")
const SPARK = preload("res://art/pixel_city/fire_spark.png")

const LIFT_TIME := 0.17
const RETURN_TIME := 0.43
const END_TIME := 0.67
const IDLE_PINCH := Vector2(339, 239)
const CAST_PINCH := Vector2(363, 196)
const SLOT_POSITIONS: Array[Vector2] = [
	Vector2(363, 219), Vector2(385, 214), Vector2(407, 212),
	Vector2(429, 214), Vector2(451, 219),
]
const CARD_SIZE := Vector2(35, 57)
const CAST_GROWTH := 0.42
const GRIP_INSET := Vector2(8, 10)
const HAND_SIZE := Vector2(102, 94)
const PINCH_OFFSET := Vector2(16, 27)
# The sleeve reaches the right edge of the glove texture at y=85 and the
# bottom at x=48. Continue both stepped edges beyond the highest cast pose.
const SLEEVE_COLOR := Color("#2e2e41")
static var _sleeve_extension := PackedVector2Array([
	Vector2(48, 93), Vector2(56, 85), Vector2(104, 85),
	Vector2(104, 87), Vector2(107, 87), Vector2(107, 89), Vector2(109, 89),
	Vector2(109, 91), Vector2(112, 91), Vector2(112, 93), Vector2(114, 93),
	Vector2(114, 95), Vector2(117, 95), Vector2(117, 97), Vector2(119, 97),
	Vector2(119, 99), Vector2(122, 99), Vector2(122, 102), Vector2(54, 102),
	Vector2(54, 99), Vector2(52, 99), Vector2(52, 97), Vector2(50, 97),
	Vector2(50, 95), Vector2(48, 95),
])

# Mask follows the thumb's silhouette in the 102 x 94 glove drawing.
# The index finger stays behind a gripped card while the thumb covers its edge.
static var _thumb := PackedVector2Array([
	Vector2(13, 29), Vector2(16, 26), Vector2(21, 26), Vector2(27, 31),
	Vector2(31, 36), Vector2(33, 41), Vector2(25, 41), Vector2(18, 37),
	Vector2(15, 34), Vector2(13, 34),
])
var _thumb_uv := PackedVector2Array()
var loadout: CardLoadout
var selected_slot := 0
var active_slot := -1
var age := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for point in _thumb:
		_thumb_uv.append(point / HAND_SIZE)


func display(slot: int, casting_slot: int, elapsed: float) -> void:
	if selected_slot == slot and active_slot == casting_slot and is_equal_approx(age, elapsed):
		return
	selected_slot = slot
	active_slot = casting_slot
	age = elapsed
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return
	for slot in range(CardLoadout.SLOT_COUNT - 1, -1, -1):
		if loadout.card_at(slot) == null:
			continue
		var local_position: Vector2 = (event.position - SLOT_POSITIONS[slot]).rotated(-_fan_angle(slot))
		if Rect2(-CARD_SIZE * 0.5, CARD_SIZE).has_point(local_position):
			accept_event()
			slot_pressed.emit(slot)
			return


func _draw() -> void:
	if loadout == null:
		return
	var lift := 0.0
	var recoil := Vector2.ZERO
	if active_slot >= 0:
		lift = smoothstep(0.0, LIFT_TIME, age)
		lift *= 1.0 - smoothstep(RETURN_TIME, END_TIME, age)
		var release := clampf((age - LIFT_TIME) / 0.15, 0.0, 1.0)
		recoil = Vector2(4.5, 3.0) * sin(release * PI) * (1.0 - release)

	var pinch := IDLE_PINCH.lerp(CAST_PINCH, lift) + recoil
	var hand_origin := pinch - PINCH_OFFSET
	var tint := Color("#909994")
	if active_slot >= 0:
		var bounce := loadout.card_at(active_slot).tint.lerp(Color("#d7ccb8"), 0.6)
		tint = tint.lerp(bounce, lift * 0.78)
	_draw_hand(hand_origin, tint)
	for slot in CardLoadout.SLOT_COUNT:
		var card := loadout.card_at(slot)
		var position := SLOT_POSITIONS[slot]
		if card != null and slot != active_slot:
			_draw_card(position, card, 1.0, _fan_angle(slot))
		if active_slot >= 0 or card == null:
			continue
		draw_string(ThemeDB.fallback_font, position + Vector2(-2, 41), str(slot + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
			Color("#b5a280"))

	if active_slot >= 0:
		var card := loadout.card_at(active_slot)
		# The card moves into the grip before the forearm starts its thrust.
		var grip := smoothstep(0.0, 0.60, lift)
		var tilt := lerpf(_fan_angle(active_slot), -0.16, lift) - sin(lift * PI) * 0.10
		var zoom := 1.0 + CAST_GROWTH * lift
		# Keep the corner planted in the pinch while the face scales and turns.
		var held := pinch - (CARD_SIZE * 0.5 * zoom - GRIP_INSET).rotated(tilt)
		var center := SLOT_POSITIONS[active_slot].lerp(held, grip)
		_draw_card(center, card, zoom, tilt)
		if grip > 0.0:
			draw_set_transform(hand_origin)
			draw_colored_polygon(_thumb, Color(tint, grip), _thumb_uv, HAND_ART)
			draw_set_transform(Vector2.ZERO)
		_draw_cast_sparks(center + Vector2(0, -5))


func _fan_angle(slot: int) -> float:
	return (slot - 2) * 0.095


func _draw_hand(hand_origin: Vector2, tint: Color) -> void:
	draw_set_transform(hand_origin)
	draw_colored_polygon(_sleeve_extension, SLEEVE_COLOR * tint)
	draw_texture_rect(HAND_ART, Rect2(Vector2.ZERO, HAND_SIZE), false, tint)
	# A deep seam, weathered cuff binding and short broken thread.
	draw_polyline(PackedVector2Array([Vector2(47,93), Vector2(58,82), Vector2(70,74),
		Vector2(77,71), Vector2(85,70)]), Color("#201d1e") * tint, 1.6)
	for i in 6:
		var stitch := Vector2(48 + i*5, 89 - i*4)
		draw_line(stitch, stitch + Vector2(1, 1), Color("#84715b") * tint, 1)
	draw_set_transform(Vector2.ZERO)


func _draw_cast_sparks(center: Vector2) -> void:
	var kindle := smoothstep(0.045, LIFT_TIME, age)
	var falloff := 1.0 - smoothstep(LIFT_TIME, LIFT_TIME + 0.18, age)
	var flare := kindle * falloff
	if flare <= 0.0:
		return
	var aura := loadout.card_at(active_slot).tint
	var size := 7.0 + flare * 8.0
	draw_texture_rect(SPARK, Rect2(center - Vector2.ONE * size * 0.5, Vector2.ONE * size),
		false, Color(aura, flare * 0.68))
	for i in 5:
		var direction := Vector2.from_angle(-PI * 0.96 + float(i) * 0.43)
		var travel := maxf(age - LIFT_TIME * 0.7, 0.0) * (49.0 + i * 11.0)
		var offset := direction * travel
		draw_rect(Rect2((center + offset).round(), Vector2.ONE * (2.0 if i % 2 == 0 else 1.0)),
			Color(aura.lerp(Color.WHITE, i * 0.09), flare))


func _draw_card(center: Vector2, card: CardData, zoom: float, angle: float) -> void:
	var half := CARD_SIZE * 0.5 * zoom
	draw_set_transform(center, angle)
	var face := Rect2(-half, half * 2)
	var raised := clampf((zoom - 1.0) / CAST_GROWTH, 0.0, 1.0)
	var shade := Color("#b8b7ac").lerp(Color("#efe4cf"), raised)
	if card.face_art != null:
		var shadow := Rect2(face.position + Vector2(1.1, 1.8), face.size)
		draw_texture_rect(card.face_art, shadow, false, Color(0.06, 0.05, 0.06, 0.64))
		draw_texture_rect(card.face_art, face, false, shade)
	else:
		draw_rect(face, Color("#393334") * shade)
	draw_set_transform(Vector2.ZERO)
