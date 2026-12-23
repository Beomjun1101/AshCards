extends RefCounted

# 48 x 72 pixel elevations. Row 39 is the overhang and row 69 the sill.
const INK := Color("#27272c")
const WOOD := Color("#483630")
const STONE := Color("#938879")
const SLATE := Color("#424550")
const GLASS := Color("#202c35")
const REFLECTION := Color("#34454e")
# The six imported elevations use these exact RGBA8 colors only for glass.
# Preserve the wood, stone, signs and brass hardware around the panes.
const WINDOW_PALETTE := {
	0x896143ff: Color("#19232b"),
	0xd39e60ff: Color("#293840"),
	0xf2c17cff: REFLECTION,
	0xad774cff: GLASS,
	0x33434aff: GLASS,
	0x485858ff: REFLECTION,
}
var art: Image

func rect(x: int, y: int, w: int, h: int, c: Color) -> void:
	art.fill_rect(Rect2i(x, y, w, h), c)


func pane(x: int, y: int, w: int, h: int) -> void:
	rect(x - 1, y - 1, w + 2, h + 3, STONE)
	rect(x, y, w, h, INK)
	rect(x + 1, y + 1, w - 2, h - 2, GLASS)
	rect(x + 1, y + 1, w - 2, 2, REFLECTION)
	rect(x + (w >> 1), y, 1, h, INK)
	rect(x, y + (h >> 1), w, 1, INK)
	rect(x - 2, y + h + 2, w + 4, 1, INK)


func arch(x: int, y: int, radius: int, h: int, fill: Color) -> void:
	for dx in range(-radius, radius + 1):
		var rise := roundi(sqrt(radius * radius - dx * dx))
		rect(x + dx, y - rise, 1, h + rise, STONE)
		if absi(dx) < radius - 1:
			rect(x + dx, y - rise + 2, 1, h + rise - 2, INK)
		if absi(dx) < radius - 2:
			rect(x + dx, y - rise + 3, 1, h + rise - 3, fill)


func elevation(kind: int, base: Image) -> Image:
	art = Image.create_empty(48, 72, false, Image.FORMAT_RGBA8)
	if kind <= 6:
		art.blit_rect(base, Rect2i(0, 0, 48, 72), Vector2i.ZERO)
		for y in range(16, 62):
			for x in 48:
				var rgba := art.get_pixel(x, y).to_rgba32()
				if WINDOW_PALETTE.has(rgba):
					art.set_pixel(x, y, WINDOW_PALETTE[rgba])
		# The old plank strokes ran past the bottom of the door frame.
		var sill := 69 if kind == 2 or kind == 6 else 68
		rect(0, sill + 1, 48, 71 - sill, Color("#827f71"))
		if kind in [2, 4, 5]:
			rect(0, 0, 48, 11, Color.TRANSPARENT)
			if kind == 2:
				for y in range(3, 11):
					rect(11 - y, y, 26 + y * 2, 1, SLATE.lightened(0.09 if y % 3 == 0 else 0.0))
				rect(34, 0, 5, 7, WOOD)
			elif kind == 4:
				rect(0, 6, 48, 5, SLATE)
				rect(0, 5, 48, 2, STONE)
				for x in [1, 41]:
					rect(x, 2, 6, 5, SLATE)
			else:
				for y in range(0, 11, 3):
					rect(15 - y, y, 18 + y * 2, 3, SLATE)
		return art
	var rng := RandomNumberGenerator.new()
	rng.seed = kind
	rect(0, 10, 48, 62, Color("#464345"))
	for y in range(11, 69, 4):
		for x in range(-5 if y % 8 == 3 else 0, 48, 10):
			var tone := Color("#74564b") if kind == 9 else Color("#656361")
			rect(maxi(x, 0), y, mini(48, x + 9) - maxi(0, x), 3, tone.lightened(rng.randf_range(0.0, 0.10)))
	match kind:
		7: # Recessed shop and striped canopy
			rect(0, 5, 48, 7, SLATE)
			rect(0, 4, 48, 2, STONE)
			for x in [5, 19, 33]:
				pane(x, 17, 10, 15)
			pane(4, 46, 24, 15)
			rect(32, 45, 13, 24, WOOD)
			pane(35, 48, 7, 9)
			for x in range(0, 48, 4):
				rect(x, 37, 4, 7 if x % 8 else 8, Color("#803f36") if x % 8 else Color("#b29b72"))
		8: # Timber gable
			for y in 17:
				var l := maxi(0, 23 - roundi(y * 1.5))
				rect(l, y, 48 - l * 2, 1, WOOD)
			rect(2, 16, 44, 23, Color("#ac9a7a"))
			for x in [2, 22, 43]:
				rect(x, 15, 3, 54, WOOD)
			for y in 20:
				for x in [5, 25]:
					rect(x + y * 17 / 20, 17 + y, 2, 1, WOOD)
					rect(x + 16 - y * 17 / 20, 17 + y, 2, 1, WOOD)
			pane(18, 19, 12, 14)
			arch(13, 53, 8, 16, WOOD)
			pane(29, 46, 10, 12)
		9: # Brick warehouse with iron gates
			rect(0, 7, 48, 5, WOOD)
			for x in [4, 35]:
				rect(x, 0, 7, 10, Color("#714f44"))
				rect(x - 1, 0, 9, 2, INK)
			pane(5, 17, 38, 15)
			for x in range(9, 42, 5):
				rect(x, 17, 1, 15, INK)
			arch(24, 57, 18, 12, SLATE)
			for x in range(10, 40, 3):
				rect(x, 51, 1, 18, INK)
			rect(8, 55, 32, 2, INK)
		10: # Narrow stone bell tower
			for y in 13:
				rect(15 - y, y, 18 + y * 2, 1, SLATE)
			arch(24, 22, 10, 13, INK)
			for y in 8:
				rect(21 - y / 3, 20 + y, 6 + 2 * (y / 3), 1, Color("#695849"))
			rect(17, 28, 14, 2, Color("#907854"))
			arch(24, 54, 12, 15, WOOD)
			rect(23, 45, 2, 24, INK)
			for x in [2, 40]:
				rect(x, 13, 6, 56, STONE)
		11: # Shuttered arcade
			rect(0, 7, 48, 5, SLATE)
			for x in [12, 35]:
				arch(x, 23, 9, 11, GLASS)
				arch(x, 51, 11, 18, INK)
				rect(x - 6, 50, 13, 19, WOOD)
				for y in range(51, 69, 3):
					rect(x - 6, y, 13, 1, INK)
	rect(0, 38, 48, 2, WOOD)
	rect(0, 40, 48, 1, INK)
	rect(0, 69, 48, 2, STONE)
	rect(0, 71, 48, 1, INK)
	return art
