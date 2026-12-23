class_name Wrecks
extends Node3D
# What is left of earlier flights. Stays STAY seconds of playing time where it fell. Nothing here is solid.
const STAY := 420.0
var fires: Fires
func setup(f: Fires): fires = f
## The next flight begins: takes over what lies around, before main clears it. model: our wrecked plane, null if it is whole. debris: main's list of pieces; those kept here are taken out of it.
func keep(_model: PlaneModel, _f: FlightModel, _dmg: DamageLevel, _debris: Array): pass
func count() -> int: return 0
## dt: playing time, 0 in the menu.
func update(_dt: float, _cam: Vector3): pass
func clear(): pass
func warm(_w: Warm): pass
