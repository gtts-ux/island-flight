class_name Ground
extends RefCounted
# The people and vehicles of the airport the plane is at. Only the numbers: GroundView draws them. Works without a window.
# Nothing here is solid: vehicles and people keep clear of the plane, and never end a flight.
var events := []                 # {t = "say", text, secs} | {t = "sound", n, db, pitch}: read and cleared by the game after every step, like Activity's
var i := -1                      # the airport that is alive, -1: none

## Planes that stand at place i all the time: [plane, where]. They are solid. Keep one stand free for gate().
static func parked(at: int) -> Array:
	var out := []
	if at == Map.BIG:          # at the piers: [pier, stand, side, plane]
		var F := Map.frame(Map.BIG)
		for k in [[0, 0, -1, "b747"], [0, 2, -1, "b737"], [0, 1, 1, "b737"], [1, 0, -1, "b737"], [1, 2, 1, "b737"], [1, 1, -1, "b737"], [2, 0, 1, "b747"], [2, 1, -1, "b737"], [3, 0, 1, "b747"], [3, 2, 1, "b737"], [3, 2, -1, "b737"], [0, 0, 1, "conc"], [2, 2, 1, "conc"]]:
			var long: float = {"b747": 58.0, "conc": 58.0}.get(k[3], 42.0); out.append([k[3], F * Transform3D(Basis(Vector3.UP, 0.0 if k[2] < 0 else PI), Vector3([-500.0, -575.0, -650.0][k[1]], 0, -([-360.0, -120.0, 120.0, 360.0][k[0]] + k[2] * long)))])
		return out
	# [along the runway, plane, distance from it]
	var lot := [[-35.0, "b737", -441.0], [105.0, "b737", -441.0], [175.0, "b737", -441.0], [640.0, "f16", -455.0], [670.0, "f16", -455.0], [700.0, "f16", -455.0]]
	match at:
		1: lot[4] = [690.0, "sr71", -448.0]; lot.resize(5)
		2: lot = [[-35.0, "b737", -441.0], [140.0, "b747", -424.0]]
		3: lot = [[-35.0, "b747", -424.0], [105.0, "b737", -441.0], [640.0, "f16", -455.0], [670.0, "f16", -455.0]]
		Map.ICE: lot = [[-560.0, "beaver", -128.0], [-500.0, "beaver", -128.0]]
	for k in lot: out.append([k[1], Transform3D(Basis(Vector3.UP, -deg_to_rad(Map.ISLANDS[at].hdg) + PI / 2), Map.to_world(at, k[0], k[2]))])
	return out
## Where the start "At the gate" puts this plane at place i, standing `up` above the ground: [place, heading], or [] when it has no gate there.
static func gate(_at: int, _plane: String, _up: float) -> Array: return []
## A flight begins. gate: it stands at the gate and has to be pushed back.
func reset(_f: FlightModel, _plane: String, _gate: bool): events.clear()
## Every physics step, right after the plane's own.
func step(_dt: float, _f: FlightModel): pass
## Our plane crashed here. fire: it burns.
func crash(_at: Vector3, _fire: bool): pass
## The text of a button on the screen that press() answers, also with the U key. Empty: no button.
func prompt() -> String: return ""
func press(): pass
