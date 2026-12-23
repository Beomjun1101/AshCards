extends RefCounted

const CardData = preload("res://cards/card_data.gd")
const CardRanks = preload("res://cards/card_ranks.gd")
const SLOT_COUNT := 5

var _slots: Array[CardData] = []


func _init() -> void:
	_slots.resize(SLOT_COUNT)


func card_at(slot: int) -> CardData:
	if slot < 0 or slot >= SLOT_COUNT:
		return null
	return _slots[slot]


func equip(slot: int, card: CardData) -> bool:
	if slot < 0 or slot >= SLOT_COUNT:
		return false
	if card != null:
		if not CardRanks.INFO.has(card.rank):
			return false
		var count := 0
		for index in SLOT_COUNT:
			var carried := _slots[index]
			if index != slot and carried != null and carried.rank == card.rank:
				count += 1
		if count >= CardRanks.INFO[card.rank]["carry_limit"]:
			return false
	_slots[slot] = card
	return true
