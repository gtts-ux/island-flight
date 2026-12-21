class_name Passengers
extends RefCounted
# The people on board, as a number only: nobody is drawn.
# They add weight to the plane, and they notice how it is flown: g-forces, steep banks, bumpy air and the touchdown.
# After the landing they give a comfort score from 0 to 100.

const SEATS := {"b737": 160, "b747": 400, "a380": 520, "crj100": 50, "e190": 100, "conc": 100}   # every other plane flies empty
const LOAD := 0.85            # share of the seats taken
const KG := 95.0              # one passenger with luggage

var count := 0
var cargo_kg := 0.0           # freight, from a cargo mission
var comfort := 100.0          # falls while the flight is rough, never rises again
var sink := 0.0               # the hardest touchdown, ft/min
var _nz := 1.0

## How many people fly in plane `id`. 0 when the passenger system is switched off in the settings.
static func seats_for(id: String) -> int: return roundi(SEATS.get(id, 0) * LOAD) if Settings.d.passengers else 0

## Puts the passengers and the freight on board: the plane gets its own copy of the specs, heavier,
## so the flight model climbs, turns and stops like a loaded plane. Call before the plane is placed.
func board(f: FlightModel, id: String, freight := 0.0):
	count = 0 if freight > 0.0 else seats_for(id); cargo_kg = freight; comfort = 100.0; sink = 0.0; _nz = 1.0
	var extra := count * KG + cargo_kg
	if extra <= 0.0: return
	var s: Dictionary = f.s.duplicate(true); var k: float = (s.mass + extra) / s.mass
	s.mass += extra; s.I = s.I * k            # the weight sits along the cabin, so the plane also turns more slowly
	f.s = s

func weight() -> float: return count * KG + cargo_kg

## Called every physics step while flying.
func update(f: FlightModel, dt: float, bumps: float):
	if count == 0 or f.contact > 0: return
	_nz = lerpf(_nz, f.nz, 1.0 - exp(-dt * 4.0))
	var g := maxf(absf(_nz - 1.0) - 0.25, 0.0)                    # people feel more than a quarter g up or down
	var bank := maxf(absf(rad_to_deg(f.bank())) - 30.0, 0.0) / 30.0  # more than 30 degrees of bank
	comfort -= dt * (g * 6.0 + bank * 2.0 + bumps * 0.04)        # bumps are mostly felt through g already
	comfort = maxf(comfort, 0.0)

## The touchdown, in ft/min. Only the hardest one counts.
func touchdown(fpm: float):
	if count == 0 or fpm <= sink: return
	# 150 ft/min is not felt; 750 ft/min costs 30 points. A second, harder bounce costs only what it adds.
	comfort -= (maxf(fpm - 150.0, 0.0) - maxf(sink - 150.0, 0.0)) * 0.05
	sink = fpm; comfort = maxf(comfort, 0.0)

func score() -> int: return roundi(comfort)
func text() -> String:
	var s := score()
	return "%d passengers: comfort %d of 100 (%s)" % [count, s, "delighted" if s >= 90 else "happy" if s >= 70 else "uneasy" if s >= 40 else "scared"]
