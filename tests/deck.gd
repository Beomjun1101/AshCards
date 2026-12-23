extends SceneTree

const Library = preload("res://cards/card_library.gd")
const CardRanks = preload("res://cards/card_ranks.gd")
const Loadout = preload("res://cards/card_loadout.gd")
const Field = preload("res://district_field.gd")
const COUNTS := [200, 75, 30, 15, 10]
const LIMITS := [5, 4, 3, 2, 1]


# Exercise the same light action as a normal cast without starting a district.
class LightTarget extends Node:
	var enemy := Vector2.UP
	var player := Vector2.ZERO
	var cast_card: Resource
	var light_time := 0.0
	var max_light_time := 0.0
	var light_rise := 0.0
	var light_tint := Color.WHITE


func _check_fire(card: Resource) -> void:
	assert(card.title == "타오르는 빛")
	assert(card.explore.has("light") and card.battle.has("fireball"))
	var field := Field.new()
	var target := LightTarget.new()
	field.city = target
	target.cast_card = card
	field.run(card.explore, card.rank, false)
	assert(target.light_time == 1.0 and target.max_light_time == 1.0)
	assert(target.light_tint == card.tint)
	field.free()
	target.free()


func _check_limit(deck: Library, rank: int, ids: Array[int]) -> void:
	var limit: int = LIMITS[rank]
	assert(CardRanks.INFO[rank].carry_limit == limit)
	var hand := Loadout.new()
	for slot in limit:
		assert(hand.equip(slot, deck.by_id(ids[slot])))
	# An in-place replacement must remain legal at the cap.
	assert(hand.equip(0, deck.by_id(ids[limit])))
	assert(not hand.equip(limit, deck.by_id(ids[limit + 1])))
	assert(hand.card_at(limit) == null)
	if limit < Loadout.SLOT_COUNT:
		assert(hand.equip(limit, deck.by_id(1)))
		assert(hand.equip(0, null))
		assert(hand.equip(limit, deck.by_id(ids[0])))


func _initialize() -> void:
	var deck := Library.new()
	var titles := {}
	for row in FileAccess.get_file_as_string("res://design/card-catalog.md").split("\n"):
		var fields := row.split("|")
		if fields.size() > 3 and fields[1].strip_edges().is_valid_int():
			titles[fields[1].to_int()] = fields[2].strip_edges()
	assert(titles.size() == 330 and Library.COUNT == 330)
	assert(deck.by_id(0) == null and deck.by_id(331) == null)
	assert(deck.draw_rank(-1) == null and deck.draw_rank(5) == null)
	var names := {}
	var faces := {}
	var first := 1
	for rank in COUNTS.size():
		var count: int = COUNTS[rank]
		assert(CardRanks.INFO[rank].target == count)
		var ids: Array[int] = []
		for i in count:
			var card := deck.draw_rank(rank, ids)
			assert(card != null and card.rank == rank and card.cooldown == 5.0)
			var id := card.catalog_id
			assert(id >= first and id < first + count and not ids.has(id))
			assert(deck.by_id(id) == card)
			assert(card.title == titles[id] and not names.has(card.title))
			assert(not card.description.is_empty())
			assert(card.face_art != null and card.face_art.get_size() == Vector2(22, 36))
			var face_hash := hash(card.face_art.get_image().get_data())
			assert(not faces.has(face_hash), "Repeated face %d and %d" % [faces.get(face_hash, 0), id])
			faces[face_hash] = id
			names[card.title] = id
			ids.append(id)
		assert(deck.draw_rank(rank, ids) == null)
		if rank == CardRanks.Rank.COMMON:
			assert(deck.draw_common(ids) == null)
		_check_limit(deck, rank, ids)
		first += count
	assert(faces.size() == 330 and names.size() == 330)
	_check_fire(deck.by_id(1))
	print("PASS: 330 catalogue titles and unique faces, rank counts, draws, equip caps, 1s light")
	quit()
