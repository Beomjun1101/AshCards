extends Resource

const CardRanks = preload("res://cards/card_ranks.gd")

@export var title: String
@export var rank: CardRanks.Rank = CardRanks.Rank.COMMON
@export var face_art: Texture2D
