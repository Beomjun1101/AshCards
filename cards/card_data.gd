extends Resource

const CardRanks = preload("res://cards/card_ranks.gd")

@export var catalog_id: int
@export var title: String
@export var rank: CardRanks.Rank = CardRanks.Rank.COMMON
@export var face_art: Texture2D
var explore: Array
var battle: Array
var power: int
@export var description: String
@export var cooldown: float = 5.0
@export var tint: Color = Color.WHITE
