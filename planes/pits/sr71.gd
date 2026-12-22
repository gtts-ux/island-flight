extends "res://planes/pits/old_fighter.gd"
func _init(): old_dials = true; lo = Vector3(-0.5, -1.15, -1.2); hi = Vector3(0.5, 0.45, 0.85); wear = 1.1; leans = [Vector3(-0.26, 0.07, -0.10), Vector3(0.26, 0.07, -0.10)]; under = Vector3(0.40, 0.385, 0.35)
func layout(): _fighter(true, false)
