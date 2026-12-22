class_name Livery
# Paint schemes for the airliners. Colours are the plane's own albedo (white is about 0.58, so the sun does not burn it out).
# top: upper fuselage, belly: lower fuselage, tail: fin, tail sweep and winglets, stripe: the line along the sweep, title: the name on the side.
# These are simple colour schemes of our own, not copies of any airline's artwork.
const ORDER := ["plain", "american", "ryanair", "emirates", "lot"]
# text, font, weight, track: the name on the fuselage; r: where it sits along the line, in letter heights; extra: a second line or script; mark: the airline's badge beside the name
const ALL := {
	plain = {name = "Brandless", top = Color(0.58, 0.58, 0.58), belly = Color(0.34, 0.35, 0.36), tail = Color(0.44, 0.45, 0.46), stripe = Color(0.30, 0.31, 0.33), text = "", font = [], weight = 400, track = 0, r = 0.0, ink = Color(0, 0, 0)},
	american = {name = "American Airlines", top = Color(0.40, 0.41, 0.43), belly = Color(0.30, 0.31, 0.33), tail = Color(0.020, 0.065, 0.165), stripe = Color(0.60, 0.035, 0.045),
		text = "American", font = ["Avenir Next", "Helvetica Neue"], weight = 600, track = 1, r = 1.0, ink = Color(0.030, 0.040, 0.075), mark = {k = 1.3, r = -3.3}},
	ryanair = {name = "Ryanair", top = Color(0.58, 0.58, 0.58), belly = Color(0.40, 0.41, 0.43), tail = Color(0.010, 0.060, 0.330), stripe = Color(0.85, 0.60, 0.010),
		text = "RYANAIR", font = ["Arial Black", "Helvetica Neue"], weight = 900, track = 3, r = 0.0, ink = Color(0.010, 0.060, 0.330)},
	emirates = {name = "Emirates", top = Color(0.60, 0.60, 0.59), belly = Color(0.42, 0.42, 0.41), tail = Color(0.50, 0.012, 0.015), stripe = Color(0.62, 0.43, 0.10),
		text = "Emirates", font = ["Avenir Next", "Helvetica Neue"], weight = 700, track = 1, r = -2.8, ink = Color(0.50, 0.012, 0.015),
		extra = {text = "طيران الإمارات", font = ["Geeza Pro", "Al Nile", "Arial Unicode MS"], weight = 700, k = 0.95, r = 4.9}},
	lot = {name = "LOT Polish Airlines", top = Color(0.58, 0.58, 0.58), belly = Color(0.38, 0.39, 0.41), tail = Color(0.008, 0.045, 0.155), stripe = Color(0.60, 0.030, 0.035),
		text = "LOT", font = ["Arial Rounded MT Bold", "Avenir Next", "Helvetica Neue"], weight = 800, track = 4, r = 1.6, ink = Color(0.008, 0.045, 0.155),
		extra = {text = "POLISH AIRLINES", font = ["Avenir Next", "Helvetica Neue"], weight = 600, track = 3, k = 0.42, r = 6.6, dy = -0.2, ink = Color(0.60, 0.030, 0.035)}, mark = {k = 1.3, r = -0.5}},
	# the president's plane in Modes: a scheme of our own, not in ORDER, so it is not offered in the menu
	president = {name = "Island One", top = Color(0.58, 0.58, 0.58), belly = Color(0.20, 0.36, 0.52), tail = Color(0.16, 0.32, 0.50), stripe = Color(0.55, 0.38, 0.07),
		text = "ISLAND ONE", font = ["Avenir Next", "Helvetica Neue"], weight = 600, track = 4, r = 0.5, ink = Color(0.012, 0.050, 0.170)},
}
static var _fonts := {}
## A named system font with a bit of letter spacing, made once.
static func font(names: Array, weight: int, track: int) -> Font:
	var key := "%s %d %d" % [names, weight, track]
	if not _fonts.has(key):
		var s := SystemFont.new(); s.font_names = PackedStringArray(names + ["sans-serif"]); s.font_weight = weight; s.multichannel_signed_distance_field = false
		var v := FontVariation.new(); v.base_font = s; v.spacing_glyph = track; _fonts[key] = v
	return _fonts[key]
static func names() -> Array: return ORDER.map(func(k): return ALL[k].name)
