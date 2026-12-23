extends RefCounted

# Small relief prints on soot-dark stock. Use four ink values so a crest reads
# by its silhouette even where the hand partly covers its lower edge.
const CRESTS := {
	"fire": [
		"........#......", "........##.....", ".......#+#.....", ".......#+#..#..",
		"....x.##+#..#..", "..x.###++#.##..", "..#x##+*+###x..", "..####+*#++#...",
		".x#+##+*+++#x..", ".##++++**++##..", ".##++****++##x.", "..#+*****++##x.",
		"..x#++***+##x..", "...x##+++#xx...", ".....x#++#.....", "......xx#......",
	],
	"frost": [
		".......*.......", "......#+#......", "....#..+..#....", "..+..#.+.#..+..",
		"..#..#+++#..#..", ".##+..+*+..+##.", "...##++*++##...", "....#++*++#....",
		"++#+++***+++#++", "....#++*++#....", "...##++*++##...", ".##+..+*+..+##.",
		"..#..#+++#..#..", "..+..#.+.#..+..", "......#+#......", ".......*.......",
	],
	"echo": [
		"......+++......", "......#.#......", ".....#+++#.....", "....#+++###....",
		"...#+*+###xx...", ".#.#*++###xx.#.", "+..#*+##.##x..+", "+..#+##.##xx..+",
		"#.x#+###.##xx.#", ".##+#xx###xxx#.", ".+**+++++####+.", "x####xxxxx####x",
		"....xx#+#xx....", "......x#x......", "..#.........#..", "....#######....",
	],
	"veil": [
		"........+#.....", ".......+++#....", "......+##.##...", ".....+#...#x...",
		"....+#....x#...", "...+#....##x...", "..+#......##x..", "..+#..#....#x..",
		".+#..++..++##..", ".+#........#x..", ".+#x......##x..", "##x+#....+#xx..",
		"#x..x#+###.x#..", "#..##.xx.#..x#.", "..#x...x..##..#", "..#....#....#..",
	],
	"dash": [
		".............++", "..........++++#", ".......++++###.", ".....++**##x...",
		"...++**#...##+.", "..+**#..##++#..", ".+*#..+++##....", ".+#.+++##...+#.",
		".#.+**#..++##..", ".#+*#.++##x....", ".#+#.+#....+...", ".#+..#..++#....",
		"..#+##+##......", "..x##xx........", ".x#x...........", ".+.............",
	],
	"gust": [
		"........####...", "......#++...#..", ".....#+..##..#.", "....+*..#.#..#.",
		"....+#...##..+.", ".....#......++.", ".........##++..", "......#+++##...",
		".+..+***#...#+.", ".#.++##..+++#+.", ".#.#...##+...#.", "..#..#+*+..##..",
		"....#+*#.......", "....+##........", ".....+##.......", ".......#.......",
	],
	"guard": [
		".......+.......", "....##+*+##....", ".#+++#####+++#.", ".+##x..+..xx#+.",
		".+#x..#+#..xx#.", ".+#..#+++#..x#.", ".+#.++***++.x#.", ".+#..#+++#..x#.",
		".x+#..#+#..x#x.", "..+#...+...x#..", "..x+#..+..x#x..", "...x+#.#.x#x...",
		"....x+#xx#x....", ".....x++#x.....", "......x+x......", ".......x.......",
	],
	"heal": [
		".....#####.....", ".....+***+.....", "......#.#......", ".....#+##x.....",
		".....x+.#x.....", "....#+...##....", "...#+.....x#...", "..#+.......x#..",
		"..+..xx#++..#..", "..+#++#*#xx.#..", "..+#+#***##.#..", "..+#++#*###.#..",
		"..x##+####xx#..", "...x####xxx#...", "....x+++++#....", ".....xxxxx.....",
	],
	"sight": [
		".......+.......", "....#..*..#....", "..#..#.+.#..#..", "....x..#..x....",
		"....#######....", "..#++#+++#++#..", ".+*#+**x##xx++.", "+*.#+**..#xx.x+",
		".+#x#+#..#xx#+.", "..#+x####xx+#..", "....#+###++....", ".....xx#xx.....",
		"..#...#+#...#..", "....#..+..#....", ".......#.......", ".......+.......",
	],
	"spark": [
		"..........+#...", ".........++....", "........++x....", ".....#.+*#...x.",
		"..x...+*#.x.#..", "...#.#*+x..#...", "....+**##+++++.", ".xx+*****++#...",
		"..+++#x#*+#..x.", ".#x...x+*#..#..", "....#.#*+..x...", "..x..x*+#......",
		".....+*#...x...", "....x+#........", "....+#.........", "...+#..........",
	],
}

const SOOT := Color("#14131f")
const PAPER := Color("#241f2b")
const BRONZE := Color("#88674e")
const BRASS := Color("#bea17a")
const UMBER := Color("#49383a")


static func make(id: int, effect: String, color: Color) -> ImageTexture:
	var art := Image.create_empty(22, 36, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2837 * id
	var ink := color.lerp(BRASS, rng.randf_range(0.05, 0.24))
	_ground(art, ink, rng)
	_border(art, id, rng)
	var inks := {
		"x": ink.lerp(SOOT, 0.64),
		"#": ink.lerp(UMBER, 0.29),
		"+": ink,
		"*": ink.lerp(Color("#fff2c9"), 0.71),
	}
	var crest: Array = CRESTS[effect]
	for y in crest.size():
		var row: String = crest[y]
		for x in row.length():
			var mark := row[x]
			if mark == ".":
				continue
			art.set_pixel(x + 4, y + 10, SOOT)
			art.set_pixel(x + 3, y + 9, inks[mark])
	return ImageTexture.create_from_image(art)


static func _ground(art: Image, ink: Color, rng: RandomNumberGenerator) -> void:
	art.fill(SOOT)
	for y in range(2, 34):
		for x in range(2, 20):
			var d := Vector2(x - 10.0, y - 17.0).length()
			var paper := PAPER.lerp(ink, 0.13 * (1.0 - smoothstep(4.0, 11.0, d)))
			if (x + y) % 4 == 0 or rng.randf() < 0.15:
				paper = paper.darkened(0.14)
			art.set_pixel(x, y, paper)
	# A different row of distant roofs below each engraving.
	for x in range(2, 19, 3):
		var top := rng.randi_range(25, 30)
		art.fill_rect(Rect2i(x, top, 3, 33 - top), UMBER)
		art.set_pixel(x + 1, top - 1, UMBER)
		art.set_pixel(x + 1, top + 1, SOOT)
		art.fill_rect(Rect2i(x, top + 2, 1, 31 - top), SOOT)


static func _border(art: Image, id: int, rng: RandomNumberGenerator) -> void:
	# A chipped bronze rule, pointed arch and small corner studs.
	for x in range(2, 20):
		art.set_pixel(x, 2, BRONZE if rng.randf() > 0.14 else UMBER)
		art.set_pixel(x, 33, BRONZE)
	for side in [1, 20]:
		var step := 1 if side == 1 else -1
		for y in range(3, 33):
			art.set_pixel(side, y, UMBER if rng.randf() < 0.16 else BRONZE)
		for y in [3, 32]:
			art.set_pixel(side, y, BRASS)
			art.set_pixel(side + step, y, BRONZE)
		for i in 8:
			var x: int = side + (i + 1) * step
			var y := 12 - roundi(sqrt(float(i)) * 2.8)
			art.set_pixel(x, y, BRONZE if i % 2 else UMBER)
			if id & (1 << i):
				art.set_pixel(x, 31, BRONZE)
	art.fill_rect(Rect2i(10, 4, 2, 2), BRASS)
	art.fill_rect(Rect2i(10, 29, 2, 3), PAPER)
	art.fill_rect(Rect2i(10, 30, 2, 1), BRASS)
