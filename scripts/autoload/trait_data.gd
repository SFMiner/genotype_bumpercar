extends Node
class_name TraitDataClass

# Trait definitions (MVP)
# Based on the uploaded GDD (see docs in repo root).

const TRAITS := {
	"E": {
		"name": "Energy",
		"color": Color("FFEB3B"),
		"effects": {
			"EE": {"energy": 15},
			"Ee": {"energy": 15},
			"eE": {"energy": 15},
			"ee": {"energy": -10},
		},
		"tutorial_text": "E = Energy boost\nWhen E is present, you gain energy.\nLowercase ee drains energy."
	},
	"L": {
		"name": "Lightning",
		"color": Color("00BCD4"),
		"effects": {
			"LL": {"health": -20},
			"Ll": {"health": -20},
			"lL": {"health": -20},
			"ll": {"none": 0},
		},
		"tutorial_text": "L = Lightning\nUppercase (LL/Ll) shocks you for damage.\nLowercase ll is safe."
	},
	"D": {
		"name": "Dollar",
		"color": Color("4CAF50"),
		"effects": {
			"DD": {"coins": 1},
			"Dd": {"coins": 1},
			"dD": {"coins": 1},
			"dd": {"coins": 10},
		},
		"tutorial_text": "D = Dollars\nUppercase gives +1 coin.\nLowercase dd gives +10 coins."
	},
	"H": {
		"name": "Heal",
		"color": Color("E91E63"),
		"effects": {
			"HH": {"health": 25},
			"Hh": {"health": 25},
			"hH": {"health": 25},
			"hh": {"none": 0},
		},
		"tutorial_text": "H = Heal\nUppercase (HH/Hh) restores health.\nLowercase hh does nothing."
	},
	"T": {
		"name": "Toxin/Therapy",
		"color": Color("F44336"),
		"effects": {
			"TT": {"health": -10},
			"Tt": {"health": -10},
			"tT": {"health": -10},
			"tt": {"health": 10},
		},
		"tutorial_text": "T = Toxin/Therapy\nUppercase (TT/Tt) hurts you.\nLowercase tt heals you."
	},
	"X": {
		"name": "Explosive",
		"color": Color("FF9800"),
		"effects": {
			"XX": {"health": -5},
			"Xx": {"health": -5},
			"xX": {"health": -5},
			"xx": {"none": 0},
		},
		"tutorial_text": "X = Explosive\nUppercase (XX/Xx) hurts and knocks you back.\nLowercase xx is safe."
	},
}

func normalize_genotype(genotype: String) -> String:
	# Ensure a canonical 2-letter string while preserving case.
	# Accepts e.g. "eE" and returns "Ee" for lookup convenience.
	if genotype.length() != 2:
		return genotype
	var a := genotype[0]
	var b := genotype[1]
	# If same letter differing only case, sort so uppercase first.
	if a.to_lower() == b.to_lower():
		if a == a.to_upper() and b == b.to_lower():
			return "%s%s" % [a, b]
		if a == a.to_lower() and b == b.to_upper():
			return "%s%s" % [b, a]
	return genotype

func get_trait_key_from_genotype(genotype: String) -> String:
	if genotype.length() == 0:
		return ""
	return genotype[0].to_upper()

func get_color_for_trait(trait_key: String) -> Color:
	if TRAITS.has(trait_key):
		return TRAITS[trait_key]["color"]
	return Color.WHITE

func get_name_for_trait(trait_key: String) -> String:
	if TRAITS.has(trait_key):
		return TRAITS[trait_key]["name"]
	return "Unknown"

func get_effects_for_genotype(genotype: String) -> Dictionary:
	var trait_key := get_trait_key_from_genotype(genotype)
	genotype = normalize_genotype(genotype)
	if not TRAITS.has(trait_key):
		return {}
	var effects: Dictionary = TRAITS[trait_key]["effects"]
	if effects.has(genotype):
		return effects[genotype]
	return {}

func get_tutorial_text_for_trait(trait_key: String) -> String:
	if TRAITS.has(trait_key):
		return TRAITS[trait_key]["tutorial_text"]
	return ""
