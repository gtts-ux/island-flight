extends "res://planes/pits/old_airliner.gd"
func _init(): old_dials = true; eyes = [Vector3.ZERO, Vector3(0.84, 0, 0)]; wear = 0.9
func layout(): _airliner(false, true, false)
