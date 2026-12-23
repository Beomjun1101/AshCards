extends RefCounted

enum Rank { COMMON, RARE, EPIC, UNIQUE, LEGENDARY }

# Target catalog sizes. Each card defines its own effects and strength.
const INFO := {
	Rank.COMMON: {"label": "커먼", "target": 200, "carry_limit": 5, "color": Color("#938579")},
	Rank.RARE: {"label": "레어", "target": 75, "carry_limit": 4, "color": Color("#70a9cd")},
	Rank.EPIC: {"label": "에픽", "target": 30, "carry_limit": 3, "color": Color("#b48ad4")},
	Rank.UNIQUE: {"label": "유니크", "target": 15, "carry_limit": 2, "color": Color("#db8b68")},
	Rank.LEGENDARY: {"label": "레전더리", "target": 10, "carry_limit": 1, "color": Color("#e5c168")},
}
