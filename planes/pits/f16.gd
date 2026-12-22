extends "res://planes/pits/old_fighter.gd"
func _init(): lo = Vector3(-0.5, -1.15, -1.2); hi = Vector3(0.5, 0.45, 0.85); wear = 0.95; leans = [Vector3(-0.26, 0.07, -0.10), Vector3(0.26, 0.07, -0.10)]
func layout(): _fighter(false, false)
