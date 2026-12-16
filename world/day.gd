class_name Day
# The clock: 24 minutes for a whole day. Second 0 is the start of the day, 750 the start of the night.
const DAY := 750.0; const NIGHT := 690.0; const FULL := DAY + NIGHT
const START := {"Morning": 138.0, "Midday": 375.0, "Sunset": 672.0, "Night": 900.0}
# What everything looks like for each height of the sun in degrees.
const LOOK := [
	{el = -6.0, sun = Color(1.0, 0.42, 0.20), e = 0.0, top = Color(0.030, 0.045, 0.085), hor = Color(0.118, 0.146, 0.205), fog = Color(0.004, 0.006, 0.010), amb = 0.028, gnd = Color(0.30, 0.37, 0.52), night = 1.0, stars = 1.0},
	{el = -2.5, sun = Color(1.0, 0.42, 0.20), e = 0.0, top = Color(0.040, 0.065, 0.150), hor = Color(0.32, 0.235, 0.235), fog = Color(0.075, 0.062, 0.075), amb = 0.22, gnd = Color(0.44, 0.48, 0.64), night = 0.95, stars = 0.35},
	{el = 1.0, sun = Color(1.0, 0.50, 0.26), e = 0.9, top = Color(0.070, 0.115, 0.265), hor = Color(0.60, 0.38, 0.28), fog = Color(0.38, 0.25, 0.22), amb = 0.65, gnd = Color(0.58, 0.60, 0.74), night = 0.75, stars = 0.0},
	{el = 6.5, sun = Color(1.0, 0.64, 0.38), e = 2.1, top = Color(0.10, 0.17, 0.38), hor = Color(0.74, 0.47, 0.33), fog = Color(0.663, 0.434, 0.336), amb = 1.0, gnd = Color(0.66, 0.68, 0.80), night = 0.55, stars = 0.0},
	{el = 13.0, sun = Color(1.0, 0.78, 0.55), e = 1.95, top = Color(0.10, 0.21, 0.46), hor = Color(0.63, 0.58, 0.56), fog = Color(0.566, 0.536, 0.548), amb = 0.86, gnd = Color(0.50, 0.54, 0.63), night = 0.12, stars = 0.0},
	{el = 24.0, sun = Color(1.0, 0.86, 0.68), e = 1.9, top = Color(0.10, 0.24, 0.52), hor = Color(0.56, 0.66, 0.76), fog = Color(0.505, 0.610, 0.731), amb = 0.75, gnd = Color(0.456, 0.539, 0.656), night = 0.0, stars = 0.0},
	{el = 58.0, sun = Color(1.0, 0.96, 0.89), e = 2.2, top = Color(0.075, 0.22, 0.55), hor = Color(0.50, 0.66, 0.82), fog = Color(0.449, 0.607, 0.788), amb = 0.85, gnd = Color(0.420, 0.529, 0.691), night = 0.0, stars = 0.0},
]
const MOON := Color(0.42, 0.55, 0.85); const MOON_E := 0.016

static func sun_el(t: float) -> float: return 66.0 * pow(sin(PI * t / DAY), 1.3) - 6.0 if t < DAY else -6.0
static func moon_el(t: float) -> float: return 42.0 * sin(PI * (t - DAY) / NIGHT) if t > DAY else 0.0
static func is_day(t: float) -> bool: return fposmod(t, FULL) < DAY
static func dir(el: float, az: float) -> Vector3:
	var e := deg_to_rad(el); var a := deg_to_rad(az); return Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))
## The in-game time. The day starts at 6:00 and one hour is one real minute.
static func text(t: float) -> String:
	var m := int(fposmod(t / 60.0 + 6.0, 24.0) * 60.0); return "%d:%02d" % [m / 60, m % 60]

## Colours and light at one moment. `dir` and `e` belong to whatever is up: the sun, or the moon.
static func look(at: float) -> Dictionary:
	var t := fposmod(at, FULL); var el := sun_el(t); var i := 0
	while i < LOOK.size() - 2 and el > LOOK[i + 1].el: i += 1
	var a: Dictionary = LOOK[i]; var b: Dictionary = LOOK[i + 1]; var k := clampf((el - a.el) / (b.el - a.el), 0.0, 1.0); var r := {}
	for n in a: r[n] = lerp(a[n], b[n], k)
	r.el = el; r.dir = dir(el, lerpf(75.0, 285.0, t / DAY))
	if t >= DAY:
		var m := moon_el(t); r.el = m; r.dir = dir(m, lerpf(95.0, 265.0, (t - DAY) / NIGHT)); r.sun = MOON; r.e = MOON_E * smoothstep(0.0, 6.0, m)
	return r
