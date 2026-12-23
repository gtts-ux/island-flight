class_name GroundView
extends Node3D
# Draws the people and vehicles of Ground, one swarm for each shape.
var g: Ground
func setup(g_: Ground): g = g_
## Once a frame, also in the menu. night: lamps on.
func update(_dt: float, _cam: Vector3, _night: bool): pass
func warm(_w: Warm): pass
