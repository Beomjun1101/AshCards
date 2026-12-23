extends SceneTree

const Library = preload("res://cards/card_library.gd")
const CardRanks = preload("res://cards/card_ranks.gd")
const Loadout = preload("res://cards/card_loadout.gd")


func _initialize() -> void:
	var deck := Library.new()
	var seen_ids: Array[int] = []
	var names := {}
	var effects := {}
	var faces := {}
	var common_count: int = CardRanks.INFO[CardRanks.Rank.COMMON].target
	assert(deck.COMMON_COUNT == common_count and deck.COMMON.size() == common_count + 1)
	assert(deck.by_id(0) == null and deck.by_id(common_count + 1) == null)
	for i in common_count:
		var card := deck.draw_common(seen_ids)
		assert(card != null and not seen_ids.has(card.catalog_id))
		assert(card.rank == CardRanks.Rank.COMMON and card.cooldown == 5.0)
		assert(not card.title.is_empty() and not names.has(card.title))
		assert(not card.description.is_empty() and deck.EFFECTS.has(card.effect))
		assert(card.face_art != null and card.face_art.get_size() == Vector2(22, 36))
		assert(deck.by_id(card.catalog_id) == card)
		var face_hash := hash(card.face_art.get_image().get_data())
		assert(not faces.has(face_hash))
		faces[face_hash] = true
		seen_ids.append(card.catalog_id)
		names[card.title] = true
		effects[card.effect] = true
	assert(deck.draw_common(seen_ids) == null)
	assert(effects.size() == deck.EFFECTS.size())
	assert(deck.by_id(1).title == "타오르는 빛" and deck.by_id(1).light_seconds == 1.0)
	var hand := Loadout.new()
	for slot in Loadout.SLOT_COUNT:
		assert(hand.equip(slot, deck.by_id(seen_ids[slot])))
	assert(not hand.equip(Loadout.SLOT_COUNT, deck.by_id(1)))
	print("PASS: ", names.size(), " common cards with unique faces, ", effects.size(), " effect families, draws and loadout")
	quit()
