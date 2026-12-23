class_name Ruins
extends Node3D
# Broken buildings. Stays STAY seconds of playing time, then the building is whole again.
const STAY := 420.0
var fires: Fires
func setup(f: Fires): fires = f
## A plane flew into building `id` (Buildings) at `at` with the speed v (m/s) and this mass (kg). Comes again and again while they touch.
func hit(_id: int, _at: Vector3, _v: Vector3, _mass: float): pass
## The forest fire reached it: it burns down.
func burn(_id: int): pass
## Is this one broken?
func broken(_id: int) -> bool: return false
func count() -> int: return 0
## dt: playing time, 0 in the menu.
func update(_dt: float, _cam: Vector3): pass
## Everything whole again at once.
func clear(): pass
## Everything a first ruin needs from the graphics card, see Warm.
func warm(_w: Warm): pass
