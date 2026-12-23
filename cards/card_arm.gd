extends Control

signal slot_pressed(slot: int)

const CardLoadout = preload("res://cards/card_loadout.gd")
const CardRanks = preload("res://cards/card_ranks.gd")
const CardData = preload("res://cards/card_data.gd")
const HAND_ART = preload("res://art/card_hand_pixel.png")
const SPARK = preload("res://art/pixel_city/fire_spark.png")

const LIFT_TIME := 0.17
const RETURN_TIME := 0.43
const END_TIME := 0.67
const HAND_POSITION := Vector2(350, 178)
const SLOT_POSITIONS: Array[Vector2] = [
	Vector2(383, 238), Vector2(400, 233), Vector2(417, 231),
	Vector2(434, 233), Vector2(451, 238),
]
const CARD_SIZE := Vector2(22, 34)
const HAND_SIZE := Vector2(102, 94)
const PINCH_OFFSET := Vector2(16, 27)

var loadout: CardLoadout
var selected_slot := 0
var active_slot := -1
var age := 0.0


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

	if active_slot < 0:
		_draw_hand(0.0)
	for slot in CardLoadout.SLOT_COUNT:
		var card := loadout.card_at(slot)
		var position := SLOT_POSITIONS[slot]
		if card != null and slot != active_slot:
			_draw_card(position, card, 1.0, _fan_angle(slot))
		draw_string(ThemeDB.fallback_font, position + Vector2(-2, 24), str(slot + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
			Color("#e1c8a4") if card != null else Color("#7a727c"))

	if active_slot >= 0:
		var card := loadout.card_at(active_slot)
		var center := SLOT_POSITIONS[active_slot].lerp(HAND_POSITION, lift) + recoil
		_draw_card(center, card, 1.0 + 0.42 * lift, lerpf(_fan_angle(active_slot), -0.16, lift))
		_draw_hand(lift, recoil)
		_draw_cast_sparks(center + Vector2(2, -1))


func _fan_angle(slot: int) -> float:
	return (slot - 2) * 0.095


func _draw_hand(lift: float, recoil := Vector2.ZERO) -> void:
	var pinch := Vector2(352, 249).lerp(Vector2(365, 198), lift) + recoil
	var light_amount := smoothstep(0.05, LIFT_TIME + 0.015, age) * lift
	var tint := Color("#aeb8c4").lerp(Color("#f6d5bc"), light_amount)
	draw_texture_rect(HAND_ART, Rect2(pinch - PINCH_OFFSET, HAND_SIZE), false, tint)


func _draw_cast_sparks(center: Vector2) -> void:
	var kindle := smoothstep(0.045, LIFT_TIME, age)
	var falloff := 1.0 - smoothstep(LIFT_TIME, LIFT_TIME + 0.18, age)
	var flare := kindle * falloff
	if flare <= 0.0:
		return
	var size := 8.0 + flare * 10.0
	draw_texture_rect(SPARK, Rect2(center - Vector2.ONE * size * 0.5, Vector2.ONE * size),
		false, Color(1.0, 0.79, 0.50, flare * 0.82))
	for i in 5:
		var direction := Vector2.from_angle(-PI * 0.96 + float(i) * 0.43)
		var travel := maxf(age - LIFT_TIME * 0.7, 0.0) * (49.0 + i * 11.0)
		var offset := direction * travel
		draw_rect(Rect2((center + offset).round(), Vector2.ONE * (2.0 if i % 2 == 0 else 1.0)),
			Color(1.0, 0.64 + i * 0.032, 0.38, flare))


func _draw_card(center: Vector2, card: CardData, zoom: float, angle: float) -> void:
	var half := CARD_SIZE * 0.5 * zoom
	draw_set_transform(center, angle)
	var face := Rect2(-half, half * 2)
	draw_rect(face, Color("#282530"))
	if card.face_art != null:
		draw_texture_rect(card.face_art, face.grow(-1), false)
	var border: Color = CardRanks.INFO[card.rank]["color"]
	draw_rect(face, border, false, 1.0)
	draw_set_transform(Vector2.ZERO)
