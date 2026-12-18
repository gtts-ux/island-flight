class_name Sonic
# Notices when a fast plane passes Mach 1, and how long the bang needs to reach somebody on the ground.
var over := false            # already above Mach 1. Ready again only below 0.95, so hovering around 1 stays quiet
var late := []               # bangs on their way to the ground: seconds left
func reset(f: FlightModel): over = f.V > 330.0; late = []
## ear: where a listener on the ground is, or null when the view flies along. Returns "now", "late" or "".
func update(f: FlightModel, ear, dt: float) -> String:
	var out := ""
	for i in range(late.size() - 1, -1, -1):
		late[i] -= dt
		if late[i] <= 0.0: late.remove_at(i); out = "late"
	if over: over = f.mach >= 0.95
	elif f.mach >= 1.0 and (f.s.pit == "fighter" or f.s.has("mne")):          # the fast ones: fighter, Blackbird, Concorde
		over = true
		if ear == null: return "now"
		late.append(f.pos.distance_to(ear) / 340.0)
	return out
